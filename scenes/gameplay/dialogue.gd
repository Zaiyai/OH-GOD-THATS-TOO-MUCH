extends Node

enum Score { POSITIVE, NEGATIVE, NEUTRAL }

signal advanced_day()
signal advanced_entry()
signal advanced_text()

var tags: Array[String] = []

var days: Array[Dictionary] = []
var day_counter := 0
var current_day : Dictionary

var entry_counter := 0
var current_entry : Dictionary
var current_entry_type : String

var current_character := "Bathala"
var current_variant : Dictionary

var current_dialogue : Array

var text_counter := 0
var current_text : String

var is_last_text : bool

func _ready() -> void:
	for i in range(1,7):
		days.append(_load_dialogue_day(i))
	current_day = days[0]
	current_entry = current_day["entries"][0]
	current_entry_type = current_entry["type"]
	current_character = current_entry["character"]
	
	current_variant = current_entry["variants"][0]
	current_dialogue = current_variant["dialogues"]
	current_text = current_dialogue[0]

func has_conditions(variant: Dictionary) -> bool:
	return !variant["conditions"].is_empty()

func check_if_last_text() -> void:
	is_last_text = false
	if (text_counter + 1) > current_variant["dialogues"].size() - 1:
		is_last_text = true

func advance_day() -> void:
	if day_counter >= 5:
		push_warning("Maximum day reached")
		return
	day_counter += 1
	current_day = days[day_counter]
	entry_counter = 0
	text_counter = 0
	update_entry()
	advanced_day.emit()

func advance_entry() -> void:
	if (entry_counter + 1) > current_day["entries"].size() - 1:
		advance_day()
		return
	entry_counter += 1
	text_counter = 0
	update_entry()
	advanced_entry.emit()

func advance_text() -> void:
	if (text_counter + 1) > current_variant["dialogues"].size() - 1:
		advance_entry()
		return
	text_counter += 1
	current_text = current_dialogue[text_counter]
	check_if_last_text()
	advanced_text.emit()

func add_tag(score: Score) -> void:
	var outcomes = current_variant["outcomes"]
	match score:
		Score.POSITIVE:
			tags.append(outcomes["positive"]["adds_tag"])
		Score.NEGATIVE:
			tags.append(outcomes["negative"]["adds_tag"])
		Score.NEUTRAL:
			tags.append(outcomes["neutral"]["adds_tag"])
	print("tags: " + str(tags))

func update_entry() -> void:
	current_entry = current_day["entries"][entry_counter]
	current_entry_type = current_entry["type"]
	current_character = current_entry["character"]
	
	# Loop through all variants until one has a met condition
	var has_variant = false
	for variant in current_entry["variants"]:
		if has_variant:
			break
		
		if has_conditions(variant):
			for requirement in variant["conditions"]["requires_any"]:
				if requirement in tags:
					print(str(requirement) + " is in tag")
					current_variant = variant
					has_variant = true # The chosen variant is already picked
					break
		
		else: # If no condition
			current_variant = variant
			break
	
	current_dialogue = current_variant["dialogues"]
	current_text = current_dialogue[0]
	check_if_last_text()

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
