extends Control

@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var start_button: Button = $CenterContainer/MenuBox/StartButton
@onready var settings_button: Button = $CenterContainer/MenuBox/SettingsButton
@onready var exit_button: Button = $CenterContainer/MenuBox/ExitButton
@onready var back_button: Button = $SettingsPanel/MarginContainer/SettingsBox/BackButton
@onready var volume_slider: HSlider = $SettingsPanel/MarginContainer/SettingsBox/VolumeSlider


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	back_button.pressed.connect(_on_settings_back_pressed)
	volume_slider.value_changed.connect(_on_volume_changed)
	settings_panel.hide()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/LevelSelect.tscn")


func _on_settings_pressed() -> void:
	settings_panel.show()


func _on_exit_pressed() -> void:
	get_tree().quit()


func _on_settings_back_pressed() -> void:
	settings_panel.hide()


func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(value))
