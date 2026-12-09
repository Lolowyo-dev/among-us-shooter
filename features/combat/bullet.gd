class_name Bullet
extends Area2D

@export_group("Wartości Bazowe")
@export_range(10.0, 2000.0, 10.0, "suffix:px/s") var BASE_SPEED: float = 150.0
@export_range(50.0, 5000.0, 25.0, "suffix:px") var BASE_DISTANCE: float = 500.0
@export_range(1.0, 1000.0, 1.0) var BASE_DAMAGE: float = 20.0
@export_range(0.5, 30.0, 0.5, "suffix:s") var BASE_LIFETIME: float = 3.0

enum TargetFaction { ENEMIES, PLAYER }

@export_group("Kolizje")
@export var target_faction: TargetFaction = TargetFaction.ENEMIES

var speed: float = BASE_SPEED
var max_distance: float = BASE_DISTANCE
var damage: int = int(BASE_DAMAGE)
var lifetime: float = BASE_LIFETIME

var direction: Vector2 = Vector2.RIGHT
var traveled_distance: float = 0.0

func _ready() -> void:
	rotation = direction.angle()
	
	var bullet_group: StringName = Constants.GROUP_ENEMY_BULLETS if target_faction == TargetFaction.PLAYER else Constants.GROUP_PLAYER_BULLETS
	add_to_group(bullet_group)
	
	var lifetime_timer := Timer.new()
	lifetime_timer.one_shot = true
	lifetime_timer.wait_time = lifetime
	lifetime_timer.timeout.connect(queue_free)
	add_child(lifetime_timer)
	lifetime_timer.start()

func _physics_process(delta: float) -> void:
	var move_step: float = speed * delta
	global_position += direction * move_step
	
	traveled_distance += move_step
	if traveled_distance >= max_distance:
		queue_free()

func setup(data: ProjectileData, shoot_direction: Vector2) -> void:
	direction = shoot_direction.normalized() if shoot_direction != Vector2.ZERO else Vector2.RIGHT
	rotation = direction.angle()
	
	if data == null:
		return
	damage = data.damage
	speed = data.speed
	max_distance = data.max_distance
	lifetime = data.lifetime
	
	var final_scale: float = data.scale
	if data.scale_by_damage and data.damage > 0:
		final_scale *= ((float(data.damage) / BASE_DAMAGE))
	scale = Vector2.ONE * final_scale

func _get_target_group() -> StringName:
	return Constants.GROUP_PLAYER if target_faction == TargetFaction.PLAYER else Constants.GROUP_ENEMIES

func _is_world_obstacle(body: Node2D) -> bool:
	if body is CollisionObject2D:
		return body.get_collision_layer_value(Constants.LAYER_WORLD)
	if body is TileMapLayer and body.tile_set != null and body.tile_set.get_physics_layers_count() > 0:
		var world_bit: int = 1 << (Constants.LAYER_WORLD - 1)
		return (body.tile_set.get_physics_layer_collision_layer(0) & world_bit) != 0
	return false

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(_get_target_group()):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
	elif _is_world_obstacle(body):
		queue_free()
