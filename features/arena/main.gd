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
@onready var wave_manager: WaveManager = $WaveManager
@onready var shop_screen: ShopScreen = $ShopScreen

var map_bounds: MapBounds = MapBounds.new()
var difficulty: DifficultySettings

func _ready() -> void:
	var save_data: Dictionary = GameState.consume_pending_save()
	GameState.reset_game()
	map_bounds.calculate(ground, walls)
	difficulty = GameState.get_difficulty()

	if not save_data.is_empty():
		GameState.score = int(save_data.get("score", 0))
		GameState.total_time = float(save_data.get("total_time", 0.0))

	_setup_player()
	if not save_data.is_empty():
		_apply_saved_player_state(save_data)
	_register_preplaced_enemies()
	_connect_menus()
	_setup_spawners()
	_setup_waves(save_data)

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
	if shop_screen != null:
		shop_screen.next_wave_requested.connect(_on_next_wave_requested)

func _setup_waves(save_data: Dictionary = {}) -> void:
	if wave_manager == null or difficulty == null:
		return
	wave_manager.wave_started.connect(_on_wave_started)
	wave_manager.shopping_started.connect(_on_shopping_started)
	if hud != null:
		wave_manager.time_updated.connect(hud.update_timer)
	wave_manager.setup(difficulty)

	if save_data.is_empty():
		wave_manager.start_first_wave()
	else:
		var next_wave: int = maxi(2, int(save_data.get("next_wave", 2)))
		var completed_wave: int = next_wave - 1
		if hud != null:
			hud.update_wave(completed_wave)
			hud.update_timer(0.0)
		wave_manager.restore_shopping_phase(completed_wave)

func _apply_saved_player_state(save_data: Dictionary) -> void:
	if player == null:
		return
	var pos_data: Variant = save_data.get("player_pos", {})
	if pos_data is Dictionary:
		var restored_pos := Vector2(
			float(pos_data.get("x", player.global_position.x)),
			float(pos_data.get("y", player.global_position.y))
		)
		player.global_position = map_bounds.clamp_position(restored_pos, player.get_sprite_radius())
	if player.health_component != null:
		var saved_hp: int = clampi(
			int(save_data.get("player_hp", player.health_component.max_health)),
			1,
			player.health_component.max_health
		)
		player.health_component.health = saved_hp
		player.health_component.health_changed.emit(saved_hp, player.health_component.max_health)
	player.ammo = clampi(int(save_data.get("player_ammo", player.max_ammo)), 0, player.max_ammo)
	player.ammo_changed.emit(player.ammo, player.max_ammo)

func _setup_spawners() -> void:
	if enemy_spawner != null:
		enemy_spawner.enemy_spawned.connect(_bind_enemy)
		enemy_spawner.setup(player, difficulty, map_bounds, enemies_container)
	if pickup_spawner != null:
		pickup_spawner.setup(player, map_bounds, pickups_container)

func _stop_gameplay_timers() -> void:
	if wave_manager != null:
		wave_manager.stop()
	if enemy_spawner != null:
		enemy_spawner.stop()
	if pickup_spawner != null:
		pickup_spawner.stop()

func _on_wave_started(wave_number: int, wave_difficulty: DifficultySettings) -> void:
	get_tree().paused = false
	if pause_menu != null:
		pause_menu.enabled = true
	if hud != null:
		hud.update_wave(wave_number)
	if enemy_spawner != null:
		enemy_spawner.update_difficulty(wave_difficulty)
		enemy_spawner.start()
		enemy_spawner.spawn_enemy()

func _on_shopping_started(completed_wave: int, next_wave: int, next_difficulty: DifficultySettings) -> void:
	if GameState.is_game_ended:
		return
	if enemy_spawner != null:
		enemy_spawner.stop()
	_clear_wave_entities()
	if player != null:
		var hp: int = player.health_component.health if player.health_component != null else 100
		GameState.save_shop_checkpoint(next_wave, hp, player.ammo, player.global_position)
	if pause_menu != null:
		pause_menu.enabled = false
	get_tree().paused = true
	if shop_screen != null:
		var wave_time: float = wave_manager.wave_elapsed_time if wave_manager != null else 0.0
		shop_screen.show_shop(completed_wave, next_wave, next_difficulty, wave_time, GameState.total_time)

func _on_next_wave_requested() -> void:
	if wave_manager != null:
		wave_manager.start_next_wave()

func _clear_wave_entities() -> void:
	for container in [enemies_container, projectiles_container]:
		if container == null:
			continue
		for child in container.get_children():
			child.queue_free()

func _on_enemy_died(points: int) -> void:
	GameState.add_score(points)

func _on_player_died() -> void:
	if GameState.is_game_ended:
		return
	GameState.is_game_ended = true
	GameState.clear_saved_run()
	_stop_gameplay_timers()
	if pause_menu != null:
		pause_menu.enabled = false
	_start_end_screen_timer(END_SCREEN_DELAY)

func _start_end_screen_timer(delay: float) -> void:
	var end_timer := Timer.new()
	end_timer.one_shot = true
	end_timer.wait_time = delay
	end_timer.timeout.connect(_show_end_screen)
	end_timer.timeout.connect(end_timer.queue_free)
	add_child(end_timer)
	end_timer.start()

func _show_end_screen() -> void:
	if pause_menu != null:
		pause_menu.enabled = false
	get_tree().paused = true
	if game_over_screen != null:
		var reached_wave: int = wave_manager.current_wave if wave_manager != null else 1
		game_over_screen.show_screen(GameState.score, reached_wave, GameState.total_time)

func _on_restart_requested() -> void:
	get_tree().paused = false
	GameState.restart_game()

func _on_menu_requested() -> void:
	get_tree().paused = false
	GameState.go_to_main_menu()
