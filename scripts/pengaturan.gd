extends Node2D

## Pengendali popup Pengaturan Suara (swap antara aset suara.png dan suara 2.png).

signal closed

@onready var _suara_hidup: Sprite2D = $Suara
@onready var _suara_mati: Sprite2D = $Suara2

@onready var _hidup_buttons: Array[Button] = [$Suara/HidupButton, $Suara2/HidupButton]
@onready var _mati_buttons: Array[Button] = [$Suara/MatiButton, $Suara2/MatiButton]
@onready var _close_buttons: Array[Button] = [$Suara/CloseButton, $Suara2/CloseButton]


func _ready() -> void:
	for btn in _hidup_buttons:
		btn.pressed.connect(_on_hidup_pressed)
		_attach_hover_box(btn)
	for btn in _mati_buttons:
		btn.pressed.connect(_on_mati_pressed)
		_attach_hover_box(btn)
	for btn in _close_buttons:
		btn.pressed.connect(_on_close_pressed)
		_attach_hover_box(btn)
	_refresh_visuals()


func _attach_hover_box(btn: Button) -> void:
	var normal_sb := StyleBoxEmpty.new()
	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(1, 1, 1, 0.14)
	hover_sb.border_color = Color(1, 1, 1, 0.55)
	hover_sb.set_border_width_all(2)
	hover_sb.set_corner_radius_all(8)
	hover_sb.shadow_color = Color(0.08, 0.03, 0.20, 0.45)
	hover_sb.shadow_size = 5
	hover_sb.shadow_offset = Vector2(0, 3)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)
	btn.add_theme_stylebox_override("focus", normal_sb)


func _on_hidup_pressed() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, false)
	_refresh_visuals()


func _on_mati_pressed() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, true)
	_refresh_visuals()


func _on_close_pressed() -> void:
	closed.emit()


func _refresh_visuals() -> void:
	var bus := AudioServer.get_bus_index("Master")
	var is_muted := AudioServer.is_bus_mute(bus) if bus >= 0 else false
	_suara_hidup.visible = not is_muted
	_suara_mati.visible = is_muted
