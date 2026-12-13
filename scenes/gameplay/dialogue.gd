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
var current_expression := "idle"
var current_portrait := ""
var current_variant : Dictionary

var current_dialogue : Array

var text_counter := 0
var current_text : String

var is_last_text : bool

func _ready() -> void:
	for i in range(7):
		days.append(_load_dialogue_day(i))
	current_day = days[0]
	current_entry = current_day["entries"][0]
	current_entry_type = current_entry["type"]
	current_character = current_entry["character"]
	
	current_variant = current_entry["variants"][0]
	update_character()
	current_dialogue = current_variant["dialogues"]
	current_text = current_dialogue[0]

func has_conditions(variant: Dictionary) -> bool:
	return !variant["conditions"].is_empty()

func update_character() -> void:
	current_character = str(current_entry["character"])
	current_expression = str(current_variant.get("expression", "idle"))
	
	var portrait: Variant = current_variant.get("portrait")
	current_portrait = str(portrait) if portrait != null else ""

func check_if_last_text() -> void:
	is_last_text = false
	if (text_counter + 1) > current_variant["dialogues"].size() - 1:
		is_last_text = true

func apply_variant_tag(variant: Dictionary) -> void:
	if variant.has("adds_tag"):
		var tag = variant["adds_tag"]
		if not tags.has(tag):
			tags.append(tag)

func advance_day() -> void:
	if day_counter >= 6:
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
		var passes = false
		if has_variant:
			break
		
		if has_conditions(variant):
			var conditions = variant["conditions"]
			var excluded = false
			
			if conditions.has("excludes"): # if has exlude tag, move on to next variant
				for requirement in conditions["excludes"]:
					if requirement in tags:
						excluded = true
						break
						
			if excluded:
				continue # move on to next variant	
			
			# if only has excluded condition
			if not conditions.has("requires_any") and not conditions.has("requires_all"):
				passes = true
			
			if conditions.has("requires_any"): 
				for requirement in conditions["requires_any"]:
					if requirement in tags:
						passes = true
						break
						
			if conditions.has("requires_all"):
				passes = false
				if conditions["requires_all"].all(func(item): return tags.has(item)):
					passes = true
			
			if passes:
				current_variant = variant
				has_variant = true
				break
		
		else: # If no condition
			current_variant = variant
			has_variant = true
			passes = true
			break
	
	if has_variant:
		update_character()
		apply_variant_tag(current_variant)
		current_dialogue = current_variant["dialogues"]
		current_text = current_dialogue[0]
		check_if_last_text()
	else:
		if entry_counter + 1 < current_day["entries"].size():
			entry_counter += 1
			text_counter = 0
			update_entry()
		else:
			advance_day()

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
