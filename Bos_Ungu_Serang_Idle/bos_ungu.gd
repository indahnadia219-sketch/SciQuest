extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready():
	sprite.animation_finished.connect(_on_animasi_selesai)
	sprite.play("idle")

func _process(_delta):
	if Input.is_action_just_pressed("serang") and sprite.animation != "serang":
		sprite.play("serang")

func _on_animasi_selesai():
	if sprite.animation == "serang":
		sprite.play("idle")
