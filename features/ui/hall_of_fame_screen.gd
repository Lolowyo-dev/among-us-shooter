class_name HallOfFameScreen
extends Control

const MAX_ENTRIES: int = 10
const FALLBACK_DIFFICULTIES: Array[String] = ["Łatwy", "Normalny", "Trudny"]

@export var difficulties: Array[DifficultySettings] = []

@onready var difficulty_tabs_box: HBoxContainer = %DifficultyTabsBox
@onready var sort_wave_button: Button = %SortWaveButton
@onready var sort_time_button: Button = %SortTimeButton
@onready var entries_container: VBoxContainer = %EntriesContainer
@onready var back_button: Button = %BackButton

var selected_difficulty: String = "Normalny"
var current_sort: GameState.LeaderboardSort = GameState.LeaderboardSort.WAVE_AND_SCORE
var _tab_buttons: Dictionary = {}

func _ready() -> void:
	selected_difficulty = GameState.get_difficulty().display_name
	_build_difficulty_tabs()

	sort_wave_button.pressed.connect(_on_sort_changed.bind(GameState.LeaderboardSort.WAVE_AND_SCORE))
	sort_time_button.pressed.connect(_on_sort_changed.bind(GameState.LeaderboardSort.TIME))
	back_button.pressed.connect(func() -> void: GameState.go_to_main_menu())

	_update_controls_state()
	_refresh_table()
	back_button.grab_focus()

func _build_difficulty_tabs() -> void:
	var names: Array[String] = []
	for diff: DifficultySettings in difficulties:
		if diff != null and not names.has(diff.display_name):
			names.append(diff.display_name)
	if names.is_empty():
		names.assign(FALLBACK_DIFFICULTIES)
	if not names.has(selected_difficulty):
		selected_difficulty = names[0]

	for diff_name: String in names:
		var btn := Button.new()
		btn.text = diff_name
		btn.custom_minimum_size = Vector2(110, 34)
		btn.pressed.connect(_on_difficulty_selected.bind(diff_name))
		difficulty_tabs_box.add_child(btn)
		_tab_buttons[diff_name] = btn

func _on_difficulty_selected(diff_name: String) -> void:
	selected_difficulty = diff_name
	_update_controls_state()
	_refresh_table()

func _on_sort_changed(sort_mode: GameState.LeaderboardSort) -> void:
	current_sort = sort_mode
	_update_controls_state()
	_refresh_table()

func _update_controls_state() -> void:
	for diff_name: String in _tab_buttons:
		var btn: Button = _tab_buttons[diff_name]
		btn.disabled = (diff_name == selected_difficulty)
		btn.modulate = Color.GOLD if diff_name == selected_difficulty else Color.WHITE

	sort_wave_button.disabled = (current_sort == GameState.LeaderboardSort.WAVE_AND_SCORE)
	sort_time_button.disabled = (current_sort == GameState.LeaderboardSort.TIME)

func _refresh_table() -> void:
	for child in entries_container.get_children():
		child.queue_free()

	entries_container.add_child(_create_row("#", "Gracz", "Fala", "Wynik", "Czas", Color(0.75, 0.8, 0.9)))

	var entries: Array[Dictionary] = GameState.get_best_scores(selected_difficulty, MAX_ENTRIES, current_sort)
	if entries.is_empty():
		var empty_label := Label.new()
		empty_label.text = "\nBrak zapisanych wyników dla poziomu: %s" % selected_difficulty
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.modulate = Color(0.7, 0.7, 0.75)
		entries_container.add_child(empty_label)
		return

	for i: int in range(entries.size()):
		var entry: Dictionary = entries[i]
		var row_color: Color = Color.GOLD if i == 0 else Color.WHITE
		var row := _create_row(
			"%d." % (i + 1),
			str(entry.get("player_name", "Anonimowy gracz")),
			"Fala %d" % int(entry.get("wave", 1)),
			"%d pkt" % int(entry.get("score", 0)),
			_format_time(float(entry.get("total_time", 0.0))),
			row_color
		)
		entries_container.add_child(row)

func _create_row(rank: String, player_name: String, wave_text: String, score_text: String, time_text: String, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var columns: Array = [
		[rank, 40.0, HORIZONTAL_ALIGNMENT_LEFT, false],
		[player_name, 160.0, HORIZONTAL_ALIGNMENT_LEFT, true],
		[wave_text, 85.0, HORIZONTAL_ALIGNMENT_RIGHT, false],
		[score_text, 85.0, HORIZONTAL_ALIGNMENT_RIGHT, false],
		[time_text, 80.0, HORIZONTAL_ALIGNMENT_RIGHT, false]
	]
	for col: Array in columns:
		var lbl := Label.new()
		lbl.text = col[0]
		lbl.custom_minimum_size.x = col[1]
		lbl.horizontal_alignment = col[2]
		if col[3]:
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.modulate = color
		row.add_child(lbl)
	return row

func _format_time(total_seconds: float) -> String:
	var clamped: float = maxf(0.0, total_seconds)
	var minutes: int = int(clamped / 60.0)
	var secs: float = fmod(clamped, 60.0)
	return "%d:%04.1f" % [minutes, secs]
