class_name HUD
extends CanvasLayer

@onready var score_label: Label = %ScoreLabel
@onready var health_label: Label = %HealthLabel
@onready var health_bar: ProgressBar = %HealthBar
@onready var ammo_label: Label = %AmmoLabel
@onready var ammo_bar: ProgressBar = %AmmoBar
@onready var timer_label: Label = %TimerLabel
@onready var wave_label: Label = %WaveLabel

var ammo_flash_tween: Tween

func setup(player: Player) -> void:
	if player == null:
		return
	if player.health_component != null:
		player.health_component.health_changed.connect(update_health)
		update_health(player.health_component.health, player.health_component.max_health)
	player.ammo_changed.connect(update_ammo)
	player.ammo_empty.connect(_on_ammo_empty)
	update_ammo(player.ammo, player.max_ammo)

func update_score(val: int) -> void:
	score_label.text = "Wynik: %d" % val

func update_health(current: int, max_hp: int) -> void:
	health_label.text = "%d / %d" % [current, max_hp]
	health_bar.max_value = max_hp
	health_bar.value = current

func update_ammo(current: int, max_ammo: int) -> void:
	ammo_label.text = "%d / %d" % [current, max_ammo]
	ammo_bar.max_value = max_ammo
	ammo_bar.value = current

func _on_ammo_empty() -> void:
	if ammo_flash_tween and ammo_flash_tween.is_valid():
		ammo_flash_tween.kill()
	ammo_bar.modulate = Color.ORANGE_RED
	ammo_flash_tween = create_tween()
	ammo_flash_tween.tween_property(ammo_bar, "modulate", Color.WHITE, 0.25)

func update_timer(seconds_left: float) -> void:
	var total_seconds: int = ceili(maxf(0.0, seconds_left))
	var minutes: int = floori(total_seconds / 60.0)
	var seconds: int = total_seconds % 60
	timer_label.text = "%d:%02d" % [minutes, seconds]

func update_wave(wave_number: int) -> void:
	wave_label.text = "Fala %d" % wave_number
