extends Node

enum Score { POSITIVE, NEGATIVE, NEUTRAL }

signal advanced_day()
signal advanced_wish()

var tags: Array[String] = []

var days: Array[Dictionary] = []
var day_counter := 0
var current_day : Dictionary
var wish_counter := 0
var current_wish : Dictionary
var current_character := "Bathala"
var current_variant : Dictionary
var current_dialogue : String

func _ready() -> void:
	for i in range(1, 6):
		days.append(_load_dialogue_day(i))
	current_day = days[0]
	current_wish = current_day["wishes"][0]
	current_character = current_wish["character"]
	current_variant = current_wish["variants"][0]
	current_dialogue = current_variant["dialogues"]

func has_conditions(variant: Dictionary) -> bool:
	return !variant["conditions"].is_empty()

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

func update_wish() -> void:
	current_wish = current_day["wishes"][wish_counter]
	current_character = current_wish["character"]
	
	# Loop through all variants until one has a met condition
	var has_variant = false
	for variant in current_wish["variants"]:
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
