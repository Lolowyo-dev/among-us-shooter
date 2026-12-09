class_name EnemySpawner
extends Node

signal enemy_spawned(enemy: Enemy)

@export var spawn_margin: float = 100.0
@export var min_player_distance: float = 140.0

var _player: Character = null
var _difficulty: DifficultySettings = null
var _map_bounds: MapBounds = null
var _container: Node = null
var _spawn_timer: Timer = null

func setup(target_player: Character, diff: DifficultySettings, arena: MapBounds, container: Node) -> void:
	_player = target_player
	_difficulty = diff
	_map_bounds = arena
	_container = container
	
	if _difficulty == null:
		return
	
	if _spawn_timer == null:
		_spawn_timer = Timer.new()
		_spawn_timer.timeout.connect(_on_spawn_timer_timeout)
		add_child(_spawn_timer)
	
	start()

func stop() -> void:
	if _spawn_timer != null:
		_spawn_timer.stop()

func start() -> void:
	if _difficulty == null or _spawn_timer == null:
		return
	_spawn_timer.wait_time = _difficulty.spawn_interval
	_spawn_timer.start()

func update_difficulty(diff: DifficultySettings) -> void:
	_difficulty = diff
	if _difficulty == null or _spawn_timer == null:
		return
	_spawn_timer.wait_time = _difficulty.spawn_interval

func spawn_enemy() -> void:
	if GameState.is_game_ended or _difficulty == null or _difficulty.enemy_scene == null:
		return
	if _map_bounds == null or _container == null:
		return
	if get_tree().get_node_count_in_group(Constants.GROUP_ENEMIES) >= _difficulty.max_enemies:
		return
	
	var enemy := _difficulty.enemy_scene.instantiate() as Enemy
	if enemy == null:
		return

	enemy.global_position = _map_bounds.get_safe_random_position(spawn_margin, _player, min_player_distance)
	enemy.setup(_player, _difficulty, _map_bounds)
	_container.add_child(enemy)
	enemy_spawned.emit(enemy)

func _on_spawn_timer_timeout() -> void:
	spawn_enemy()
