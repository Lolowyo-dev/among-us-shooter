class_name Enemy
extends Character

@export_group("AI / Patrol")
@export_range(0.0, 1000.0, 10.0, "suffix:px") var max_patrol_distance: float = 100.0

@export_group("AI / Pościg")
@export_range(0.0, 1000.0, 10.0, "suffix:px") var detection_range: float = 220.0
@export_range(0.0, 1500.0, 10.0, "suffix:px") var lose_target_range: float = 280.0
@export_range(0.0, 1000.0, 5.0, "suffix:px/s") var chase_speed: float = 110.0

@export_group("Walka / Kontakt")
@export_range(0, 1000, 1) var contact_damage: int = 20

@export_group("Nagroda")
@export_range(0, 1000, 1) var score_value: int = 1

@export_group("Losowość / Wariancja")
@export_range(0.0, 100.0, 1.0, "suffix:%") var general_variation_percent: float = 0.0
@export_subgroup("Szczegółowe (1 = ogólna, 0 = brak)")
@export_range(-1.0, 100.0, 1.0, "suffix:%") var size_variation_percent: float = -1.0
@export_range(-1.0, 100.0, 1.0, "suffix:%") var speed_variation_percent: float = -1.0
@export_range(-1.0, 100.0, 1.0, "suffix:%") var health_variation_percent: float = -1.0
@export_range(-1.0, 100.0, 1.0, "suffix:%") var patrol_variation_percent: float = -1.0
@export_range(-1.0, 100.0, 1.0, "suffix:%") var detection_variation_percent: float = -1.0
@export_range(-1.0, 100.0, 1.0, "suffix:%") var bullet_damage_variation_percent: float = -1.0
@export_range(-1.0, 100.0, 1.0, "suffix:%") var bullet_speed_variation_percent: float = -1.0

var target: Character = null:
	set(value):
		if target == value:
			return
		if target != null and target.died.is_connected(_on_target_died):
			target.died.disconnect(_on_target_died)
		target = value
		if target != null and not target.is_dead():
			target.died.connect(_on_target_died)

const PATROL_ARRIVAL_RADIUS: float = 8.0
const PATROL_MIN_WAIT: float = 1.5
const PATROL_MAX_WAIT: float = 3.5
const WALL_BLOCK_DOT: float = -0.5
const WALL_AVOID_DURATION: float = 0.45
const WALL_MEMORY_DURATION: float = 1.2
const WALL_SAME_AXIS_DOT: float = 0.2

var is_chasing: bool = false
var patrol_target: Vector2 = Vector2.ZERO
var patrol_timer: Timer

var difficulty: DifficultySettings = null

var has_aim_target: bool = false
var aim_target_position: Vector2 = Vector2.ZERO
var wall_avoid_dir: Vector2 = Vector2.ZERO
var wall_avoid_timer: float = 0.0
var wall_memory_timer: float = 0.0

func _ready() -> void:
	super._ready()
	apply_difficulty()
	apply_random_variations()
	
	patrol_timer = Timer.new()
	patrol_timer.one_shot = true
	patrol_timer.timeout.connect(_pick_new_patrol_target)
	add_child(patrol_timer)
	_pick_new_patrol_target()
	
	shoot_timer.timeout.connect(_on_shoot_timer_timeout)
	shoot_timer.start(shoot_cooldown)

func setup(target_player: Character, diff: DifficultySettings, arena: MapBounds) -> void:
	target = target_player
	map_bounds = arena
	if diff != null and difficulty == null:
		difficulty = diff
		if is_node_ready():
			apply_difficulty()
			shoot_timer.start(shoot_cooldown)
	if is_node_ready():
		_pick_new_patrol_target()

func apply_difficulty() -> void:
	if difficulty == null:
		return
	speed *= difficulty.speed_multiplier
	chase_speed *= difficulty.speed_multiplier
	if health_component != null:
		health_component.set_max_health(maxi(1, roundi(health_component.max_health * difficulty.health_multiplier)))
	if difficulty.fire_rate_multiplier > 0.0:
		shoot_cooldown = maxf(0.1, shoot_cooldown / difficulty.fire_rate_multiplier)
	if projectile_data != null and difficulty.damage_multiplier != 1.0:
		projectile_data = projectile_data.duplicate()
		projectile_data.damage = maxi(1, roundi(projectile_data.damage * difficulty.damage_multiplier))
		if contact_damage > 0:
			contact_damage = maxi(1, roundi(contact_damage * difficulty.damage_multiplier))

func apply_random_variations() -> void:
	# Wielkość (skala):
	scale *= _apply_variation(1.0, _get_variation(size_variation_percent))
	
	# Prędkość poruszania się:
	var speed_pct: float = _get_variation(speed_variation_percent)
	speed = _apply_variation(speed, speed_pct)
	chase_speed = _apply_variation(chase_speed, speed_pct)
	
	# Maksymalne zdrowie i aktualne życie:
	if health_component != null:
		health_component.set_max_health(maxi(1, roundi(_apply_variation(health_component.max_health, _get_variation(health_variation_percent)))))
	
	# Zasięg patrolu i wzroku (z zachowaniem histerezy):
	max_patrol_distance = _apply_variation(max_patrol_distance, _get_variation(patrol_variation_percent))
	var det_pct: float = _get_variation(detection_variation_percent)
	detection_range = _apply_variation(detection_range, det_pct)
	lose_target_range = maxf(detection_range, _apply_variation(lose_target_range, det_pct))
	
	# Statystyki pocisku (obrażenia i prędkość):
	var dmg_pct: float = _get_variation(bullet_damage_variation_percent)
	var b_speed_pct: float = _get_variation(bullet_speed_variation_percent)
	if projectile_data != null and (dmg_pct > 0.0 or b_speed_pct > 0.0):
		# klon aby nie nadpisac innych
		projectile_data = projectile_data.duplicate()
		projectile_data.damage = maxi(1, roundi(_apply_variation(projectile_data.damage, dmg_pct)))
		projectile_data.speed = _apply_variation(projectile_data.speed, b_speed_pct)

func _get_variation(specific_percent: float) -> float:
	return specific_percent if specific_percent >= 0.0 else general_variation_percent

func _apply_variation(base_value: float, percent: float) -> float:
	if percent <= 0.0:
		return base_value
	var ratio: float = percent / 100.0
	return base_value * randf_range(1.0 - ratio, 1.0 + ratio)

func _physics_process(delta: float) -> void:
	if wall_avoid_timer > 0.0:
		wall_avoid_timer = maxf(wall_avoid_timer - delta, 0.0)
	if wall_memory_timer > 0.0:
		wall_memory_timer = maxf(wall_memory_timer - delta, 0.0)
	
	var should_chase: bool = false
	var current_speed: float = speed
	var to_target_dir: Vector2 = Vector2.ZERO
	
	if target != null:
		var to_target: Vector2 = target.global_position - global_position
		var active_range: float = lose_target_range if is_chasing else detection_range
		if to_target.length() <= active_range:
			should_chase = true
			to_target_dir = to_target.normalized()
			direction = wall_avoid_dir if wall_avoid_timer > 0.0 else to_target_dir
			current_speed = chase_speed
	
	if should_chase:
		is_chasing = true
	else:
		if is_chasing:
			is_chasing = false
			wall_avoid_timer = 0.0
			wall_memory_timer = 0.0
			update_patrol_center()
			_pick_new_patrol_target()
		
		var to_patrol: Vector2 = patrol_target - global_position
		if to_patrol.length() <= PATROL_ARRIVAL_RADIUS:
			if max_patrol_distance > 0.0:
				_pick_new_patrol_target()
				to_patrol = patrol_target - global_position
			else:
				current_speed = 0.0
		
		if current_speed > 0.0 and to_patrol != Vector2.ZERO:
			direction = to_patrol.normalized()
	
	velocity = direction * current_speed
	update_animations(velocity)
	move_and_slide()
	clamp_to_map_bounds()
	
	if is_chasing:
		_steer_around_wall(to_target_dir)
	elif get_slide_collision_count() > 0:
		_pick_new_patrol_target()

func _steer_around_wall(desired_dir: Vector2) -> void:
	if desired_dir == Vector2.ZERO:
		return
	
	for i: int in range(get_slide_collision_count()):
		var collision: KinematicCollision2D = get_slide_collision(i)
		if not (collision.get_collider() is TileMapLayer):
			continue
		
		var normal: Vector2 = collision.get_normal()
		if direction.dot(normal) >= WALL_BLOCK_DOT:
			continue
		
		var tangent: Vector2 = Vector2(-normal.y, normal.x)
		var keep_previous_side: bool = (
			wall_memory_timer > 0.0
			and absf(tangent.dot(wall_avoid_dir)) > WALL_SAME_AXIS_DOT
		)
		if keep_previous_side:
			if tangent.dot(wall_avoid_dir) < 0.0:
				tangent = -tangent
		elif desired_dir.dot(tangent) < 0.0:
			tangent = -tangent
		
		wall_avoid_dir = tangent
		wall_avoid_timer = WALL_AVOID_DURATION
		wall_memory_timer = WALL_MEMORY_DURATION
		direction = tangent
		return

func _pick_new_patrol_target() -> void:
	if max_patrol_distance <= 0.0:
		patrol_target = start_position
		return
	var angle: float = randf_range(0.0, TAU)
	var dist: float = randf_range(max_patrol_distance * 0.25, max_patrol_distance)
	var candidate: Vector2 = start_position + Vector2.from_angle(angle) * dist
	if map_bounds != null:
		candidate = map_bounds.clamp_position(candidate, get_sprite_radius())
	patrol_target = candidate
	if patrol_timer != null:
		patrol_timer.start(randf_range(PATROL_MIN_WAIT, PATROL_MAX_WAIT))

func update_patrol_center() -> void:
	if map_bounds != null and map_bounds.has_area():
		start_position = map_bounds.clamp_position(global_position, get_sprite_radius())
	else:
		start_position = global_position

func get_bullet_direction() -> Vector2:
	if has_aim_target and fire_point != null:
		var to_target: Vector2 = aim_target_position - fire_point.global_position
		if to_target != Vector2.ZERO and to_target.dot(look_direction) > 0.0:
			return to_target.normalized()
	return super.get_bullet_direction()

func _on_target_died() -> void:
	target = null
	if is_chasing:
		is_chasing = false
		update_patrol_center()
		_pick_new_patrol_target()

func _on_shoot_timer_timeout() -> void:
	if is_chasing and target != null:
		has_aim_target = true
		aim_target_position = target.global_position
		var shoot_dir: Vector2 = (aim_target_position - global_position).normalized()
		shoot(shoot_dir)
	else:
		has_aim_target = false
		shoot(direction)
