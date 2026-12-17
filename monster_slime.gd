extends CharacterBody2D

## High-FPS smooth & gelatinous ("berlendir") slime controller.
## Upgrades the existing AnimatedSprite2D ("idli") into a 24x24 subdivided
## liquid mesh with continuous frame crossfading, auto-deduplicated frames,
## ground-anchored spring squash & stretch, smooth movement, and slime particles.

@export_group("Movement")
@export var max_speed: float = 50.0
@export var acceleration: float = 200.0
@export var ground_friction: float = 200.0
@export var air_acceleration: float = 200.0
@export var air_friction: float = 100.0
@export var jump_velocity: float = -450.0
@export var gravity_multiplier: float = 1.10
@export var coyote_duration: float = 0.12
@export var jump_buffer_duration: float = 0.12

@export_group("Slime Smoothness & Jiggle")
@export var base_frame_rate: float = 7.0
@export var move_frame_rate: float = 8.0
@export var skip_near_duplicate_frames: bool = true
@export var duplicate_diff_threshold: float = 0.012
@export var spring_stiffness: float = 195.0
@export var spring_damping: float = 9.5
@export var idle_breathe_speed: float = 3.5
@export var idle_breathe_amount: float = 0.095
@export var move_undulate_speed: float = 8.5
@export var move_undulate_amount: float = 0.11
@export var max_lean_skew: float = 0.14
@export var default_face_left: bool = true
@export var lock_face_left: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var _anim_name: StringName = &"idli"
var _frames: Array[Texture2D] = []
var _tex_size: Vector2 = Vector2(128, 128)
var _slime_top_uv: float = 0.0
var _slime_bottom_uv: float = 1.0
var _slime_bottom_local_y: float = 32.0
var _slime_height_px: float = 64.0

var _mesh_node: MeshInstance2D = null
var _shader_mat: ShaderMaterial = null
var _base_mesh_pos: Vector2 = Vector2.ZERO
var _base_mesh_scale: Vector2 = Vector2.ONE

var _anim_phase: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = true
var _anim_time: float = 0.0
var _facing_dir: float = 1.0

# Virtual floor fallback when player.tscn is run standalone without a floor StaticBody2D
var _floor_checked: bool = false
var _use_virtual_floor: bool = false
var _virtual_floor_y: float = 0.0

# Spring squash & stretch state
var _squash_y: float = 1.0
var _squash_vel: float = 0.0
var _shader_inertia: float = 0.0

# Procedural slime particles
var _trail_particles: CPUParticles2D = null
var _splash_particles: CPUParticles2D = null


func _ready() -> void:
	if sprite == null:
		return

	_facing_dir = -1.0 if default_face_left else 1.0
	sprite.flip_h = _facing_dir < 0.0
	_anim_name = _pick_animation_name()
	_collect_and_analyze_frames()
	_build_subdivided_slime_mesh()
	_setup_slime_particles()


func _physics_process(delta: float) -> void:
	if sprite == null:
		return

	if not _floor_checked:
		_floor_checked = true
		_detect_virtual_floor()

	_anim_time += delta
	var grounded := _is_grounded()

	if grounded:
		_coyote_timer = coyote_duration
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if _is_jump_just_pressed():
		_jump_buffer_timer = jump_buffer_duration
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	# Gravity
	if not grounded:
		var fall_boost := 1.25 if velocity.y > 0.0 else 1.0
		velocity.y += _gravity * gravity_multiplier * fall_boost * delta

	# Horizontal input (Arrow keys or A/D)
	var input_dir := _get_horizontal_input()
	if input_dir != 0.0:
		if not lock_face_left:
			_facing_dir = signf(input_dir)
		else:
			_facing_dir = -1.0
		var accel := acceleration if grounded else air_acceleration
		velocity.x = move_toward(velocity.x, input_dir * max_speed, accel * delta)
	else:
		var decel := ground_friction if grounded else air_friction
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	# Jump with elastic slime stretch
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_squash_y = 1.32
		_squash_vel = 2.0
		_emit_splash(10)

	if _is_jump_just_released() and velocity.y < -140.0:
		velocity.y *= 0.55

	var prev_vy := velocity.y
	if _use_virtual_floor:
		global_position += velocity * delta
		if global_position.y >= _virtual_floor_y:
			global_position.y = _virtual_floor_y
			velocity.y = 0.0
		var view_w := get_viewport_rect().size.x
		if view_w > 64.0:
			global_position.x = clampf(global_position.x, 48.0, view_w - 48.0)
	else:
		move_and_slide()

	grounded = _is_grounded()
	if grounded and not _was_on_floor:
		var impact := clampf(absf(prev_vy) / 500.0, 0.35, 1.0)
		_squash_y = 1.0 - 0.34 * impact
		_squash_vel = -2.4 * impact
		_emit_splash(int(8 + 8 * impact))
	_was_on_floor = grounded

	_update_continuous_frame_blend(delta)
	_update_slime_jiggle(delta, grounded)
	_update_particles(grounded)


func _pick_animation_name() -> StringName:
	if sprite.sprite_frames == null:
		return &"idli"
	if sprite.sprite_frames.has_animation(&"idli"):
		return &"idli"
	if sprite.sprite_frames.has_animation(&"idle"):
		return &"idle"
	var names := sprite.sprite_frames.get_animation_names()
	return StringName(names[0]) if names.size() > 0 else &"idli"


func _collect_and_analyze_frames() -> void:
	_frames.clear()
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(_anim_name):
		return

	var count := sprite.sprite_frames.get_frame_count(_anim_name)
	if count == 0:
		return

	var raw_textures: Array[Texture2D] = []
	for i in range(count):
		var tex := sprite.sprite_frames.get_frame_texture(_anim_name, i)
		if tex != null:
			raw_textures.append(tex)

	if raw_textures.is_empty():
		return

	_tex_size = raw_textures[0].get_size()

	# Measure exact opaque slime bounding box across all frames
	var min_y := int(_tex_size.y)
	var max_y := 0
	var prev_small: Image = null

	for i in range(raw_textures.size()):
		var tex := raw_textures[i]
		var img := tex.get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			if not img.is_compressed():
				var used := img.get_used_rect()
				if used.size.y > 0:
					min_y = mini(min_y, used.position.y)
					max_y = maxi(max_y, used.position.y + used.size.y)

				if skip_near_duplicate_frames and raw_textures.size() > 2:
					var small := img.duplicate() as Image
					if small != null:
						small.resize(32, 32, Image.INTERPOLATE_BILINEAR)
						if prev_small != null and _image_diff(prev_small, small) < duplicate_diff_threshold:
							continue
						prev_small = small

		_frames.append(tex)

	if _frames.size() < 2:
		_frames = raw_textures

	if max_y > min_y and _tex_size.y > 1.0:
		_slime_top_uv = clampf(float(min_y) / _tex_size.y, 0.0, 0.9)
		_slime_bottom_uv = clampf(float(max_y) / _tex_size.y, _slime_top_uv + 0.08, 1.0)
	else:
		_slime_top_uv = 0.0
		_slime_bottom_uv = 1.0

	_base_mesh_pos = sprite.position
	_base_mesh_scale = sprite.scale
	var scale_y := absf(_base_mesh_scale.y)
	var bottom_from_top := _slime_bottom_uv * _tex_size.y
	if sprite.centered:
		_slime_bottom_local_y = (bottom_from_top - _tex_size.y * 0.5 + sprite.offset.y) * scale_y
	else:
		_slime_bottom_local_y = (bottom_from_top + sprite.offset.y) * scale_y
	_slime_height_px = (_slime_bottom_uv - _slime_top_uv) * _tex_size.y * scale_y


func _image_diff(a: Image, b: Image) -> float:
	var w := mini(a.get_width(), b.get_width())
	var h := mini(a.get_height(), b.get_height())
	var total := 0.0
	for y in range(h):
		for x in range(w):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			total += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) + absf(ca.a - cb.a)
	return total / float(maxi(1, w * h * 4))


func _build_subdivided_slime_mesh() -> void:
	if _frames.is_empty():
		return

	var shader := load("res://shaders/slime_wobble.gdshader") as Shader
	if shader == null:
		sprite.play(_anim_name)
		return

	# Build a 24x24 subdivided quad ArrayMesh so jelly waves curve smoothly
	var cols := 24
	var rows := 24
	var w := _tex_size.x
	var h := _tex_size.y
	var x0 := (-w * 0.5 + sprite.offset.x) if sprite.centered else sprite.offset.x
	var y0 := (-h * 0.5 + sprite.offset.y) if sprite.centered else sprite.offset.y

	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	for r in range(rows + 1):
		var v := float(r) / float(rows)
		for c in range(cols + 1):
			var u := float(c) / float(cols)
			verts.append(Vector2(x0 + u * w, y0 + v * h))
			uvs.append(Vector2(u, v))

	var stride := cols + 1
	for r in range(rows):
		for c in range(cols):
			var i0 := r * stride + c
			var i1 := i0 + 1
			var i2 := i0 + stride
			var i3 := i2 + 1
			indices.append(i0)
			indices.append(i1)
			indices.append(i2)
			indices.append(i1)
			indices.append(i3)
			indices.append(i2)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var arr_mesh := ArrayMesh.new()
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = shader
	_shader_mat.set_shader_parameter("slime_top_uv", _slime_top_uv)
	_shader_mat.set_shader_parameter("slime_bottom_uv", _slime_bottom_uv)
	_shader_mat.set_shader_parameter("next_texture", _frames[mini(1, _frames.size() - 1)])
	_shader_mat.set_shader_parameter("frame_blend", 0.0)
	_shader_mat.set_shader_parameter("flip_x", 1.0 if _facing_dir < 0.0 else 0.0)

	_mesh_node = MeshInstance2D.new()
	_mesh_node.name = "SmoothSlimeMesh"
	_mesh_node.mesh = arr_mesh
	_mesh_node.texture = _frames[0]
	_mesh_node.material = _shader_mat
	_mesh_node.position = _base_mesh_pos
	_mesh_node.scale = _base_mesh_scale
	_mesh_node.texture_filter = sprite.texture_filter
	add_child(_mesh_node)

	# Keep AnimatedSprite2D intact in the tree for compatibility, hide flat 4-vertex draw
	sprite.stop()
	sprite.self_modulate.a = 0.0


func _setup_slime_particles() -> void:
	var droplet_tex := _create_droplet_texture()

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	grad.colors = PackedColorArray([
		Color(0.38, 0.82, 1.0, 0.88),
		Color(0.18, 0.58, 0.96, 0.6),
		Color(0.10, 0.42, 0.86, 0.0)
	])

	var emit_pos := Vector2(_base_mesh_pos.x, _base_mesh_pos.y + _slime_bottom_local_y)

	_trail_particles = CPUParticles2D.new()
	_trail_particles.name = "SlimeTrailParticles"
	_trail_particles.position = emit_pos
	_trail_particles.texture = droplet_tex
	_trail_particles.emitting = false
	_trail_particles.amount = 24
	_trail_particles.lifetime = 0.72
	_trail_particles.randomness = 0.35
	_trail_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_trail_particles.emission_rect_extents = Vector2(18.0, 2.0)
	_trail_particles.direction = Vector2(0.0, -1.0)
	_trail_particles.spread = 35.0
	_trail_particles.gravity = Vector2(0.0, 120.0)
	_trail_particles.initial_velocity_min = 12.0
	_trail_particles.initial_velocity_max = 30.0
	_trail_particles.scale_amount_min = 0.55
	_trail_particles.scale_amount_max = 1.05
	_trail_particles.color_ramp = grad
	add_child(_trail_particles)

	_splash_particles = CPUParticles2D.new()
	_splash_particles.name = "SlimeSplashParticles"
	_splash_particles.position = emit_pos
	_splash_particles.texture = droplet_tex
	_splash_particles.emitting = false
	_splash_particles.one_shot = true
	_splash_particles.explosiveness = 0.92
	_splash_particles.amount = 14
	_splash_particles.lifetime = 0.48
	_splash_particles.randomness = 0.4
	_splash_particles.direction = Vector2(0.0, -1.0)
	_splash_particles.spread = 78.0
	_splash_particles.gravity = Vector2(0.0, 560.0)
	_splash_particles.initial_velocity_min = 75.0
	_splash_particles.initial_velocity_max = 165.0
	_splash_particles.scale_amount_min = 0.5
	_splash_particles.scale_amount_max = 1.15
	_splash_particles.color_ramp = grad
	add_child(_splash_particles)


func _create_droplet_texture() -> ImageTexture:
	var size := 14
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	var radius := size * 0.46
	for y in range(size):
		for x in range(size):
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(center) / radius
			if dist <= 1.0:
				var alpha := clampf((1.0 - dist * dist) * 1.15, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.55, 0.88, 1.0, alpha))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(img)


func _detect_virtual_floor() -> void:
	var space := get_world_2d().direct_space_state
	if space == null:
		_use_virtual_floor = true
		_virtual_floor_y = global_position.y
		return
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0.0, 2000.0))
	var exclude_rids: Array[RID] = [get_rid()]
	query.exclude = exclude_rids
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		_use_virtual_floor = true
		_virtual_floor_y = global_position.y


func _is_grounded() -> bool:
	if _use_virtual_floor:
		return global_position.y >= _virtual_floor_y - 0.5 and velocity.y >= 0.0
	return is_on_floor()


func _get_horizontal_input() -> float:
	var dir := Input.get_axis("ui_left", "ui_right")
	if dir == 0.0:
		if Input.is_physical_key_pressed(KEY_A):
			dir -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			dir += 1.0
	return clampf(dir, -1.0, 1.0)


func _is_jump_just_pressed() -> bool:
	return Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up")


func _is_jump_just_released() -> bool:
	return Input.is_action_just_released("ui_accept") or Input.is_action_just_released("ui_up")


func _update_continuous_frame_blend(delta: float) -> void:
	if _mesh_node == null or _shader_mat == null or _frames.is_empty():
		return

	var speed_ratio := clampf(absf(velocity.x) / max_speed, 0.0, 1.0)
	var fps := lerpf(base_frame_rate, move_frame_rate, speed_ratio)
	_anim_phase = fmod(_anim_phase + delta * fps, float(_frames.size()))

	var idx_a: int = int(floorf(_anim_phase)) % _frames.size()
	var idx_b: int = (idx_a + 1) % _frames.size()
	var blend: float = _anim_phase - floorf(_anim_phase)

	_mesh_node.texture = _frames[idx_a]
	_shader_mat.set_shader_parameter("next_texture", _frames[idx_b])
	_shader_mat.set_shader_parameter("frame_blend", blend)

	var face_left := true if lock_face_left else (_facing_dir < 0.0)
	sprite.flip_h = face_left
	_shader_mat.set_shader_parameter("flip_x", 1.0 if face_left else 0.0)


func _update_slime_jiggle(delta: float, grounded: bool) -> void:
	var target_node: Node2D = _mesh_node
	if target_node == null:
		target_node = sprite
	var speed_ratio := clampf(absf(velocity.x) / max_speed, 0.0, 1.0)
	var target_y := 1.0

	if not grounded:
		target_y = clampf(1.0 + absf(velocity.y) / 1350.0, 0.85, 1.3)
	elif speed_ratio > 0.06:
		target_y = 1.0 + sin(_anim_time * move_undulate_speed) * move_undulate_amount * (0.45 + 0.55 * speed_ratio)
	else:
		target_y = 1.0 + sin(_anim_time * idle_breathe_speed) * idle_breathe_amount

	var force := (target_y - _squash_y) * spring_stiffness
	_squash_vel += force * delta
	_squash_vel *= exp(-spring_damping * delta)
	_squash_y += _squash_vel * delta
	_squash_y = clampf(_squash_y, 0.58, 1.45)

	var squash_x := 1.0 / sqrt(_squash_y)
	var smooth_factor := 1.0 - exp(-16.0 * delta)

	var target_scale := Vector2(_base_mesh_scale.x * squash_x, _base_mesh_scale.y * _squash_y)
	target_node.scale = target_node.scale.lerp(target_scale, smooth_factor * 1.35)

	# Anchor slime bottom firmly at _slime_bottom_local_y during squash & stretch
	var current_ratio_y := target_node.scale.y / maxf(0.001, _base_mesh_scale.y)
	target_node.position.y = _base_mesh_pos.y + _slime_bottom_local_y * (1.0 - current_ratio_y)
	target_node.skew = lerpf(target_node.skew, (velocity.x / max_speed) * max_lean_skew, smooth_factor)

	if _shader_mat != null:
		var target_inertia := clampf(-velocity.x / max_speed * 0.25, -0.28, 0.28)
		_shader_inertia = lerpf(_shader_inertia, target_inertia, 1.0 - exp(-10.0 * delta))
		_shader_mat.set_shader_parameter("inertia_skew", _shader_inertia)
		_shader_mat.set_shader_parameter("squish_amount", clampf(1.0 - _squash_y, -0.35, 0.35))
		_shader_mat.set_shader_parameter("wobble_strength", lerpf(0.055, 0.095, speed_ratio))


func _update_particles(grounded: bool) -> void:
	if _trail_particles == null:
		return
	_trail_particles.emitting = grounded and absf(velocity.x) > 22.0


func _emit_splash(count: int) -> void:
	if _splash_particles == null:
		return
	_splash_particles.amount = count
	_splash_particles.restart()
	_splash_particles.emitting = true
