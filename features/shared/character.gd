class_name Character
extends CharacterBody2D

signal died()

@export_group("Ruch i Animacja")
@export_range(0.0, 1000.0, 5.0, "suffix:px/s") var speed: float = 175.0
@export_range(0.05, 2.0, 0.05, "suffix:s") var walk_cycle_time: float = 0.3

@export_group("Efekty i Nietykalność")
@export var explosion_scene: PackedScene
@export_range(0.02, 0.5, 0.02, "suffix:s") var blink_interval: float = 0.1

@export_group("Walka / Pocisk")
@export_range(0.05, 5.0, 0.05, "suffix:s") var shoot_cooldown: float = 0.35
@export var projectile_data: ProjectileData
@export var fire_point_up_offset: Vector2 = Vector2(0.0, -14.0)
@export var fire_point_down_offset: Vector2 = Vector2(0.0, -4.0)

@onready var health_component: HealthComponent = $HealthComponent
@onready var sprite_upper: AnimatedSprite2D = $SpriteUpper
@onready var sprite_bottom: AnimatedSprite2D = $SpriteBottom
@onready var fire_point: Marker2D = $SpriteUpper/FirePoint

@onready var shoot_sound: AudioStreamPlayer2D = get_node_or_null("ShootSound")
@onready var hit_sound: AudioStreamPlayer2D = get_node_or_null("HitSound")
@onready var glow: Sprite2D = get_node_or_null("Glow")
var glow_tween: Tween
var blink_tween: Tween
var shoot_timer: Timer
enum ShootPhase { IDLE, CLOSING_EYE, OPENING_EYE }

const SHOOT_ANIM_HALF_RATIO: float = 0.45
const SHOOT_ANIM_MAX_HALF_TIME: float = 0.25
const GLOW_INITIAL_ALPHA: float = 0.75
const GLOW_FADE_DURATION: float = 0.4
var shoot_phase: ShootPhase = ShootPhase.IDLE
var current_shoot_anim: String = ""

var direction: Vector2 = Vector2.RIGHT
var look_direction: Vector2 = Vector2.RIGHT
var current_dir_name: String = "side"
var is_shooting: bool = false
var start_position: Vector2

var base_fire_point: Vector2 = Vector2.ZERO

var map_bounds: MapBounds = null
var projectiles_container: Node = null
var effects_container: Node = null

func set_spawn_containers(projectiles: Node, effects: Node) -> void:
	projectiles_container = projectiles
	effects_container = effects

func _ready() -> void:
	start_position = global_position
	if fire_point:
		base_fire_point = fire_point.position
	
	shoot_timer = Timer.new()
	shoot_timer.one_shot = true
	add_child(shoot_timer)
	
	if sprite_upper:
		sprite_upper.animation_finished.connect(_on_sprite_upper_animation_finished)
	if health_component:
		health_component.damaged.connect(_on_health_damaged)
		health_component.healed.connect(_on_health_healed)
		health_component.invulnerability_started.connect(_start_invulnerability_blink)
		health_component.invulnerability_ended.connect(_stop_invulnerability_visuals)
		health_component.died.connect(_on_health_died)

func update_animations(move_dir: Vector2, aiming_dir: Vector2 = Vector2.ZERO) -> void:
	var is_aiming: bool = (aiming_dir != Vector2.ZERO)
	var active_dir: Vector2 = aiming_dir if is_aiming else move_dir
	
	# Ustalenie strony gdy nie strzela
	if active_dir != Vector2.ZERO and not is_shooting:
		if abs(active_dir.y) > abs(active_dir.x):
			current_dir_name = "up" if active_dir.y < 0 else "down"
			sprite_bottom.flip_h = false
			sprite_upper.flip_h = false
		else:
			current_dir_name = "side"
			var is_left: bool = active_dir.x < 0
			sprite_bottom.flip_h = is_left
			sprite_upper.flip_h = is_left
	
	# Animacja ruchu
	if move_dir != Vector2.ZERO:
		var anim_name: String = "walking_" + current_dir_name
		var frames: int = sprite_bottom.sprite_frames.get_frame_count(anim_name)
		var fps: float = sprite_bottom.sprite_frames.get_animation_speed(anim_name)
		if fps > 0.0 and walk_cycle_time > 0.0 and speed > 0.0:
			var default_duration: float = frames / fps
			var speed_ratio: float = velocity.length() / speed
			sprite_bottom.speed_scale = (default_duration / walk_cycle_time) * speed_ratio
		else:
			sprite_bottom.speed_scale = 1.0
		sprite_bottom.play(anim_name)
	else:
		sprite_bottom.speed_scale = 1.0
		sprite_bottom.play("idle_" + current_dir_name)
	
	if shoot_phase == ShootPhase.IDLE:
		sprite_upper.play("idle_" + current_dir_name)

func is_dead() -> bool:
	return health_component != null and health_component.is_dead

func can_shoot() -> bool:
	return not is_dead() and projectile_data != null and projectile_data.scene != null and shoot_timer.is_stopped()

func shoot(shoot_dir: Vector2) -> void:
	if not can_shoot():
		return
	
	shoot_timer.start(shoot_cooldown)
	is_shooting = true
	
	# kierunek strzalu
	current_shoot_anim = "shoot_side"
	if shoot_dir != Vector2.ZERO:
		look_direction = shoot_dir
		if abs(shoot_dir.y) > abs(shoot_dir.x):
			current_shoot_anim = "shoot_up" if shoot_dir.y < 0 else "shoot_down"
			current_dir_name = "up" if shoot_dir.y < 0 else "down"
			sprite_upper.flip_h = false
			sprite_bottom.flip_h = false
			fire_point.position = fire_point_up_offset if shoot_dir.y < 0 else fire_point_down_offset
		else:
			current_shoot_anim = "shoot_side"
			current_dir_name = "side"
			var is_left: bool = shoot_dir.x < 0
			sprite_upper.flip_h = is_left
			sprite_bottom.flip_h = is_left
			fire_point.position = Vector2(absf(base_fire_point.x) * sign(shoot_dir.x), base_fire_point.y)
	
	var frames: int = sprite_upper.sprite_frames.get_frame_count(current_shoot_anim)
	
	var half_time: float = minf(shoot_cooldown * SHOOT_ANIM_HALF_RATIO, SHOOT_ANIM_MAX_HALF_TIME)
	var fps: float = sprite_upper.sprite_frames.get_animation_speed(current_shoot_anim)
	if fps > 0.0 and half_time > 0.0:
		sprite_upper.speed_scale = (frames / fps) / half_time
	else:
		sprite_upper.speed_scale = 1.0
	
	shoot_phase = ShootPhase.CLOSING_EYE
	sprite_upper.play(current_shoot_anim)

func get_bullet_direction() -> Vector2:
	return look_direction

func spawn_bullet() -> void:
	if projectile_data == null or projectile_data.scene == null:
		return
	
	var bullet := projectile_data.scene.instantiate() as Bullet
	if bullet == null:
		push_error("Błąd: Scena w ProjectileData musi dziedziczyć po Bullet!")
		return
	
	bullet.global_position = fire_point.global_position
	bullet.setup(projectile_data, get_bullet_direction())
	var parent: Node = projectiles_container if is_instance_valid(projectiles_container) else get_tree().current_scene
	if parent != null:
		parent.add_child(bullet)
	
	if shoot_sound:
		shoot_sound.play()

func _on_sprite_upper_animation_finished() -> void:
	match shoot_phase:
		ShootPhase.CLOSING_EYE:
			spawn_bullet()
			shoot_phase = ShootPhase.OPENING_EYE
			sprite_upper.play_backwards(current_shoot_anim)
		
		ShootPhase.OPENING_EYE:
			shoot_phase = ShootPhase.IDLE
			is_shooting = false
			sprite_upper.speed_scale = 1.0
			sprite_upper.play("idle_" + current_dir_name)

func show_glow(color: Color) -> void:
	if glow == null:
		return
	if glow_tween and glow_tween.is_valid():
		glow_tween.kill()
	
	glow.modulate = Color(color.r, color.g, color.b, GLOW_INITIAL_ALPHA)
	glow_tween = create_tween()
	glow_tween.tween_property(glow, "modulate:a", 0.0, GLOW_FADE_DURATION)

func take_damage(amount: int) -> void:
	if health_component:
		health_component.take_damage(amount)

func _on_health_damaged(_amount: int) -> void:
	show_glow(Color.RED)
	if hit_sound:
		hit_sound.play()

func _on_health_healed(_amount: int) -> void:
	show_glow(Color.GREEN)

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

func get_sprite_radius() -> float:
	return Constants.BASE_SPRITE_RADIUS * scale.x

func clamp_to_map_bounds() -> void:
	if map_bounds != null:
		global_position = map_bounds.clamp_position(global_position, get_sprite_radius())

func _on_health_died() -> void:
	shoot_phase = ShootPhase.IDLE
	is_shooting = false
	_stop_invulnerability_visuals()
	
	if glow_tween and glow_tween.is_valid():
		glow_tween.kill()
	
	# Wyłączenie fizyki i kolizji
	set_physics_process(false)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	
	sprite_upper.stop()
	sprite_bottom.stop()
	shoot_timer.stop()
	sprite_upper.hide()
	sprite_bottom.hide()
	
	if explosion_scene != null:
		var radius: float = get_sprite_radius()
		var effect := explosion_scene.instantiate()
		effect.global_position = global_position
		if radius > 0.0:
			effect.scale = Vector2(1, 1) * (radius / Constants.BASE_EXPLOSION_RADIUS)
		var parent: Node = effects_container if is_instance_valid(effects_container) else get_tree().current_scene
		if parent != null:
			parent.add_child(effect)
	
	died.emit()
	
	if not is_in_group(Constants.GROUP_PLAYER):
		queue_free()
