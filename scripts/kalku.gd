extends CharacterBody2D
class_name KalkuPlayer

signal state_changed(state_name: String)
signal hp_changed(current_hp: int, max_hp: int)

enum State { IDLE, WALK, RUN, JUMP, SHOOT, HURT, DIE }

@export_group("Movement")
@export var walk_speed: float = 145.0
@export var run_speed: float = 285.0
@export var acceleration: float = 1600.0
@export var friction: float = 1500.0
@export var jump_velocity: float = -490.0
@export var gravity_scale: float = 1.15
@export var coyote_time: float = 0.12

@export_group("Combat & Health")
@export var max_hp: int = 5
@export var hurt_knockback: Vector2 = Vector2(-190.0, -240.0)
@export var invuln_duration: float = 0.65

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var muzzle: Marker2D = $Muzzle

const ENERGY_ORB_SCENE := preload("res://scenes/energy_orb.tscn")

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var _state: State = State.IDLE
var _facing: float = 1.0
var _walk_mode: bool = false
var _coyote_timer: float = 0.0
var _invuln_timer: float = 0.0
var _shoot_fired: bool = false
var _spawn_pos: Vector2 = Vector2.ZERO
var _hp: int = 5
var _floor_checked: bool = false
var _use_virtual_floor: bool = false
var _virtual_floor_y: float = 0.0


func _ready() -> void:
	add_to_group("player")
	_spawn_pos = global_position
	_hp = max_hp
	if sprite != null:
		sprite.animation_finished.connect(_on_animation_finished)
		sprite.frame_changed.connect(_on_frame_changed)
		sprite.play(&"idle")
	_emit_state()
	hp_changed.emit(_hp, max_hp)


func _physics_process(delta: float) -> void:
	if not _floor_checked:
		_floor_checked = true
		_detect_virtual_floor()

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
		sprite.modulate.a = 0.6 if fmod(_invuln_timer * 14.0, 2.0) < 1.0 else 1.0
	elif sprite.modulate.a < 1.0:
		sprite.modulate.a = 1.0

	# Respawn hotkey when dead
	if Input.is_physical_key_pressed(KEY_R) and _state == State.DIE:
		respawn()
		return

	var grounded := _is_grounded()

	# Gravity always applies
	if not grounded:
		var fall_mult := 1.22 if velocity.y > 0.0 else 1.0
		velocity.y += _gravity * gravity_scale * fall_mult * delta
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	else:
		_coyote_timer = coyote_time

	# Dead state: slide to stop on floor and keep final frame
	if _state == State.DIE:
		velocity.x = move_toward(velocity.x, 0.0, friction * 0.7 * delta)
		_apply_motion(delta)
		return

	# Manual test triggers for Hurt (H) and Die (K)
	if Input.is_action_just_pressed(&"hurt") or Input.is_physical_key_pressed(KEY_H):
		if _state != State.HURT and _invuln_timer <= 0.0:
			take_damage(1, -_facing)
	if Input.is_action_just_pressed(&"die") or Input.is_physical_key_pressed(KEY_K):
		trigger_die()
		return

	# Hurt state: lock controls briefly during stagger
	if _state == State.HURT:
		velocity.x = move_toward(velocity.x, 0.0, friction * 0.45 * delta)
		_apply_motion(delta)
		return

	# Shoot trigger (J)
	if Input.is_action_just_pressed(&"shoot") and _state != State.SHOOT:
		_start_shoot()

	# Horizontal movement
	var dir := _get_move_dir()
	var wants_walk := _walk_mode or Input.is_physical_key_pressed(KEY_SHIFT)
	var target_speed := walk_speed if wants_walk else run_speed

	if _state == State.SHOOT and grounded:
		velocity.x = move_toward(velocity.x, 0.0, friction * 0.8 * delta)
	elif dir != 0.0:
		_facing = signf(dir)
		_update_facing()
		velocity.x = move_toward(velocity.x, dir * target_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	# Jump trigger (Space / W / Up)
	if Input.is_action_just_pressed(&"jump") and _coyote_timer > 0.0 and _state != State.SHOOT:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_set_state(State.JUMP)

	if Input.is_action_just_released(&"jump") and velocity.y < -150.0:
		velocity.y *= 0.55

	_apply_motion(delta)
	grounded = _is_grounded()

	# Update locomotion animations when not locked in SHOOT
	if _state != State.SHOOT:
		if not grounded:
			_set_state(State.JUMP)
			_sync_jump_frame()
		elif absf(velocity.x) > 12.0:
			_set_state(State.WALK if wants_walk else State.RUN)
		else:
			_set_state(State.IDLE)


func toggle_walk_mode() -> bool:
	_walk_mode = not _walk_mode
	return _walk_mode


func set_walk_mode(enabled: bool) -> void:
	_walk_mode = enabled


func trigger_preview_animation(anim_name: String) -> void:
	match anim_name:
		"idle":
			if _state == State.DIE:
				respawn()
			velocity = Vector2.ZERO
			_set_state(State.IDLE)
		"walk":
			if _state == State.DIE:
				respawn()
			_walk_mode = true
			_set_state(State.WALK)
			velocity.x = _facing * walk_speed
		"run":
			if _state == State.DIE:
				respawn()
			_walk_mode = false
			_set_state(State.RUN)
			velocity.x = _facing * run_speed
		"jump":
			if _state == State.DIE:
				respawn()
			if _is_grounded():
				velocity.y = jump_velocity
			_set_state(State.JUMP)
		"shoot":
			if _state == State.DIE:
				respawn()
			_start_shoot()
		"hurt":
			if _state == State.DIE:
				respawn()
			_invuln_timer = 0.0
			take_damage(1, -_facing)
		"die":
			trigger_die()


func take_damage(amount: int = 1, knock_dir: float = -1.0) -> void:
	if _state == State.DIE or _invuln_timer > 0.0:
		return
	_hp = maxi(0, _hp - amount)
	hp_changed.emit(_hp, max_hp)
	_invuln_timer = invuln_duration

	if _hp <= 0:
		trigger_die()
		return

	var kd := signf(knock_dir) if knock_dir != 0.0 else -_facing
	velocity = Vector2(absf(hurt_knockback.x) * kd, hurt_knockback.y)
	_set_state(State.HURT)


func trigger_die() -> void:
	if _state == State.DIE:
		return
	_hp = 0
	hp_changed.emit(_hp, max_hp)
	_invuln_timer = 0.0
	sprite.modulate.a = 1.0
	_set_state(State.DIE)


func respawn() -> void:
	global_position = _spawn_pos
	velocity = Vector2.ZERO
	_hp = max_hp
	_invuln_timer = 0.0
	sprite.modulate.a = 1.0
	hp_changed.emit(_hp, max_hp)
	_set_state(State.IDLE)


func _start_shoot() -> void:
	_shoot_fired = false
	_set_state(State.SHOOT)
	sprite.frame = 0
	sprite.play(&"shoot")


func _spawn_energy_orb() -> void:
	var orb := ENERGY_ORB_SCENE.instantiate()
	var spawn_x := muzzle.global_position.x if muzzle != null else global_position.x + 36.0 * _facing
	var spawn_y := muzzle.global_position.y if muzzle != null else global_position.y - 46.0
	orb.global_position = Vector2(spawn_x, spawn_y)
	orb.set("direction", _facing)
	get_tree().current_scene.add_child(orb)


func _on_frame_changed() -> void:
	if _state == State.SHOOT and not _shoot_fired and sprite.frame >= 1:
		_shoot_fired = true
		_spawn_energy_orb()


func _on_animation_finished() -> void:
	if _state == State.SHOOT:
		if not _shoot_fired:
			_shoot_fired = true
			_spawn_energy_orb()
		_set_state(State.IDLE if _is_grounded() else State.JUMP)
	elif _state == State.HURT:
		_set_state(State.IDLE if _is_grounded() else State.JUMP)


func _sync_jump_frame() -> void:
	if sprite.animation != &"jump":
		return
	# Frame 0: launch crouch | Frame 1: rising | Frame 2: apex/falling | Frame 3: landing prep
	sprite.pause()
	if velocity.y < -180.0:
		sprite.frame = 1
	elif velocity.y < 140.0:
		sprite.frame = 2
	else:
		sprite.frame = 3


func _set_state(new_state: State) -> void:
	var anim := _state_to_anim(new_state)
	var changed := _state != new_state
	_state = new_state

	if sprite.animation != anim or (new_state != State.JUMP and new_state != State.DIE and not sprite.is_playing()):
		sprite.play(anim)
	if new_state == State.DIE and changed:
		sprite.frame = 0
		sprite.play(&"die")

	if changed:
		_emit_state()


func _state_to_anim(s: State) -> StringName:
	match s:
		State.IDLE: return &"idle"
		State.WALK: return &"walk"
		State.RUN: return &"run"
		State.JUMP: return &"jump"
		State.SHOOT: return &"shoot"
		State.HURT: return &"hurt"
		State.DIE: return &"die"
	return &"idle"


func _emit_state() -> void:
	state_changed.emit(String(_state_to_anim(_state)))


func _update_facing() -> void:
	var flip := _facing < 0.0
	sprite.flip_h = flip
	if muzzle != null:
		muzzle.position.x = absf(muzzle.position.x) * _facing


func _get_move_dir() -> float:
	return Input.get_axis(&"move_left", &"move_right")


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


func _apply_motion(delta: float) -> void:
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
