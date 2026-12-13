extends Control

@export var music_node : AudioStreamPlayer
@export var menu_button : Button
@export var settings_popup : Control

var days_music : Array[AudioStream] = []

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	_load_days_music()

func _load_days_music() -> void:
	var directory = DirAccess.open("res://assets/music/days/")
	
	if directory == null:
		push_warning("Day music folder not found.")
		return
	
	for file in directory.get_files():
		if file.get_extension().to_lower() in ["ogg"]:
			var sound = load("res://assets/music/days/" + file) as AudioStream
			if sound:
				days_music.append(sound)

func _on_advanced_day() -> void:
	if Dialogue.day_counter - 1 < days_music.size():
		music_node.stream = days_music[Dialogue.day_counter - 1]
		music_node.play()

func _on_menu_button_pressed() -> void:
	settings_popup.visible = true

func _on_back_button_pressed() -> void:
	settings_popup.visible = false

func _on_exit_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
