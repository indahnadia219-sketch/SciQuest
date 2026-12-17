extends Sprite2D

## Script dasar untuk Level 1, 2, dan 3:
## - Tombol Home (Kembali) menuju Main Menu
## - Tombol Jeda / Lanjut (swap ke tombol Play + animasi kotak jeda tanpa tombol kedut-kedut)
## - Animasi Gerigi berputar di tempat seperti roda & melayang
## - Efek timbul + bayangan saat tombol diarahkan/diklik

const PLAY_TEX := preload("res://aset/ui/play.png")

@onready var _kembali: Sprite2D = $Kembali
@onready var _home_btn: Button = $Kembali/HomeButton
@onready var _lanjut: Sprite2D = $Lanjut
@onready var _pause_btn: Button = $Lanjut/PauseButton
@onready var _gerigi: Sprite2D = get_node_or_null("Gerigi")

var _pause_texture: Texture2D
var _pause_scale: Vector2
var _play_texture: AtlasTexture
var _play_scale := Vector2(0.54, 0.54)

var _gerigi_base_y: float = 0.0
var _hover_time: float = 0.0
var _is_paused: bool = false

var _pause_layer: CanvasLayer
var _pause_dim: ColorRect
var _pause_panel: PanelContainer
var _pause_play_wrap: Control
var _pause_title: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kembali.process_mode = Node.PROCESS_MODE_ALWAYS
	_lanjut.process_mode = Node.PROCESS_MODE_ALWAYS

	_pause_texture = _lanjut.texture
	_pause_scale = _lanjut.scale

	_play_texture = AtlasTexture.new()
	_play_texture.atlas = PLAY_TEX
	_play_texture.region = Rect2(24, 3, 120, 114)

	if _gerigi != null:
		_gerigi.process_mode = Node.PROCESS_MODE_PAUSABLE
		_gerigi_base_y = _gerigi.position.y

	ButtonFX.attach_sprite_button(_kembali, _home_btn)
	ButtonFX.attach_sprite_button(_lanjut, _pause_btn)

	_build_pause_overlay()


func _process(delta: float) -> void:
	if _is_paused:
		return

	if _gerigi != null:
		_hover_time += delta
		_gerigi.rotation += delta * 2.2
		_gerigi.position.y = _gerigi_base_y + sin(_hover_time * 2.8) * 6.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_pause_button_pressed()


func _on_home_button_pressed() -> void:
	_is_paused = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main menu.tscn")


func _on_pause_button_pressed() -> void:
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
	panel_sb.shadow_color = Color(0.05, 0.02, 0.14, 0.55)
	panel_sb.shadow_size = 14
	panel_sb.shadow_offset = Vector2(0, 8)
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

	# Bungkus tombol Play tanpa kedut-kedut saat diam, dengan bayangan timbul saat hover
	var slot := CenterContainer.new()
	slot.custom_minimum_size = Vector2(88, 84)
	vbox.add_child(slot)

	_pause_play_wrap = Control.new()
	_pause_play_wrap.custom_minimum_size = Vector2(78, 74)
	slot.add_child(_pause_play_wrap)

	var shadow_icon := TextureRect.new()
	shadow_icon.texture = _play_texture
	shadow_icon.position = Vector2(3, 6)
	shadow_icon.size = Vector2(78, 74)
	shadow_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shadow_icon.modulate = Color(0.06, 0.02, 0.16, 0.0)
	shadow_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_play_wrap.add_child(shadow_icon)

	var play_icon := TextureRect.new()
	play_icon.texture = _play_texture
	play_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	play_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	play_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_play_wrap.add_child(play_icon)

	# Tombol Play di kotak Game Dijeda diam di tempat (tidak bergerak/geser/kedut-kedut)
	var resume_overlay_btn := Button.new()
	resume_overlay_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	resume_overlay_btn.flat = true
	resume_overlay_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resume_overlay_btn.pressed.connect(_on_pause_button_pressed)
	_pause_play_wrap.add_child(resume_overlay_btn)

	resume_overlay_btn.mouse_entered.connect(func() -> void:
		shadow_icon.modulate.a = 0.45
		play_icon.modulate = Color(1.08, 1.08, 1.08, 1.0)
	)
	resume_overlay_btn.mouse_exited.connect(func() -> void:
		shadow_icon.modulate.a = 0.0
		play_icon.modulate = Color.WHITE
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
