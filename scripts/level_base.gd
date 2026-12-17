extends Sprite2D

## Script dasar untuk Level 1, 2, dan 3:
## - Tombol Home (Kembali) menuju Main Menu
## - Tombol Jeda / Lanjut (swap ke tombol Play + animasi kotak jeda tanpa bayangan di tombol Play)
## - Gerigi berputar di tempat seperti roda & melayang, dapat diklik untuk mengambil point gear
## - Tombol Jawab Kuis (membuka scene Pertanyaan) dan Selesai (menuju Skor Akhir & buka gembok level berikutnya)

const PLAY_TEX := preload("res://aset/ui/play.png")

@onready var _kembali: Sprite2D = $Kembali
@onready var _home_btn: Button = $Kembali/HomeButton
@onready var _lanjut: Sprite2D = $Lanjut
@onready var _pause_btn: Button = $Lanjut/PauseButton
@onready var _gerigi: Sprite2D = get_node_or_null("Gerigi")
@onready var _gerigi_point: Sprite2D = get_node_or_null("GerigiPoint")

var _level_number: int = 1
var _got_gear: bool = false
var _quiz_answered: bool = false
var _quiz_correct: bool = false

var _pause_texture: Texture2D
var _pause_scale: Vector2
var _play_texture: AtlasTexture
var _play_scale := Vector2(0.54, 0.54)

var _gerigi_base_y: float = 0.0
var _hover_time: float = 0.0
var _is_paused: bool = false
var _quiz_open: bool = false

var _gear_count_label: Label
var _hud_layer: CanvasLayer
var _quiz_btn: Button
var _finish_btn: Button

var _quiz_layer: CanvasLayer
var _quiz_dim: ColorRect
var _quiz_node: Node2D

var _pause_layer: CanvasLayer
var _pause_dim: ColorRect
var _pause_panel: PanelContainer
var _pause_play_wrap: Control
var _pause_title: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kembali.process_mode = Node.PROCESS_MODE_ALWAYS
	_lanjut.process_mode = Node.PROCESS_MODE_ALWAYS

	_detect_level_number()

	_pause_texture = _lanjut.texture
	_pause_scale = _lanjut.scale

	_play_texture = AtlasTexture.new()
	_play_texture.atlas = PLAY_TEX
	_play_texture.region = Rect2(24, 3, 120, 114)

	if _gerigi != null:
		_gerigi.process_mode = Node.PROCESS_MODE_PAUSABLE
		_gerigi_base_y = _gerigi.position.y
		_setup_gear_pickup()

	_setup_gear_point_counter()
	_setup_pertanyaan_popup()
	_build_action_hud()

	ButtonFX.attach_sprite_button(_kembali, _home_btn)
	ButtonFX.attach_sprite_button(_lanjut, _pause_btn)

	_build_pause_overlay()


func _detect_level_number() -> void:
	if name.contains("2"):
		_level_number = 2
	elif name.contains("3"):
		_level_number = 3
	else:
		_level_number = 1


func _setup_gear_point_counter() -> void:
	if _gerigi_point == null:
		return
	var patch := Panel.new()
	patch.name = "GearCountPatch"
	patch.position = Vector2(58.0, -76.0)
	patch.size = Vector2(140.0, 150.0)
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.62, 0.16, 0.86, 1.0)
	sb.set_corner_radius_all(18)
	patch.add_theme_stylebox_override("panel", sb)
	_gerigi_point.add_child(patch)

	_gear_count_label = Label.new()
	_gear_count_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gear_count_label.text = "0"
	_gear_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gear_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gear_count_label.add_theme_font_size_override("font_size", 116)
	_gear_count_label.add_theme_color_override("font_color", Color.WHITE)
	_gear_count_label.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.25))
	_gear_count_label.add_theme_constant_override("outline_size", 18)
	patch.add_child(_gear_count_label)


func _setup_gear_pickup() -> void:
	var gear_btn := Button.new()
	gear_btn.name = "GearButton"
	gear_btn.offset_left = -380.0
	gear_btn.offset_top = -380.0
	gear_btn.offset_right = 380.0
	gear_btn.offset_bottom = 380.0
	gear_btn.flat = true
	gear_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gear_btn.pressed.connect(_on_gear_clicked)
	_gerigi.add_child(gear_btn)


func _on_gear_clicked() -> void:
	if _got_gear or _is_paused or _quiz_open:
		return
	_got_gear = true
	if _gear_count_label != null:
		_gear_count_label.text = "1"
	if _gerigi != null:
		var btn := _gerigi.get_node_or_null("GearButton") as Button
		if btn != null:
			btn.disabled = true
		var tw := _gerigi.create_tween()
		tw.set_parallel(true)
		tw.tween_property(_gerigi, "scale", _gerigi.scale * 1.45, 0.22)
		tw.tween_property(_gerigi, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(_gerigi):
				_gerigi.visible = false
		)


func _setup_pertanyaan_popup() -> void:
	for candidate in ["Pertanyaan1", "Pertanyaan 2", "Pertanyaan3"]:
		var node := get_node_or_null(candidate) as Node2D
		if node != null:
			_quiz_node = node
			break

	if _quiz_node == null:
		return

	_quiz_layer = CanvasLayer.new()
	_quiz_layer.layer = 18
	_quiz_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_quiz_layer.visible = false
	add_child(_quiz_layer)

	_quiz_dim = ColorRect.new()
	_quiz_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_quiz_dim.color = Color(0.06, 0.04, 0.16, 0.62)
	_quiz_layer.add_child(_quiz_dim)

	# Pindahkan popup pertanyaan ke CanvasLayer agar selalu pas di tengah layar 1280x720
	_quiz_node.reparent(_quiz_layer, false)
	if _quiz_node is Sprite2D:
		_quiz_node.position = Vector2(640.0, 360.0)
	else:
		_quiz_node.position = Vector2.ZERO
		for c in _quiz_node.get_children():
			if c is Sprite2D:
				c.position = Vector2(640.0, 360.0)
	_quiz_node.visible = true

	if _quiz_node.has_signal("answered"):
		_quiz_node.answered.connect(_on_quiz_answered)


func _build_action_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud_layer)

	var hbox := HBoxContainer.new()
	hbox.anchor_left = 0.5
	hbox.anchor_right = 0.5
	hbox.offset_left = -165.0
	hbox.offset_top = 18.0
	hbox.offset_right = 165.0
	hbox.offset_bottom = 66.0
	hbox.add_theme_constant_override("separation", 12)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_hud_layer.add_child(hbox)

	_quiz_btn = _create_hud_button("JAWAB KUIS", Color(0.55, 0.24, 0.80), Color(0.68, 0.34, 0.92))
	_quiz_btn.pressed.connect(_on_open_quiz_pressed)
	hbox.add_child(_quiz_btn)

	_finish_btn = _create_hud_button("SELESAI", Color(0.22, 0.68, 0.42), Color(0.28, 0.80, 0.50))
	_finish_btn.pressed.connect(_on_finish_level_pressed)
	hbox.add_child(_finish_btn)


func _create_hud_button(label_text: String, bg_col: Color, hover_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(152, 46)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_outline_color", Color(0.14, 0.06, 0.26))
	btn.add_theme_constant_override("outline_size", 4)

	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = bg_col
	normal_sb.border_color = Color(0.18, 0.08, 0.32)
	normal_sb.set_border_width_all(3)
	normal_sb.set_corner_radius_all(10)

	var hover_sb := normal_sb.duplicate() as StyleBoxFlat
	hover_sb.bg_color = hover_col
	hover_sb.border_color = Color(1.0, 0.95, 0.65)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", normal_sb)
	btn.add_theme_stylebox_override("focus", normal_sb)
	btn.add_theme_stylebox_override("disabled", normal_sb)
	return btn


func _on_open_quiz_pressed() -> void:
	if _is_paused or _quiz_open or _quiz_answered or _quiz_layer == null:
		return
	_quiz_open = true
	get_tree().paused = true
	_quiz_layer.visible = true
	if _quiz_node != null and _quiz_node.has_method("reset_quiz"):
		_quiz_node.reset_quiz()


func _on_quiz_answered(is_correct: bool) -> void:
	_quiz_answered = true
	_quiz_correct = is_correct
	_quiz_open = false
	get_tree().paused = false
	if _quiz_layer != null:
		_quiz_layer.visible = false
	if _quiz_btn != null:
		_quiz_btn.disabled = true
		_quiz_btn.text = "KUIS: BENAR" if is_correct else "KUIS: SALAH"


func _on_finish_level_pressed() -> void:
	_is_paused = false
	_quiz_open = false
	get_tree().paused = false
	GameProgress.finish_level(_level_number, _quiz_correct, _got_gear)
	get_tree().change_scene_to_file("res://scenes/skor akhir.tscn")


func _process(delta: float) -> void:
	if _is_paused or _quiz_open:
		return

	if _gerigi != null and _gerigi.visible:
		_hover_time += delta
		_gerigi.rotation += delta * 2.2
		_gerigi.position.y = _gerigi_base_y + sin(_hover_time * 2.8) * 6.0


func _unhandled_input(event: InputEvent) -> void:
	if _quiz_open:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_pause_button_pressed()


func _on_home_button_pressed() -> void:
	_is_paused = false
	_quiz_open = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main menu.tscn")


func _on_pause_button_pressed() -> void:
	if _quiz_open:
		return
	_set_paused(not _is_paused)


func _set_paused(paused_state: bool) -> void:
	_is_paused = paused_state
	get_tree().paused = paused_state

	if paused_state:
		_lanjut.texture = _play_texture
		_pause_btn.offset_left = -58.0
		_pause_btn.offset_top = -55.0
		_pause_btn.offset_right = 58.0
		_pause_btn.offset_bottom = 55.0
		ButtonFX.update_sprite_base(_lanjut, _play_scale)
		_lanjut.scale = _play_scale * 0.82
		var btn_tw := create_tween()
		btn_tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		btn_tw.tween_property(_lanjut, "scale", _play_scale, 0.20)
		_animate_pause_overlay_in()
	else:
		_lanjut.texture = _pause_texture
		_pause_btn.offset_left = -360.0
		_pause_btn.offset_top = -350.0
		_pause_btn.offset_right = 360.0
		_pause_btn.offset_bottom = 350.0
		ButtonFX.update_sprite_base(_lanjut, _pause_scale)
		_lanjut.scale = _pause_scale * 0.82
		var btn_tw := create_tween()
		btn_tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		btn_tw.tween_property(_lanjut, "scale", _pause_scale, 0.20)
		_animate_pause_overlay_out()


func _build_pause_overlay() -> void:
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 20
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_layer.visible = false
	add_child(_pause_layer)

	_pause_dim = ColorRect.new()
	_pause_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_dim.color = Color(0.06, 0.04, 0.16, 0.56)
	_pause_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_layer.add_child(_pause_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_layer.add_child(center)

	_pause_panel = PanelContainer.new()
	_pause_panel.custom_minimum_size = Vector2(390, 0)
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.67, 0.70, 0.88, 0.96)
	panel_sb.border_color = Color(0.24, 0.14, 0.42, 1.0)
	panel_sb.set_border_width_all(5)
	panel_sb.set_corner_radius_all(14)
	panel_sb.content_margin_left = 24
	panel_sb.content_margin_right = 24
	panel_sb.content_margin_top = 20
	panel_sb.content_margin_bottom = 22
	_pause_panel.add_theme_stylebox_override("panel", panel_sb)
	center.add_child(_pause_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_panel.add_child(vbox)

	_pause_title = Label.new()
	_pause_title.text = "GAME DIJEDA"
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 28)
	_pause_title.add_theme_color_override("font_color", Color.WHITE)
	_pause_title.add_theme_color_override("font_outline_color", Color(0.20, 0.10, 0.38))
	_pause_title.add_theme_constant_override("outline_size", 6)
	vbox.add_child(_pause_title)

	# Tombol Play di tengah kotak Game Dijeda: tanpa bayangan, diam di tempat, interaksi tombol biasa
	var slot := CenterContainer.new()
	slot.custom_minimum_size = Vector2(88, 84)
	vbox.add_child(slot)

	_pause_play_wrap = Control.new()
	_pause_play_wrap.custom_minimum_size = Vector2(78, 74)
	slot.add_child(_pause_play_wrap)

	var play_icon := TextureRect.new()
	play_icon.texture = _play_texture
	play_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	play_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	play_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_play_wrap.add_child(play_icon)

	var resume_overlay_btn := Button.new()
	resume_overlay_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	resume_overlay_btn.flat = true
	resume_overlay_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resume_overlay_btn.pressed.connect(_on_pause_button_pressed)
	_pause_play_wrap.add_child(resume_overlay_btn)

	var normal_sb := StyleBoxEmpty.new()
	var hover_sb := StyleBoxEmpty.new()
	resume_overlay_btn.add_theme_stylebox_override("normal", normal_sb)
	resume_overlay_btn.add_theme_stylebox_override("hover", hover_sb)
	resume_overlay_btn.add_theme_stylebox_override("pressed", hover_sb)
	resume_overlay_btn.add_theme_stylebox_override("focus", normal_sb)

	resume_overlay_btn.mouse_entered.connect(func() -> void:
		play_icon.modulate = Color(1.10, 1.10, 1.10, 1.0)
	)
	resume_overlay_btn.mouse_exited.connect(func() -> void:
		play_icon.modulate = Color.WHITE
	)
	resume_overlay_btn.button_down.connect(func() -> void:
		play_icon.modulate = Color(0.90, 0.90, 0.90, 1.0)
	)
	resume_overlay_btn.button_up.connect(func() -> void:
		play_icon.modulate = Color(1.10, 1.10, 1.10, 1.0) if resume_overlay_btn.is_hovered() else Color.WHITE
	)

	var sub := Label.new()
	sub.text = "Tekan tombol Play untuk melanjutkan"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.16, 0.11, 0.28))
	vbox.add_child(sub)


func _animate_pause_overlay_in() -> void:
	_pause_layer.visible = true
	_pause_dim.modulate.a = 0.0
	_pause_panel.modulate.a = 0.0
	_pause_panel.pivot_offset = _pause_panel.size * 0.5
	_pause_panel.scale = Vector2(0.78, 0.78)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_pause_dim, "modulate:a", 1.0, 0.18)
	tw.tween_property(_pause_panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(_pause_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animate_pause_overlay_out() -> void:
	_pause_panel.pivot_offset = _pause_panel.size * 0.5
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_pause_dim, "modulate:a", 0.0, 0.14)
	tw.tween_property(_pause_panel, "modulate:a", 0.0, 0.14)
	tw.tween_property(_pause_panel, "scale", Vector2(0.84, 0.84), 0.14)
	tw.chain().tween_callback(func() -> void:
		if not _is_paused:
			_pause_layer.visible = false
	)
