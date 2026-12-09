extends Node

signal score_changed(new_score: int)

const MAIN_SCENE_UID: String = "uid://buvg0jf1cofpq"
const MENU_SCENE_UID: String = "uid://dmy66mlosobmt"
const DEFAULT_DIFFICULTY_UID: String = "uid://dy65cl0ggjlqd"

var is_game_ended: bool = false
var total_time: float = 0.0

var score: int = 0:
	set(value):
		score = value
		score_changed.emit(score)

var current_difficulty: DifficultySettings = null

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

func restart_game() -> void:
	reset_game()
	get_tree().reload_current_scene()

func start_game() -> void:
	reset_game()
	get_tree().change_scene_to_file(MAIN_SCENE_UID)

func go_to_main_menu() -> void:
	reset_game()
	get_tree().change_scene_to_file(MENU_SCENE_UID)
