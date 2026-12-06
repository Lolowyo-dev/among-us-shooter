class_name Player
extends Character

signal ammo_changed(current_ammo: int, max_ammo: int)
signal ammo_empty()

@export_group("Amunicja")
@export_range(1, 999, 1) var max_ammo: int = 20
var ammo: int = max_ammo

@onready var camera_2d: Camera2D = $Camera2D
@onready var hurt_box: Area2D = $HurtBox

func _ready() -> void:
	super._ready()
	ammo = max_ammo
	ammo_changed.emit(ammo, max_ammo)

func set_camera_limits() -> void:
	if camera_2d != null and map_bounds != null and map_bounds.has_area():
		camera_2d.limit_top = int(map_bounds.rect.position.y)
		camera_2d.limit_left = int(map_bounds.rect.position.x)
		camera_2d.limit_right = int(map_bounds.rect.end.x)
		camera_2d.limit_bottom = int(map_bounds.rect.end.y)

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
		if not is_dead() and shoot_timer.is_stopped():
			shoot_timer.start(shoot_cooldown)
			show_glow(Color.ORANGE)
			ammo_empty.emit()
		return
	if not can_shoot():
		return
	ammo -= 1
	ammo_changed.emit(ammo, max_ammo)
	super.shoot(shoot_dir)

func heal(amount: int) -> bool:
	return health_component != null and health_component.heal(amount)

func add_ammo(amount: int) -> bool:
	if ammo >= max_ammo:
		return false
	ammo = min(max_ammo, ammo + amount)
	ammo_changed.emit(ammo, max_ammo)
	return true
