extends Control

@onready var level_1_button: Button = $CenterContainer/MenuBox/Level1Button
@onready var back_button: Button = $BackButton


func _ready() -> void:
	level_1_button.pressed.connect(_on_level_1_pressed)
	back_button.pressed.connect(_on_back_pressed)


func _on_level_1_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/Game.tscn")


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
