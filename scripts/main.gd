extends Node2D

@export_group("Spawner Pickupów")
@export var medkit_scene: PackedScene
@export var ammo_scene: PackedScene
@export_range(0, 50, 1) var max_pickups: int = 8
@export_range(0.0, 100.0, 1.0, "suffix:%") var medkit_chance: float = 20.0
@export_range(0.0, 200.0, 4.0, "suffix:px") var min_pickup_spacing: float = 28.0

@onready var ground: TileMapLayer = $Ground
@onready var walls: TileMapLayer = get_node_or_null("Walls")
@onready var player: Player = $Player
@onready var hud: HUD = $HUD
@onready var game_over_screen: GameOverScreen = $GameOverScreen
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var pickup_spawn_timer: Timer = $PickupSpawnTimer

const ENEMY_SPAWN_MARGIN: float = 100.0
const ENEMY_SPAWN_MIN_PLAYER_DIST: float = 140.0
const PICKUP_SPAWN_MARGIN: float = 64.0
const PICKUP_SPAWN_MIN_PLAYER_DIST: float = 80.0
const PICKUP_SPAWN_ANIM_TIME: float = 0.35
const SPAWN_MAX_ATTEMPTS: int = 10
const END_SCREEN_DELAY: float = 0.8

var map_bounds: MapBounds = MapBounds.new()
var difficulty: DifficultySettings
var round_timer: Timer
var enemy_spawn_timer: Timer

func _ready() -> void:
	GameState.reset_game()
	map_bounds.calculate(ground)
	difficulty = GameState.get_difficulty()
	
	for child in get_children():
		if child is Enemy:
			_register_enemy(child)
	
	if player != null:
		player.map_bounds = map_bounds
		player.set_camera_limits()
		if hud != null:
			hud.setup(player)
			GameState.score_changed.connect(hud.update_score)
			hud.update_score(GameState.score)
		player.died.connect(_on_player_died)
	
	if game_over_screen != null:
		game_over_screen.restart_requested.connect(_on_restart_requested)
		game_over_screen.menu_requested.connect(_on_menu_requested)
	
	if pause_menu != null:
		pause_menu.restart_requested.connect(_on_restart_requested)
		pause_menu.menu_requested.connect(_on_menu_requested)
	
	_setup_timers()
	_spawn_enemy()

func _setup_timers() -> void:
	round_timer = Timer.new()
	round_timer.one_shot = true
	round_timer.wait_time = difficulty.round_duration
	round_timer.timeout.connect(_on_round_timer_timeout)
	add_child(round_timer)
	round_timer.start()
	
	enemy_spawn_timer = Timer.new()
	enemy_spawn_timer.wait_time = difficulty.spawn_interval
	enemy_spawn_timer.timeout.connect(_on_enemy_spawn_timer_timeout)
	add_child(enemy_spawn_timer)
	enemy_spawn_timer.start()
	
	if hud != null:
		hud.update_timer(difficulty.round_duration)

func _process(_delta: float) -> void:
	if not GameState.is_game_ended and round_timer != null and hud != null:
		hud.update_timer(round_timer.time_left)

func _stop_gameplay_timers() -> void:
	if round_timer != null:
		round_timer.stop()
	if enemy_spawn_timer != null:
		enemy_spawn_timer.stop()
	if pickup_spawn_timer != null:
		pickup_spawn_timer.stop()

func _on_round_timer_timeout() -> void:
	if GameState.is_game_ended:
		return
	GameState.is_game_ended = true
	_stop_gameplay_timers()
	if hud != null:
		hud.update_timer(0.0)
	_show_end_screen(true)

func _on_enemy_spawn_timer_timeout() -> void:
	_spawn_enemy()

func _spawn_enemy() -> void:
	if GameState.is_game_ended or difficulty == null or difficulty.enemy_scene == null:
		return
	if get_tree().get_node_count_in_group(Constants.GROUP_ENEMIES) >= difficulty.max_enemies:
		return
	
	var enemy := difficulty.enemy_scene.instantiate() as Enemy
	if enemy == null:
		return
	
	enemy.global_position = _get_safe_spawn_position(ENEMY_SPAWN_MARGIN, ENEMY_SPAWN_MIN_PLAYER_DIST, false)
	_register_enemy(enemy)
	add_child(enemy)

func _register_enemy(enemy: Enemy) -> void:
	enemy.setup(player, difficulty, map_bounds)
	enemy.died.connect(_on_enemy_died.bind(enemy.score_value))

func _on_enemy_died(points: int) -> void:
	GameState.add_score(points)

func _get_safe_spawn_position(margin: float, min_player_dist: float, avoid_pickups: bool) -> Vector2:
	var best_pos: Vector2 = map_bounds.get_random_position(margin)
	var best_player_dist: float = -1.0
	var existing_pickups: Array[Node] = []
	if avoid_pickups:
		existing_pickups = get_tree().get_nodes_in_group(Constants.GROUP_PICKUPS)
	
	for attempt in SPAWN_MAX_ATTEMPTS:
		var candidate: Vector2 = map_bounds.get_random_position(margin)
		if not _is_free_of_walls(candidate):
			continue
		var player_dist: float = candidate.distance_to(player.global_position) if player != null else min_player_dist
		if player_dist > best_player_dist:
			best_player_dist = player_dist
			best_pos = candidate
		
		var overlaps_pickup: bool = false
		for p in existing_pickups:
			if p is Node2D and candidate.distance_to(p.global_position) < min_pickup_spacing:
				overlaps_pickup = true
				break
		
		if player_dist >= min_player_dist and not overlaps_pickup:
			return candidate
	
	return best_pos

func _is_free_of_walls(pos: Vector2) -> bool:
	if walls == null:
		return true
	var cell: Vector2i = walls.local_to_map(walls.to_local(pos))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var tile_data: TileData = walls.get_cell_tile_data(cell + Vector2i(dx, dy))
			if tile_data != null and tile_data.get_collision_polygons_count(0) > 0:
				return false
	return true

func _on_player_died() -> void:
	if GameState.is_game_ended:
		return
	GameState.is_game_ended = true
	_stop_gameplay_timers()
	if pause_menu != null:
		pause_menu.enabled = false
	_start_end_screen_timer(END_SCREEN_DELAY)

func _start_end_screen_timer(delay: float) -> void:
	var end_timer := Timer.new()
	end_timer.one_shot = true
	end_timer.wait_time = delay
	end_timer.timeout.connect(_show_end_screen.bind(false))
	end_timer.timeout.connect(end_timer.queue_free)
	add_child(end_timer)
	end_timer.start()

func _show_end_screen(is_victory: bool) -> void:
	if pause_menu != null:
		pause_menu.enabled = false
	get_tree().paused = true
	if game_over_screen != null:
		game_over_screen.show_screen(is_victory, GameState.score)

func _on_restart_requested() -> void:
	get_tree().paused = false
	GameState.restart_game()

func _on_menu_requested() -> void:
	get_tree().paused = false
	GameState.go_to_main_menu()

func spawn_pickup(scene: PackedScene) -> void:
	if scene == null:
		return
	var pickup := scene.instantiate() as Node2D
	if pickup == null:
		return
	
	pickup.global_position = _get_safe_spawn_position(PICKUP_SPAWN_MARGIN, PICKUP_SPAWN_MIN_PLAYER_DIST, true)
	add_child(pickup)
	
	pickup.scale = Vector2.ZERO
	var tween := pickup.create_tween()
	tween.tween_property(pickup, "scale", Vector2.ONE, PICKUP_SPAWN_ANIM_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_pickup_spawn_timer_timeout() -> void:
	if GameState.is_game_ended:
		return
	if get_tree().get_node_count_in_group(Constants.GROUP_PICKUPS) >= max_pickups:
		return
	
	if randf() < (medkit_chance / 100.0):
		spawn_pickup(medkit_scene)
	else:
		spawn_pickup(ammo_scene)
