class_name GameOverScreen
extends CanvasLayer

signal restart_requested
signal menu_requested

@onready var title_label: Label = %TitleLabel
@onready var score_label: Label = %ScoreLabel
@onready var restart_button: Button = %RestartButton
@onready var menu_button: Button = %MenuButton
@onready var wave_label: Label = %WaveLabel
@onready var time_label: Label = %TimeLabel
@onready var player_name_input: LineEdit = %PlayerNameInput
@onready var save_score_button: Button = %SaveScoreButton
@onready var hall_of_fame_button: Button = %HallOfFameButton

var _final_score: int = 0
var _reached_wave: int = 1
var _play_time: float = 0.0

func _ready() -> void:
	if get_tree().current_scene != self:
		hide()
	if title_label.label_settings != null:
		title_label.label_settings = title_label.label_settings.duplicate()
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	menu_button.pressed.connect(func() -> void: menu_requested.emit())
	save_score_button.pressed.connect(_on_save_score_pressed)
	player_name_input.text_submitted.connect(func(_text: String) -> void: _on_save_score_pressed())
	hall_of_fame_button.pressed.connect(func() -> void:
		get_tree().paused = false
		GameState.go_to_hall_of_fame()
	)

func show_screen(final_score: int, reached_wave: int, play_time: float = 0.0) -> void:
	_final_score = final_score
	_reached_wave = reached_wave
	_play_time = play_time

	var title_color: Color = Color.INDIAN_RED
	title_label.text = "KONIEC GRY"
	if title_label.label_settings != null:
		title_label.label_settings.font_color = title_color
	else:
		title_label.add_theme_color_override("font_color", title_color)
	
	score_label.text = "Wynik: %d" % final_score
	wave_label.text = "Dotarto do fali: %d" % reached_wave
	time_label.text = "Czas gry: %s" % _format_time(play_time)

	save_score_button.disabled = false
	save_score_button.text = "Zapisz wynik"
	player_name_input.editable = true
	show()
	player_name_input.grab_focus()

func _on_save_score_pressed() -> void:
	if save_score_button.disabled:
		return
	GameState.add_leaderboard_entry(player_name_input.text, _final_score, _play_time, _reached_wave)
	save_score_button.disabled = true
	save_score_button.text = "Zapisano ✓"
	player_name_input.editable = false

func _format_time(total_seconds: float) -> String:
	var clamped: float = maxf(0.0, total_seconds)
	var minutes: int = int(clamped / 60.0)
	var secs: float = fmod(clamped, 60.0)
	return "%d:%04.1f" % [minutes, secs]
