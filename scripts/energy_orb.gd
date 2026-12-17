extends Area2D

@export var speed: float = 520.0
@export var lifetime: float = 1.6

var direction: float = 1.0
var _age: float = 0.0

@onready var orb_sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	if orb_sprite != null:
		orb_sprite.texture = _create_orb_texture()
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	_age += delta
	if orb_sprite != null:
		orb_sprite.rotation += delta * 12.0 * direction
	if _age >= lifetime:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		return
	if body.has_method("on_hit_by_energy"):
		body.call("on_hit_by_energy")
	queue_free()


func _create_orb_texture() -> ImageTexture:
	var size := 28
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	var max_r := size * 0.48
	for y in range(size):
		for x in range(size):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(center) / max_r
			if d <= 1.0:
				var core := clampf(1.0 - d * 1.3, 0.0, 1.0)
				var glow := pow(1.0 - d, 1.6)
				var col := Color(
					lerpf(0.05, 0.85, core),
					lerpf(0.68, 1.0, core),
					1.0,
					clampf(glow * 1.25, 0.0, 1.0)
				)
				img.set_pixel(x, y, col)
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(img)
