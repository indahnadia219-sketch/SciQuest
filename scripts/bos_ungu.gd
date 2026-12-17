extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play("idle")

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("serang") and sprite.animation != "serang":
		sprite.play("serang")

func _on_animation_finished() -> void:
	if sprite.animation == "serang":
		sprite.play("idle")
