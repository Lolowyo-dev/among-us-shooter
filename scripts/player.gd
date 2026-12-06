class_name Player
extends Character

signal health_changed(current_hp: int, max_hp: int)
signal ammo_changed(current_ammo: int, max_ammo: int)
signal ammo_empty()

@export_group("Amunicja")
@export_range(1, 999, 1) var max_ammo: int = 20
var ammo: int = max_ammo

@export_group("Obrona / i-frames")
@export_range(0.0, 5.0, 0.1, "suffix:s") var invulnerability_duration: float = 1.0
@export_range(0.02, 0.5, 0.02, "suffix:s") var blink_interval: float = 0.1

@onready var camera_2d: Camera2D = $Camera2D
@onready var hurt_box: Area2D = $HurtBox

var invulnerability_timer: Timer
var blink_tween: Tween

func _ready() -> void:
	super._ready()
	ammo = max_ammo
	invulnerability_timer = Timer.new()
	invulnerability_timer.one_shot = true
	invulnerability_timer.timeout.connect(_stop_invulnerability_visuals)
	add_child(invulnerability_timer)
	died.connect(_on_player_died)
	health_changed.emit(health, max_health)
	ammo_changed.emit(ammo, max_ammo)

func set_camera_limits() -> void:
	if camera_2d != null and GameState.map_bounds.has_area():
		camera_2d.limit_top = int(GameState.map_bounds.position.y)
		camera_2d.limit_left = int(GameState.map_bounds.position.x)
		camera_2d.limit_right = int(GameState.map_bounds.end.x)
		camera_2d.limit_bottom = int(GameState.map_bounds.end.y)

func _physics_process(_delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var shoot_dir := Input.get_vector("shoot_left", "shoot_right", "shoot_up", "shoot_down")
	velocity = input_dir * speed
	
	update_animations(input_dir, shoot_dir)
	move_and_slide()
	
	for body in hurt_box.get_overlapping_bodies():
		if body is Enemy:
			take_damage(body.contact_damage)
			break
	
	clamp_to_map_bounds()

	if shoot_dir != Vector2.ZERO:
		shoot(shoot_dir)

func shoot(shoot_dir: Vector2) -> void:
	if ammo <= 0:
		if not is_dying and shoot_timer.is_stopped():
			shoot_timer.start(shoot_cooldown)
			show_glow(Color.ORANGE)
			ammo_empty.emit()
		return
	if not can_shoot():
		return
	ammo -= 1
	ammo_changed.emit(ammo, max_ammo)
	super.shoot(shoot_dir)

func take_damage(amount: int) -> void:
	if is_dying or not invulnerability_timer.is_stopped():
		return
	var prev_health: int = health
	super.take_damage(amount)
	if health != prev_health:
		health_changed.emit(health, max_health)
		if not is_dying and invulnerability_duration > 0.0:
			invulnerability_timer.start(invulnerability_duration)
			_start_invulnerability_blink()

func _start_invulnerability_blink() -> void:
	if blink_tween and blink_tween.is_valid():
		blink_tween.kill()
	blink_tween = create_tween().set_loops()
	blink_tween.tween_property(self, "modulate:a", 0.3, blink_interval)
	blink_tween.tween_property(self, "modulate:a", 1.0, blink_interval)

func _stop_invulnerability_visuals() -> void:
	if blink_tween and blink_tween.is_valid():
		blink_tween.kill()
	modulate.a = 1.0

func _on_player_died() -> void:
	invulnerability_timer.stop()
	_stop_invulnerability_visuals()

func heal(amount: int) -> bool:
	if health >= max_health:
		return false
	health = min(max_health, health + amount)
	show_glow(Color.GREEN)
	health_changed.emit(health, max_health)
	return true

func add_ammo(amount: int) -> bool:
	if ammo >= max_ammo:
		return false
	ammo = min(max_ammo, ammo + amount)
	ammo_changed.emit(ammo, max_ammo)
	return true
