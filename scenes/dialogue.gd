extends Node

signal advanced_day()
signal advanced_wish()

var days: Array[Dictionary] = []
var day_counter := 0
var current_day : Dictionary
var wish_counter := 0
var current_wish : Dictionary
var current_character := "Bathala"
var variant : Dictionary
var current_dialogue : String

func _ready() -> void:
	for i in range(1, 6):
		days.append(_load_dialogue_day(i))
	current_day = days[0]
	current_wish = current_day["wishes"][0]
	current_character = current_wish["character"]
	current_dialogue = current_wish["variants"][0]["dialogues"]

func advance_day() -> void:
	if day_counter >= 5:
		push_warning("Maximum day reached")
		return
	day_counter += 1
	current_day = days[day_counter]
	wish_counter = 0
	update_wish()
	advanced_day.emit()

func advance_wish() -> void:
	if (wish_counter + 1) > current_day["wishes"].size() - 1:
		advance_day()
		return
	wish_counter += 1
	update_wish()
	advanced_wish.emit()

func update_wish() -> void:
	current_wish = current_day["wishes"][wish_counter]
	current_character = current_wish["character"]
	current_dialogue = current_wish["variants"][0]["dialogues"]

func _load_dialogue_day(num: int) -> Dictionary:
	var path = "res://data/day" + str(num) + ".json"
	if not FileAccess.file_exists(path):
		push_error("File does not exist: " + path)
		return {}

	var json_text := FileAccess.get_file_as_string(path)
	if json_text.is_empty():
		push_error("Failed to read file: " + path)
		return {}

	var parsed: Variant = JSON.parse_string(json_text)
	if not parsed is Dictionary:
		push_error("Expected root JSON object in: " + path)
		return {}

	return parsed
