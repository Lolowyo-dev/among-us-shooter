class_name HealthComponent
extends Node

signal health_changed(current_hp: int, max_hp: int)
signal damaged(amount: int)
signal healed(amount: int)
signal invulnerability_started()
signal invulnerability_ended()
signal died()

@export_group("Zdrowie")
@export_range(1, 10000, 1) var max_health: int = 100

@export_group("Nietykalność (i-frames)")
@export_range(0.0, 5.0, 0.1, "suffix:s") var invulnerability_duration: float = 0.0

var health: int = 100
var is_dead: bool = false
var _invulnerability_timer: Timer

func _ready() -> void:
	health = max_health
	_invulnerability_timer = Timer.new()
	_invulnerability_timer.one_shot = true
	_invulnerability_timer.timeout.connect(_on_invulnerability_timeout)
	add_child(_invulnerability_timer)
	health_changed.emit(health, max_health)

func set_max_health(new_max: int, refill: bool = true) -> void:
	max_health = maxi(1, new_max)
	health = max_health if refill else mini(health, max_health)
	health_changed.emit(health, max_health)

func is_invulnerable() -> bool:
	return _invulnerability_timer != null and not _invulnerability_timer.is_stopped()

func take_damage(amount: int) -> bool:
	if is_dead or amount <= 0 or is_invulnerable():
		return false
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0:
		is_dead = true
		if _invulnerability_timer != null:
			_invulnerability_timer.stop()
		died.emit()
		return true
	damaged.emit(amount)
	if invulnerability_duration > 0.0 and _invulnerability_timer != null:
		_invulnerability_timer.start(invulnerability_duration)
		invulnerability_started.emit()
	return true

func heal(amount: int) -> bool:
	if is_dead or amount <= 0 or health >= max_health:
		return false
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health)
	healed.emit(amount)
	return true

func _on_invulnerability_timeout() -> void:
	if not is_dead:
		invulnerability_ended.emit()
