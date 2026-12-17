class_name ButtonFX
extends RefCounted

## Efek hover & klik timbul dengan bayangan untuk tombol Sprite2D dan Control.


static func attach_sprite_button(sprite: Sprite2D, btn: Button) -> void:
	if sprite == null or btn == null:
		return

	sprite.set_meta("fx_base_pos", sprite.position)
	sprite.set_meta("fx_base_scale", sprite.scale)

	var shadow := Sprite2D.new()
	shadow.name = "FxShadow"
	shadow.texture = sprite.texture
	shadow.z_index = -1
	shadow.modulate = Color(0.06, 0.02, 0.16, 0.0)
	shadow.position = Vector2(3.0 / maxf(sprite.scale.x, 0.01), 6.0 / maxf(sprite.scale.y, 0.01))
	sprite.add_child(shadow)
	sprite.set_meta("fx_shadow", shadow)

	btn.mouse_entered.connect(func() -> void:
		_animate_sprite(sprite, true, false)
	)
	btn.mouse_exited.connect(func() -> void:
		_animate_sprite(sprite, false, false)
	)
	btn.button_down.connect(func() -> void:
		_animate_sprite(sprite, true, true)
	)
	btn.button_up.connect(func() -> void:
		_animate_sprite(sprite, btn.is_hovered(), false)
	)


static func update_sprite_base(sprite: Sprite2D, new_scale: Vector2) -> void:
	if sprite == null:
		return
	sprite.set_meta("fx_base_scale", new_scale)
	var shadow := sprite.get_meta("fx_shadow", null) as Sprite2D
	if is_instance_valid(shadow):
		shadow.texture = sprite.texture
		shadow.position = Vector2(3.0 / maxf(new_scale.x, 0.01), 6.0 / maxf(new_scale.y, 0.01))


static func _animate_sprite(sprite: Sprite2D, hovered: bool, pressed: bool) -> void:
	if not is_instance_valid(sprite):
		return
	var base_pos: Vector2 = sprite.get_meta("fx_base_pos", sprite.position)
	var base_scale: Vector2 = sprite.get_meta("fx_base_scale", sprite.scale)
	var shadow := sprite.get_meta("fx_shadow", null) as Sprite2D

	var target_pos := base_pos
	var target_scale := base_scale
	var target_mod := Color.WHITE
	var shadow_alpha := 0.0
	var shadow_off := Vector2(3.0 / maxf(base_scale.x, 0.01), 6.0 / maxf(base_scale.y, 0.01))

	if pressed:
		target_pos = base_pos + Vector2(0.0, 2.0)
		target_scale = base_scale * 0.97
		target_mod = Color(0.96, 0.96, 0.96, 1.0)
		shadow_alpha = 0.28
		shadow_off = Vector2(1.5 / maxf(base_scale.x, 0.01), 3.0 / maxf(base_scale.y, 0.01))
	elif hovered:
		target_pos = base_pos + Vector2(0.0, -4.0)
		target_scale = base_scale * 1.05
		target_mod = Color(1.06, 1.06, 1.06, 1.0)
		shadow_alpha = 0.48
		shadow_off = Vector2(4.0 / maxf(base_scale.x, 0.01), 9.0 / maxf(base_scale.y, 0.01))

	var tw := sprite.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "position", target_pos, 0.09)
	tw.tween_property(sprite, "scale", target_scale, 0.09)
	tw.tween_property(sprite, "modulate", target_mod, 0.09)
	if is_instance_valid(shadow):
		tw.tween_property(shadow, "modulate:a", shadow_alpha, 0.09)
		tw.tween_property(shadow, "position", shadow_off, 0.09)


static func attach_control_lift(ctrl: Control, trigger_btn: BaseButton = null) -> void:
	if ctrl == null:
		return
	var btn: BaseButton = trigger_btn if trigger_btn != null else (ctrl as BaseButton)
	if btn == null:
		return

	ctrl.set_meta("fx_base_pos", ctrl.position)
	ctrl.set_meta("fx_base_scale", ctrl.scale)

	btn.mouse_entered.connect(func() -> void:
		_animate_control(ctrl, true, false)
	)
	btn.mouse_exited.connect(func() -> void:
		_animate_control(ctrl, false, false)
	)
	btn.button_down.connect(func() -> void:
		_animate_control(ctrl, true, true)
	)
	btn.button_up.connect(func() -> void:
		_animate_control(ctrl, btn.is_hovered(), false)
	)


static func _animate_control(ctrl: Control, hovered: bool, pressed: bool) -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var base_pos: Vector2 = ctrl.get_meta("fx_base_pos", ctrl.position)
	var base_scale: Vector2 = ctrl.get_meta("fx_base_scale", ctrl.scale)

	var target_pos := base_pos
	var target_scale := base_scale
	var target_mod := Color.WHITE

	if pressed:
		target_pos = base_pos + Vector2(0.0, 2.0)
		target_scale = base_scale * 0.97
	elif hovered:
		target_pos = base_pos + Vector2(0.0, -3.0)
		target_scale = base_scale * 1.04
		target_mod = Color(1.05, 1.05, 1.05, 1.0)

	var tw := ctrl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ctrl, "position", target_pos, 0.08)
	tw.tween_property(ctrl, "scale", target_scale, 0.08)
	tw.tween_property(ctrl, "modulate", target_mod, 0.08)
