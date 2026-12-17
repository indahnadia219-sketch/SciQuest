extends Node2D

## Pengendali popup Pertanyaan (opsi A, B, C) pada Level 1, 2, dan 3.

signal answered(is_correct: bool)

@export_range(0, 2) var correct_option: int = 0

var _locked: bool = false
var _buttons: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var container := _find_sprite_container()
	if container == null:
		return
	var names: Array[String] = ["OptionA", "OptionB", "OptionC"]
	for idx in range(3):
		var btn_name: String = names[idx]
		var btn := container.get_node_or_null(btn_name) as Button
		if btn != null:
			_setup_option_button(btn, idx)
			_buttons.append(btn)


func _find_sprite_container() -> Node:
	if has_node("OptionA"):
		return self
	for child in get_children():
		if child.has_node("OptionA"):
			return child
	return self


func reset_quiz() -> void:
	_locked = false
	for btn in _buttons:
		btn.disabled = false
		_apply_idle_style(btn)


func _setup_option_button(btn: Button, idx: int) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_idle_style(btn)
	btn.pressed.connect(func() -> void:
		_on_option_pressed(idx)
	)


func _apply_idle_style(btn: Button) -> void:
	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = Color(1, 1, 1, 0.0)
	normal_sb.border_color = Color(1, 1, 1, 0.0)
	normal_sb.set_border_width_all(4)
	normal_sb.set_corner_radius_all(16)

	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(1, 1, 1, 0.14)
	hover_sb.border_color = Color(1.0, 0.96, 0.65, 0.95)
	hover_sb.set_border_width_all(4)
	hover_sb.set_corner_radius_all(16)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)
	btn.add_theme_stylebox_override("focus", normal_sb)
	btn.add_theme_stylebox_override("disabled", normal_sb)


func _on_option_pressed(idx: int) -> void:
	if _locked:
		return
	_locked = true
	var is_correct := (idx == correct_option)

	for i in range(_buttons.size()):
		var btn := _buttons[i]
		btn.disabled = true
		var sb := StyleBoxFlat.new()
		sb.set_border_width_all(6)
		sb.set_corner_radius_all(16)
		if i == correct_option:
			sb.bg_color = Color(0.18, 0.80, 0.42, 0.30)
			sb.border_color = Color(0.22, 0.92, 0.48, 1.0)
		elif i == idx and not is_correct:
			sb.bg_color = Color(0.88, 0.22, 0.28, 0.34)
			sb.border_color = Color(0.95, 0.25, 0.30, 1.0)
		else:
			sb.bg_color = Color(0, 0, 0, 0.0)
			sb.border_color = Color(0, 0, 0, 0.0)
		btn.add_theme_stylebox_override("disabled", sb)

	await get_tree().create_timer(0.55, true).timeout
	answered.emit(is_correct)
