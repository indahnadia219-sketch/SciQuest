extends Sprite2D

const LOCK_TEX := preload("res://aset/ui/gembok.png")

@onready var _lvl1_btn: Button = $Level/Level1Button
@onready var _lvl2_btn: Button = $Level/Level2Button
@onready var _lvl3_btn: Button = $Level/Level3Button

var _lock_icons: Dictionary = {}


func _ready() -> void:
	_setup_level_button(_lvl1_btn, 1)
	_setup_level_button(_lvl2_btn, 2)
	_setup_level_button(_lvl3_btn, 3)


func _setup_level_button(btn: Button, lvl: int) -> void:
	var unlocked := GameProgress.is_level_unlocked(lvl)
	if unlocked:
		var normal_sb := StyleBoxFlat.new()
		normal_sb.bg_color = Color(1, 1, 1, 0.0)
		normal_sb.border_color = Color(1, 1, 1, 0.0)
		normal_sb.set_border_width_all(3)
		normal_sb.set_corner_radius_all(12)

		var hover_sb := StyleBoxFlat.new()
		hover_sb.bg_color = Color(1.0, 0.98, 1.0, 0.14)
		hover_sb.border_color = Color(1.0, 0.94, 0.66, 0.95)
		hover_sb.set_border_width_all(3)
		hover_sb.set_corner_radius_all(12)
		hover_sb.shadow_color = Color(0.08, 0.03, 0.20, 0.62)
		hover_sb.shadow_size = 10
		hover_sb.shadow_offset = Vector2(0, 6)

		var pressed_sb := hover_sb.duplicate() as StyleBoxFlat
		pressed_sb.bg_color = Color(0.20, 0.08, 0.35, 0.18)
		pressed_sb.shadow_size = 3
		pressed_sb.shadow_offset = Vector2(0, 2)

		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", pressed_sb)
		btn.add_theme_stylebox_override("focus", normal_sb)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ButtonFX.attach_control_lift(btn)
	else:
		var lock_normal := StyleBoxFlat.new()
		lock_normal.bg_color = Color(0.16, 0.10, 0.30, 0.52)
		lock_normal.border_color = Color(0.25, 0.16, 0.44, 0.85)
		lock_normal.set_border_width_all(3)
		lock_normal.set_corner_radius_all(12)

		var lock_hover := lock_normal.duplicate() as StyleBoxFlat
		lock_hover.bg_color = Color(0.18, 0.11, 0.34, 0.62)
		lock_hover.border_color = Color(0.68, 0.52, 0.90, 0.95)
		lock_hover.shadow_color = Color(0.08, 0.03, 0.20, 0.55)
		lock_hover.shadow_size = 8
		lock_hover.shadow_offset = Vector2(0, 5)

		btn.add_theme_stylebox_override("normal", lock_normal)
		btn.add_theme_stylebox_override("hover", lock_hover)
		btn.add_theme_stylebox_override("pressed", lock_hover)
		btn.add_theme_stylebox_override("focus", lock_normal)
		btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
		ButtonFX.attach_control_lift(btn)

		var lock_icon := TextureRect.new()
		lock_icon.name = "LockIcon"
		lock_icon.texture = LOCK_TEX
		lock_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.position = Vector2((btn.size.x - 44.0) * 0.5, (btn.size.y - 48.0) * 0.5)
		lock_icon.size = Vector2(44.0, 48.0)
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lock_icon)
		_lock_icons[lvl] = lock_icon


func _shake_locked(btn: Button, lvl: int) -> void:
	var icon := _lock_icons.get(lvl, null) as Control
	var target: Control = icon if icon != null else btn
	var base_x := target.position.x
	var tw := target.create_tween()
	tw.tween_property(target, "position:x", base_x - 5.0, 0.04)
	tw.tween_property(target, "position:x", base_x + 5.0, 0.05)
	tw.tween_property(target, "position:x", base_x - 3.0, 0.05)
	tw.tween_property(target, "position:x", base_x, 0.04)


func _on_level_1_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/level1.tscn")


func _on_level_2_button_pressed() -> void:
	if not GameProgress.is_level_unlocked(2):
		_shake_locked(_lvl2_btn, 2)
		return
	get_tree().change_scene_to_file("res://scenes/level_2.tscn")


func _on_level_3_button_pressed() -> void:
	if not GameProgress.is_level_unlocked(3):
		_shake_locked(_lvl3_btn, 3)
		return
	get_tree().change_scene_to_file("res://scenes/level_3.tscn")
