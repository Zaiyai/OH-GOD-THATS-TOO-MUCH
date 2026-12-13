extends Node

enum Score { POSITIVE, NEGATIVE, NEUTRAL }

# Escalation words are grouped by intensity. The highest tier found in a decree
# becomes the Exaggeration base (1-11).
const EXAGGERATION_TIERS := {
	1: ["small", "little", "simple", "some", "few", "single", "plain", "modest", "ordinary", "enough", "a bit"],
	2: ["more", "extra", "better", "nice", "fresh", "plenty", "comfortable", "steady", "warm", "helpful"],
	3: ["big", "large", "great", "strong", "bright", "rich", "happy", "peaceful", "safe", "kind"],
	4: ["huge", "massive", "enormous", "loud", "golden", "abundant", "bountiful", "beautiful", "perfect", "special"],
	5: ["giant", "mountain", "storm", "flood", "legendary", "spectacular", "incredible", "amazing", "wonderful", "powerful"],
	6: ["miraculous", "divine", "magical", "supernatural", "celestial", "cosmic", "blessed", "holy", "sacred"],
	7: ["infinite", "eternal", "unlimited", "endless", "immortal", "godly", "omnipotent", "all-powerful", "almighty"],
	8: ["universe", "multiverse", "reality", "dimension", "time", "space", "existence", "creation"],
	9: ["explode", "nuclear", "apocalypse", "apocalyptic", "annihilate", "obliterate", "destroy", "erase", "rewrite"],
	10: ["god", "deity", "transcend", "ascend", "ascension", "divinity", "singularity", "big bang"],
	11: ["everything", "everyone", "all of creation", "fundamental laws", "laws of reality", "end of the world", "end of existence"],
}

# The formula's /100 leaves a fractional value, so points are scaled back up
# to a usable integer range (roughly 0-44).
const BLESSINGS_POINT_SCALE := 100.0

signal advanced_day()
signal advanced_entry()
signal advanced_text()
signal blessings_awarded(points: int)

var tags: Array[String] = []
var word_fatigue: Dictionary = {}
var total_blessings := 0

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
	for i in range(8):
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

func handle_decree(decree: String) -> int:
	var evaluation := evaluate_decree(decree)
	add_tag(evaluation["score"])
	_record_word_usage(evaluation["power_words"])
	
	total_blessings += int(evaluation["points"])
	blessings_awarded.emit(int(evaluation["points"]))
	return int(evaluation["points"])

func evaluate_decree(decree: String) -> Dictionary:
	var normalized := _normalize_text(decree)
	var domain_keywords: Array = current_variant.get("domain_keywords", [])
	var negative_triggers: Array = current_variant.get("negative_triggers", [])
	
	var domain_hits := _count_keyword_matches(normalized, domain_keywords)
	var negative_hits := _count_keyword_matches(normalized, negative_triggers)
	
	var exaggeration := _find_exaggeration(normalized)
	var base_exaggeration: int = exaggeration["tier"]
	var creativity := _calculate_creativity(exaggeration["words"])
	var relevance: float = clampf((float(domain_hits) - float(negative_hits) * 2.0) / 3.0, 0.0, 1.0)
	
	var points := int(round(
		float(base_exaggeration) * (1.0 + creativity) * (1.0 + relevance)
		/ 100.0 * BLESSINGS_POINT_SCALE
	))
	
	var score := Score.NEUTRAL
	if negative_hits > 0:
		score = Score.NEGATIVE
	elif domain_hits > 0:
		score = Score.POSITIVE
	
	return {
		"points": max(0, points),
		"exaggeration": base_exaggeration,
		"creativity": creativity,
		"relevance": relevance,
		"domain_hits": domain_hits,
		"negative_hits": negative_hits,
		"power_words": exaggeration["words"],
		"score": score,
	}

func _normalize_text(value: String) -> String:
	var regex := RegEx.new()
	regex.compile("[^a-z0-9]+")
	var normalized := regex.sub(value.to_lower(), " ", true)
	return " " + normalized.strip_edges() + " "

func _keyword_in_text(normalized_text: String, keyword: String) -> bool:
	var tokens := normalized_text.strip_edges().split(" ", false)
	var keyword_tokens := _normalize_text(keyword).strip_edges().split(" ", false)
	if keyword_tokens.is_empty() or keyword_tokens.size() > tokens.size():
		return false
	
	for start in range(tokens.size() - keyword_tokens.size() + 1):
		var matched := true
		for offset in range(keyword_tokens.size()):
			if not _tokens_match(tokens[start + offset], keyword_tokens[offset]):
				matched = false
				break
		if matched:
			return true
	
	return false

func _tokens_match(token: String, keyword: String) -> bool:
	if token == keyword:
		return true
	
	var token_stem := _stem_token(token)
	var keyword_stem := _stem_token(keyword)
	if token_stem == keyword_stem:
		return true
	
	# Handles silent-e forms: bake/baking, explode/explodes, care/cared.
	if token_stem + "e" == keyword_stem or keyword_stem + "e" == token_stem:
		return true
	
	# Handles doubled consonants: run/running, stop/stopped.
	var token_single := _undouble_final(token_stem)
	var keyword_single := _undouble_final(keyword_stem)
	if token_single == keyword_single:
		return true
	if token_single + "e" == keyword_single or keyword_single + "e" == token_single:
		return true
	
	return false

func _stem_token(token: String) -> String:
	for suffix in ["ing", "ed", "es", "s"]:
		if token.length() > suffix.length() + 2 and token.ends_with(suffix):
			return token.substr(0, token.length() - suffix.length())
	return token

func _undouble_final(token: String) -> String:
	if token.length() > 3:
		var last := token.substr(token.length() - 1)
		var second_last := token.substr(token.length() - 2, 1)
		if last == second_last and not last in ["a", "e", "i", "o", "u"]:
			return token.substr(0, token.length() - 1)
	return token

func _count_keyword_matches(normalized_text: String, keywords: Array) -> int:
	var count := 0
	for keyword in keywords:
		if _keyword_in_text(normalized_text, str(keyword)):
			count += 1
	return count

func _find_exaggeration(normalized_text: String) -> Dictionary:
	var highest_tier: int = 1
	var words: Array = []
	var seen := {}
	
	for tier in EXAGGERATION_TIERS:
		for keyword in EXAGGERATION_TIERS[tier]:
			if not _keyword_in_text(normalized_text, keyword):
				continue
			highest_tier = maxi(highest_tier, int(tier))
			if tier >= 2 and not seen.has(keyword):
				seen[keyword] = true
				words.append(keyword)
	
	return {"tier": highest_tier, "words": words}

func _calculate_creativity(words: Array) -> float:
	if words.is_empty():
		return 0.0
	
	var novelty := 0.0
	for word in words:
		var previous_uses := int(word_fatigue.get(word, 0))
		novelty += 1.0 / float(previous_uses + 1)
	
	return clampf(novelty / float(words.size()), 0.0, 1.0)

func _record_word_usage(words: Array) -> void:
	for word in words:
		word_fatigue[word] = int(word_fatigue.get(word, 0)) + 1

func advance_day() -> void:
	if day_counter >= 7:
		push_warning("Maximum day reached")
		return
	day_counter += 1
	current_day = days[day_counter]
	entry_counter = 0
	text_counter = 0
	word_fatigue.clear()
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
