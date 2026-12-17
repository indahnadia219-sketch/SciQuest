extends Node2D

## Pengendali scene Skor Akhir:
## - Bintang 3 (TabelSkor): Kuis benar DAN dapat point gear
## - Bintang 2 (TabelSkor2): Hanya kuis benar ATAU hanya dapat point gear
## - Bintang 0 / Gagal (TabelSkor3): Tidak mendapatkan keduanya

const LEVEL_SCENES := {
	1: "res://scenes/level1.tscn",
	2: "res://scenes/level_2.tscn",
	3: "res://scenes/level_3.tscn",
}

@onready var _tabel_3: Sprite2D = $TabelSkor
@onready var _tabel_2: Sprite2D = $TabelSkor2
@onready var _tabel_0: Sprite2D = $TabelSkor3
@onready var _retry_btn: Button = $ButtonBar/RetryBtn
@onready var _next_btn: Button = $ButtonBar/NextBtn
@onready var _menu_btn: Button = $ButtonBar/MenuBtn


func _ready() -> void:
	var stars := GameProgress.last_stars
	var quiz_ok := GameProgress.last_quiz_correct
	var gear_ok := GameProgress.last_got_gear
	var lvl := GameProgress.last_level

	_tabel_3.visible = (stars == 3)
	_tabel_2.visible = (stars == 2)
	_tabel_0.visible = (stars == 0)

	var active_table: Sprite2D = _tabel_3 if stars == 3 else (_tabel_2 if stars == 2 else _tabel_0)
	_apply_stat_overlay(active_table, stars == 3, quiz_ok, gear_ok)

	# Animasi pop masuk tabel skor
	var target_scale := active_table.scale
	active_table.scale = target_scale * 0.85
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(active_table, "scale", target_scale, 0.28)

	_style_action_button(_retry_btn, Color(0.55, 0.24, 0.80), Color(0.68, 0.34, 0.92))
	_style_action_button(_next_btn, Color(0.22, 0.68, 0.42), Color(0.28, 0.80, 0.50))
	_style_action_button(_menu_btn, Color(0.38, 0.40, 0.72), Color(0.50, 0.52, 0.86))

	_retry_btn.pressed.connect(_on_retry_pressed)
	_next_btn.pressed.connect(_on_next_pressed)
	_menu_btn.pressed.connect(_on_menu_pressed)

	# Tombol Lanjut Level hanya tampil jika lulus (> 0 bintang) dan belum level terakhir
	_next_btn.visible = (stars > 0 and lvl < 3)


func _apply_stat_overlay(table: Sprite2D, is_atlas_table: bool, quiz_ok: bool, gear_ok: bool) -> void:
	var quiz_val := "1 / 1" if quiz_ok else "0 / 1"
	var gear_val := "1 / 1" if gear_ok else "0 / 1"
	var y_row1 := 77.0 if is_atlas_table else 55.0
	var y_row2 := 167.0 if is_atlas_table else 145.0

	_make_row_patch(table, Rect2(-216.0, y_row1, 488.0, 48.0), "KUIS BENAR: %s" % quiz_val)
	_make_row_patch(table, Rect2(-236.0, y_row2, 508.0, 48.0), "RODA GERIGI: %s" % gear_val)


func _make_row_patch(parent_sprite: Sprite2D, rect: Rect2, label_text: String) -> void:
	var patch := Panel.new()
	patch.position = rect.position
	patch.size = rect.size
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.875, 0.890, 0.980, 1.0)
	sb.set_corner_radius_all(6)
	patch.add_theme_stylebox_override("panel", sb)
	parent_sprite.add_child(patch)

	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.text = label_text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", Color(0.19, 0.14, 0.38))
	patch.add_child(lbl)


func _style_action_button(btn: Button, bg_col: Color, hover_col: Color) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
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


func _on_retry_pressed() -> void:
	var scene_path: String = LEVEL_SCENES.get(GameProgress.last_level, "res://scenes/level1.tscn")
	get_tree().change_scene_to_file(scene_path)


func _on_next_pressed() -> void:
	var next_lvl := mini(GameProgress.last_level + 1, 3)
	var scene_path: String = LEVEL_SCENES.get(next_lvl, "res://scenes/menu level.tscn")
	get_tree().change_scene_to_file(scene_path)


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menu level.tscn")
