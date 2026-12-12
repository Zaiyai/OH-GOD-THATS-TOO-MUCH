extends Node2D

@export var music_node : AudioStreamPlayer

var days_music : Array[AudioStream] = [] 

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	_load_days_music()
	_on_advanced_day() # play first day music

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
	music_node.stream = days_music[Dialogue.day_counter]
	music_node.play()
