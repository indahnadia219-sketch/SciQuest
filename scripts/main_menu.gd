extends Node2D

@onready var _blur_overlay: ColorRect = $BlurOverlay
@onready var _pengaturan_popup: Node2D = $Node2D


func _ready() -> void:
	_blur_overlay.visible = false
	_pengaturan_popup.visible = false
	if _pengaturan_popup.has_signal("closed"):
		_pengaturan_popup.closed.connect(_close_pengaturan)

	# Pastikan animasi idle Mulai berhenti agar semua tombol diam awalnya
	var anim := $Mulai/AnimationPlayer as AnimationPlayer
	if anim != null:
		anim.stop()
	$Mulai.scale = Vector2(0.3325302, 0.3325302)

	# Efek timbul + bayangan saat diarahkan/diklik pada semua tombol Main Menu
	ButtonFX.attach_sprite_button($Mulai, $Mulai/MulaiButton)
	ButtonFX.attach_sprite_button($Pengaturan, $Pengaturan/PengaturanButton)
	ButtonFX.attach_sprite_button($Keluar, $Keluar/KeluarButton)
	ButtonFX.attach_sprite_button($Petunjuk, $Petunjuk/PetunjukButton)


func _unhandled_input(event: InputEvent) -> void:
	if _pengaturan_popup.visible and event.is_action_pressed("ui_cancel"):
		_close_pengaturan()


func _on_mulai_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menu level.tscn")


func _on_petunjuk_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menu panduan.tscn")


func _on_pengaturan_button_pressed() -> void:
	_blur_overlay.visible = true
	_pengaturan_popup.visible = true
	var suara := _pengaturan_popup.get_node_or_null("Suara") as Sprite2D
	var suara2 := _pengaturan_popup.get_node_or_null("Suara2") as Sprite2D
	var active_sprite: Sprite2D = suara if (suara != null and suara.visible) else suara2
	if active_sprite != null:
		var target_scale := active_sprite.scale
		active_sprite.scale = target_scale * 0.90
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(active_sprite, "scale", target_scale, 0.22)


func _close_pengaturan() -> void:
	_pengaturan_popup.visible = false
	_blur_overlay.visible = false


func _on_keluar_button_pressed() -> void:
	get_tree().quit()
