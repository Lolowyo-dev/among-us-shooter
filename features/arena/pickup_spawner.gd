class_name PickupSpawner
extends Node

@export_group("Sceny Pickupów")
@export var medkit_scene: PackedScene
@export var ammo_scene: PackedScene

@export_group("Parametry Spawnu")
@export var max_pickups: int = 8
@export_range(0.0, 100.0, 1.0, "suffix:%") var medkit_chance: float = 20.0
@export var min_pickup_spacing: float = 28.0
@export var spawn_margin: float = 64.0
@export var min_player_distance: float = 80.0
@export var spawn_anim_duration: float = 0.35

@onready var spawn_timer: Timer = get_node_or_null("PickupSpawnTimer") as Timer

var _player: Node2D = null
var _map_bounds: MapBounds = null
var _container: Node = null

func _ready() -> void:
	if spawn_timer != null:
		spawn_timer.timeout.connect(_on_spawn_timer_timeout)

func setup(target_player: Node2D, arena: MapBounds, container: Node) -> void:
	_player = target_player
	_map_bounds = arena
	_container = container

func stop() -> void:
	if spawn_timer != null:
		spawn_timer.stop()

func spawn_pickup(scene: PackedScene) -> void:
	if scene == null or _map_bounds == null or _container == null:
		return
	var pickup := scene.instantiate() as Node2D
	if pickup == null:
		return

	var existing_pickups: Array[Node] = get_tree().get_nodes_in_group(Constants.GROUP_PICKUPS)
	pickup.global_position = _map_bounds.get_safe_random_position(
		spawn_margin,
		_player,
		min_player_distance,
		existing_pickups,
		min_pickup_spacing
	)
	_container.add_child(pickup)

	pickup.scale = Vector2.ZERO
	var tween := pickup.create_tween()
	tween.tween_property(pickup, "scale", Vector2.ONE, spawn_anim_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_spawn_timer_timeout() -> void:
	if GameState.is_game_ended or _map_bounds == null or _container == null:
		return
	if get_tree().get_node_count_in_group(Constants.GROUP_PICKUPS) >= max_pickups:
		return

	if randf() < (medkit_chance / 100.0):
		spawn_pickup(medkit_scene)
	else:
		spawn_pickup(ammo_scene)
