extends Control

@onready var menu_panel: PanelContainer = $MenuPanel
@onready var exit_panel: Control = $ExitPanel
@onready var character_select_panel: PanelContainer = $CharacterSelectPanel
@onready var settings_button: TextureButton = $MenuPanel/Center/PanelVBox/SettingsRow/SettingsButton
@onready var sound_button: TextureButton = $MenuPanel/Center/PanelVBox/SettingsRow/SoundButton

var sound_muted := false


func _ready() -> void:
	$TopRow/LogoTexture.texture = preload("res://asset/title screen/Font Judul KATAVERSE.png")
	$BackgroundTexture.texture = preload("res://asset/title screen/Golden-Hour School Courtyard.png")
	$ExitPanel/PanelTexture.texture = preload("res://asset/title screen/panel pertanyaan kalo mau keluar.png")

	$MenuColumn/PlayButton.pressed.connect(_on_play_pressed)
	$MenuColumn/MenuButton.pressed.connect(_on_menu_pressed)
	$MenuColumn/ExitButton.pressed.connect(_on_exit_pressed)
	menu_panel.hide()
	exit_panel.hide()

	settings_button.pressed.connect(_on_settings_pressed)
	sound_button.pressed.connect(_on_sound_pressed)
	$MenuPanel/Center/PanelVBox/CloseButton.pressed.connect(_on_menu_closed)
	$ExitPanel/YesButton.pressed.connect(_on_exit_confirmed)
	$ExitPanel/CancelButton.pressed.connect(_on_exit_cancelled)

	character_select_panel.hide()
	$CharacterSelectPanel/VBoxContainer/Buttons/MaleButton.pressed.connect(_on_male_pressed)
	$CharacterSelectPanel/VBoxContainer/Buttons/FemaleButton.pressed.connect(_on_female_pressed)


func _on_play_pressed() -> void:
	character_select_panel.show()


func _on_male_pressed() -> void:
	Game.selected_mc = Game.McGender.MALE
	get_tree().change_scene_to_file("res://test_map.tscn")


func _on_female_pressed() -> void:
	Game.selected_mc = Game.McGender.FEMALE
	get_tree().change_scene_to_file("res://test_map.tscn")


func _on_menu_pressed() -> void:
	menu_panel.show()


func _on_menu_closed() -> void:
	menu_panel.hide()


func _on_exit_pressed() -> void:
	exit_panel.show()


func _on_exit_confirmed() -> void:
	get_tree().quit()


func _on_exit_cancelled() -> void:
	exit_panel.hide()


func _on_settings_pressed() -> void:
	menu_panel.hide()


func _on_sound_pressed() -> void:
	sound_muted = not sound_muted
	AudioServer.set_bus_mute(0, sound_muted)
	sound_button.modulate = Color(0.62, 0.62, 0.62) if sound_muted else Color.WHITE
