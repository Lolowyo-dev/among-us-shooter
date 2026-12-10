extends Node

signal score_changed(new_score: int)

const MAIN_SCENE_UID: String = "uid://buvg0jf1cofpq"
const MENU_SCENE_UID: String = "uid://dmy66mlosobmt"
const DEFAULT_DIFFICULTY_UID: String = "uid://dy65cl0ggjlqd"
const HALL_OF_FAME_SCENE_PATH: String = "res://features/ui/hall_of_fame_screen.tscn"

enum LeaderboardSort { WAVE_AND_SCORE, TIME }

var is_game_ended: bool = false
var total_time: float = 0.0

var score: int = 0:
	set(value):
		score = value
		score_changed.emit(score)

var current_difficulty: DifficultySettings = null

var scores: Array[Dictionary] = []
var pending_save_data: Dictionary = {}

func _ready() -> void:
	scores = StorageService.load_leaderboard()

func get_difficulty() -> DifficultySettings:
	if current_difficulty == null:
		current_difficulty = load(DEFAULT_DIFFICULTY_UID) as DifficultySettings
	return current_difficulty

func add_score(points: int = 1) -> void:
	score += points

func add_play_time(delta: float) -> void:
	total_time += delta

func reset_game() -> void:
	score = 0
	is_game_ended = false
	total_time = 0.0
	pending_save_data = {}

func restart_game() -> void:
	reset_game()
	get_tree().reload_current_scene()

func start_game() -> void:
	reset_game()
	get_tree().change_scene_to_file(MAIN_SCENE_UID)

func go_to_main_menu() -> void:
	reset_game()
	get_tree().change_scene_to_file(MENU_SCENE_UID)

func go_to_hall_of_fame() -> void:
	get_tree().change_scene_to_file(HALL_OF_FAME_SCENE_PATH)

func add_leaderboard_entry(player_name: String, points: int, play_time: float, reached_wave: int) -> void:
	var clean_name: String = player_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Anonimowy gracz"
	var entry: Dictionary = {
		"player_name": clean_name,
		"wave": reached_wave,
		"score": points,
		"total_time": snappedf(play_time, 0.1),
		"difficulty": get_difficulty().display_name
	}
	scores.append(entry)
	StorageService.save_leaderboard(scores)

func get_best_scores(
	difficulty_name: String,
	limit: int = 10,
	sort_mode: LeaderboardSort = LeaderboardSort.WAVE_AND_SCORE
) -> Array[Dictionary]:
	var filtered: Array[Dictionary] = []
	for entry: Dictionary in scores:
		if str(entry.get("difficulty", "")) == difficulty_name:
			filtered.append(entry)
	
	filtered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _compare_entries(a, b, sort_mode)
	)

	var top: Array[Dictionary] = []
	for i: int in range(mini(limit, filtered.size())):
		top.append(filtered[i])
	return top

func _compare_entries(a: Dictionary, b: Dictionary, sort_mode: LeaderboardSort) -> bool:
	var a_wave: int = int(a.get("wave", 0))
	var b_wave: int = int(b.get("wave", 0))
	var a_score: int = int(a.get("score", 0))
	var b_score: int = int(b.get("score", 0))
	var a_time: float = float(a.get("total_time", 0.0))
	var b_time: float = float(b.get("total_time", 0.0))

	if sort_mode == LeaderboardSort.TIME:
		if not is_equal_approx(a_time, b_time):
			return a_time > b_time
		if a_wave != b_wave:
			return a_wave > b_wave
		return a_score > b_score

	if a_wave != b_wave:
		return a_wave > b_wave
	if a_score != b_score:
		return a_score > b_score
	return a_time > b_time

func has_saved_run() -> bool:
	return StorageService.has_save()

func get_saved_run_preview() -> Dictionary:
	return StorageService.load_run()

func save_shop_checkpoint(next_wave: int, player_hp: int, player_ammo: int, player_pos: Vector2) -> void:
	var diff: DifficultySettings = get_difficulty()
	var data: Dictionary = {
		"next_wave": next_wave,
		"score": score,
		"total_time": snappedf(total_time, 0.1),
		"difficulty_path": diff.resource_path,
		"player_hp": player_hp,
		"player_ammo": player_ammo,
		"player_pos": {"x": player_pos.x, "y": player_pos.y}
	}
	StorageService.save_run(data)

func continue_saved_game() -> void:
	var save_data: Dictionary = StorageService.load_run()
	if save_data.is_empty():
		start_game()
		return
	reset_game()
	pending_save_data = save_data
	var diff_path: String = str(save_data.get("difficulty_path", ""))
	if not diff_path.is_empty() and ResourceLoader.exists(diff_path):
		current_difficulty = load(diff_path) as DifficultySettings
	get_tree().change_scene_to_file(MAIN_SCENE_UID)

func consume_pending_save() -> Dictionary:
	var data := pending_save_data.duplicate()
	pending_save_data.clear()
	return data

func clear_saved_run() -> void:
	StorageService.clear_save()
