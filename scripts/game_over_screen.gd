class_name GameOverScreen
extends CanvasLayer

signal restart_requested
signal menu_requested

@onready var title_label: Label = %TitleLabel
@onready var score_label: Label = %ScoreLabel
@onready var restart_button: Button = %RestartButton
@onready var menu_button: Button = %MenuButton

func _ready() -> void:
	hide()
	if title_label.label_settings != null:
		title_label.label_settings = title_label.label_settings.duplicate()
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	menu_button.pressed.connect(func() -> void: menu_requested.emit())

func show_screen(is_victory: bool, final_score: int) -> void:
	var title_color: Color = Color.GOLD if is_victory else Color.INDIAN_RED
	title_label.text = "ZWYCIĘSTWO!" if is_victory else "KONIEC GRY"
	if title_label.label_settings != null:
		title_label.label_settings.font_color = title_color
	else:
		title_label.add_theme_color_override("font_color", title_color)
	
	score_label.text = "Wynik: %d" % final_score
	show()
	restart_button.grab_focus()
