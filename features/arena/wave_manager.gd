class_name  WaveManager
extends Node

enum Phase { COMBAT, SHOPPING }

signal wave_started(wave_number: int, wave_difficulty: DifficultySettings)
signal shopping_started(completed_wave: int, next_wave: int, next_difficulty: DifficultySettings)
signal time_updated(seconds_left: float)

var current_wave: int = 0
var phase: Phase = Phase.COMBAT
var wave_elapsed_time: float = 0.0

var _base_difficulty: DifficultySettings = null
var _wave_timer: Timer = null

func _ready() -> void:
	_wave_timer = Timer.new()
	_wave_timer.one_shot = true
	_wave_timer.timeout.connect(_on_wave_timer_timeout)
	add_child(_wave_timer)

func _process(delta: float) -> void:
	if GameState.is_game_ended or phase != Phase.COMBAT or _wave_timer == null or _wave_timer.is_stopped():
		return
	wave_elapsed_time += delta
	GameState.add_play_time(delta)
	time_updated.emit(_wave_timer.time_left)

func setup(base_difficulty: DifficultySettings) -> void:
	_base_difficulty = base_difficulty
	current_wave = 0
	phase = Phase.COMBAT
	wave_elapsed_time = 0.0

func start_first_wave() -> void:
	start_wave(1)

func start_next_wave() -> void:
	if GameState.is_game_ended or phase != Phase.SHOPPING:
		return
	start_wave(current_wave + 1)

func start_wave(wave_number: int) -> void:
	if GameState.is_game_ended or _base_difficulty == null:
		return
	current_wave = maxi(1, wave_number)
	phase = Phase.COMBAT
	wave_elapsed_time = 0.0
	var wave_diff: DifficultySettings = _base_difficulty.create_wave_copy(current_wave)
	if _wave_timer != null:
		_wave_timer.wait_time = wave_diff.wave_duration
		_wave_timer.start()
	time_updated.emit(wave_diff.wave_duration)
	wave_started.emit(current_wave, wave_diff)

func stop() -> void:
	if _wave_timer != null:
		_wave_timer.stop()

func _on_wave_timer_timeout() -> void:
	if GameState.is_game_ended or _base_difficulty == null or phase != Phase.COMBAT:
		return
	phase = Phase.SHOPPING
	time_updated.emit(0.0)
	var next_wave: int = current_wave + 1
	var next_diff: DifficultySettings = _base_difficulty.create_wave_copy(next_wave)
	shopping_started.emit(current_wave, next_wave, next_diff)

func restore_shopping_phase(completed_wave: int) -> void:
	if _base_difficulty == null:
		return
	current_wave = maxi(1, completed_wave)
	phase = Phase.SHOPPING
	wave_elapsed_time = 0.0
	time_updated.emit(0.0)
	var next_wave: int = current_wave + 1
	var next_diff: DifficultySettings = _base_difficulty.create_wave_copy(next_wave)
	shopping_started.emit(current_wave, next_wave, next_diff)
