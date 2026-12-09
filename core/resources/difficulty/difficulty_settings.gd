class_name DifficultySettings
extends Resource

@export_group("Ogólne")
@export var display_name: String = "Normalny"
@export_range(10.0, 600.0, 5.0, "suffix:s") var round_duration: float = 60.0

@export_group("Spawning Wrogów")
@export var enemy_scene: PackedScene
@export_range(1, 50, 1) var max_enemies: int = 6
@export_range(0.5, 30.0, 0.5, "suffix:s") var spawn_interval: float = 3.0

@export_group("Mnożniki Statystyk Wroga")
@export_range(0.2, 5.0, 0.1, "suffix:×") var health_multiplier: float = 1.0
@export_range(0.2, 5.0, 0.1, "suffix:×") var speed_multiplier: float = 1.0
@export_range(0.2, 5.0, 0.1, "suffix:×") var damage_multiplier: float = 1.0
@export_range(0.2, 5.0, 0.1, "suffix:×") var fire_rate_multiplier: float = 1.0

@export_group("Skalowanie Fal")
@export_range(10.0, 600.0, 5.0, "suffix:s") var wave_duration: float = 30.0
@export_range(0.0, 1.0, 0.05) var wave_health_growth: float = 0.15
@export_range(0.0, 1.0, 0.05) var wave_damage_growth: float = 0.10
@export_range(0.0, 0.5, 0.01) var wave_speed_growth: float = 0.05
@export_range(0.0, 0.5, 0.01) var wave_fire_rate_growth: float = 0.05
@export_range(1.0, 5.0, 0.1, "suffix:×") var max_speed_wave_scale: float = 1.8
@export_range(1.0, 5.0, 0.1, "suffix:×") var max_fire_rate_wave_scale: float = 2.0

func create_wave_copy(wave_number: int) -> DifficultySettings:
	var copy := duplicate() as DifficultySettings
	var steps: int = maxi(0, wave_number - 1)
	if steps == 0:
		return copy
	
	var speed_scale: float = minf(max_speed_wave_scale, 1.0 + steps * wave_speed_growth)
	var fire_rate_scale: float = minf(max_fire_rate_wave_scale, 1.0 + steps * wave_fire_rate_growth)

	copy.health_multiplier *= 1.0 + steps * wave_health_growth
	copy.damage_multiplier *= 1.0 + steps * wave_damage_growth
	copy.speed_multiplier *= speed_scale
	copy.fire_rate_multiplier *= fire_rate_scale
	return copy
