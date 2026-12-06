extends Node2D

const END_SCREEN_DELAY: float = 0.8

@onready var ground: TileMapLayer = $Ground
@onready var walls: TileMapLayer = get_node_or_null("Walls")
@onready var player: Player = $Player
@onready var projectiles_container: Node2D = $Projectiles
@onready var effects_container: Node2D = $Effects
@onready var enemies_container: Node2D = $Enemies
@onready var pickups_container: Node2D = $Pickups
@onready var enemy_spawner: EnemySpawner = $EnemySpawner
@onready var pickup_spawner: PickupSpawner = $PickupSpawner
@onready var hud: HUD = $HUD
@onready var game_over_screen: GameOverScreen = $GameOverScreen
@onready var pause_menu: PauseMenu = $PauseMenu

var map_bounds: MapBounds = MapBounds.new()
var difficulty: DifficultySettings
var round_timer: Timer

func _ready() -> void:
	GameState.reset_game()
	map_bounds.calculate(ground, walls)
	difficulty = GameState.get_difficulty()

	_setup_player()
	_register_preplaced_enemies()
	_connect_menus()
	_setup_round_timer()
	_setup_spawners()

func _setup_player() -> void:
	if player == null:
		return
	player.map_bounds = map_bounds
	player.set_spawn_containers(projectiles_container, effects_container)
	player.set_camera_limits()
	player.died.connect(_on_player_died)
	if hud != null:
		hud.setup(player)
		GameState.score_changed.connect(hud.update_score)
		hud.update_score(GameState.score)

func _register_preplaced_enemies() -> void:
	for parent in [enemies_container, self]:
		if parent == null:
			continue
		for child in parent.get_children():
			if child is Enemy:
				child.setup(player, difficulty, map_bounds)
				_bind_enemy(child)

func _bind_enemy(enemy: Enemy) -> void:
	enemy.set_spawn_containers(projectiles_container, effects_container)
	enemy.died.connect(_on_enemy_died.bind(enemy.score_value))

func _connect_menus() -> void:
	for screen in [game_over_screen, pause_menu]:
		if screen != null:
			screen.restart_requested.connect(_on_restart_requested)
			screen.menu_requested.connect(_on_menu_requested)

func _setup_round_timer() -> void:
	if difficulty == null:
		return
	round_timer = Timer.new()
	round_timer.one_shot = true
	round_timer.wait_time = difficulty.round_duration
	round_timer.timeout.connect(_on_round_timer_timeout)
	add_child(round_timer)
	round_timer.start()

	if hud != null:
		hud.update_timer(difficulty.round_duration)

func _setup_spawners() -> void:
	if enemy_spawner != null:
		enemy_spawner.enemy_spawned.connect(_bind_enemy)
		enemy_spawner.setup(player, difficulty, map_bounds, enemies_container)
		enemy_spawner.spawn_enemy()
	if pickup_spawner != null:
		pickup_spawner.setup(player, map_bounds, pickups_container)

func _process(_delta: float) -> void:
	if not GameState.is_game_ended and round_timer != null and hud != null:
		hud.update_timer(round_timer.time_left)

func _stop_gameplay_timers() -> void:
	if round_timer != null:
		round_timer.stop()
	if enemy_spawner != null:
		enemy_spawner.stop()
	if pickup_spawner != null:
		pickup_spawner.stop()

func _on_round_timer_timeout() -> void:
	if GameState.is_game_ended:
		return
	GameState.is_game_ended = true
	_stop_gameplay_timers()
	if hud != null:
		hud.update_timer(0.0)
	_show_end_screen(true)

func _on_enemy_died(points: int) -> void:
	GameState.add_score(points)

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
