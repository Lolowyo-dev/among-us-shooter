class_name ShopScreen
extends CanvasLayer

signal next_wave_requested

@onready var wave_info_label: Label = %WaveInfoLabel
@onready var enemy_scale_label: Label = %EnemyScaleLabel
@onready var next_wave_button: Button = %NextWaveButton

func _ready() -> void:
	if get_tree().current_scene != self:
		hide()
	next_wave_button.pressed.connect(func() -> void:
		hide()
		next_wave_requested.emit()
	)

func show_shop(completed_wave: int, next_wave: int, next_difficulty: DifficultySettings) -> void:
	wave_info_label.text = "Ukończono Falę %d  |  Następna: Fala %d" % [completed_wave, next_wave]
	if next_difficulty != null:
		enemy_scale_label.text = "Wrogowie (Fala %d): HP ×%.2f | DMG ×%.2f | Szybkość ×%.2f" % [
			next_wave,
			next_difficulty.health_multiplier,
			next_difficulty.damage_multiplier,
			next_difficulty.speed_multiplier
		]
	show()
	next_wave_button.grab_focus()
