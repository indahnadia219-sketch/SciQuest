extends Sprite2D

@export_file("*.tscn") var back_scene_path: String = "res://scenes/main menu.tscn"


func _ready() -> void:
	var back_sprite := get_node_or_null("Back") as Sprite2D
	var back_btn := get_node_or_null("Back/BackButton") as Button
	if back_sprite != null and back_btn != null:
		ButtonFX.attach_sprite_button(back_sprite, back_btn)

	var panah_sprite := get_node_or_null("Panah") as Sprite2D
	var panah_btn := get_node_or_null("Panah/PanahButton") as Button
	if panah_sprite != null and panah_btn != null:
		ButtonFX.attach_sprite_button(panah_sprite, panah_btn)


func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file(back_scene_path)


func _on_panah_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/panduan 2.tscn")
