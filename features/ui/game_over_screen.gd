class_name GameOverScreen
extends CanvasLayer

signal restart_requested
signal menu_requested

@onready var title_label: Label = %TitleLabel
@onready var score_label: Label = %ScoreLabel
@onready var restart_button: Button = %RestartButton
@onready var menu_button: Button = %MenuButton
@onready var wave_label: Label = %WaveLabel

func _ready() -> void:
	if get_tree().current_scene != self:
		hide()
	if title_label.label_settings != null:
		title_label.label_settings = title_label.label_settings.duplicate()
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	menu_button.pressed.connect(func() -> void: menu_requested.emit())

func show_screen(final_score: int, reached_wave: int) -> void:
	var title_color: Color = Color.INDIAN_RED
	title_label.text = "KONIEC GRY"
	if title_label.label_settings != null:
		title_label.label_settings.font_color = title_color
	else:
		title_label.add_theme_color_override("font_color", title_color)
	
	score_label.text = "Wynik: %d" % final_score
	wave_label.text = "Dotarto do fali: %d" % reached_wave
	show()
	restart_button.grab_focus()
