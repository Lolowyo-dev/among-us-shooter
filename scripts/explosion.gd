extends Node2D

@export_group("Efekt")
@export_range(0.05, 5.0, 0.05, "suffix:s") var fade_duration: float = 0.4
@export_range(0.0, 5.0, 0.05, "suffix:s") var fade_delay: float = 0.15

@onready var sprite: Sprite2D = $Sprite2D
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer

func _ready() -> void:
	var fade_tween: Tween = null
	if sprite:
		fade_tween = create_tween()
		fade_tween.tween_property(sprite, "modulate:a", 0.0, fade_duration).set_delay(fade_delay)
	
	if audio_player and audio_player.stream != null:
		audio_player.finished.connect(queue_free)
	elif fade_tween != null:
		fade_tween.finished.connect(queue_free)
	else:
		queue_free()
