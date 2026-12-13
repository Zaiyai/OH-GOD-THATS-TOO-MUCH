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

const STARTING_FAITH := 55
const STARTING_STRAIN := 20
const MAX_METER := 100
const MAX_DAY := 7

signal advanced_day()
signal advanced_entry()
signal advanced_text()
signal blessings_awarded(points: int)
signal meters_changed(faith: int, strain: int)
signal blessings_changed(current: int, quota: int)
signal game_over_triggered(ending_tag: String)
signal ending_completed(ending_title: String, ending_subtitle: String)

var tags: Array[String] = []
var word_fatigue: Dictionary = {}
var shift_blessings := 0
var total_blessings := 0
var blessings_quota := 0
var quota_warning_active := false
var faith_warning_active := false
var strain_warning_active := false
var faith_hit_today := false
var strain_hit_today := false
var showing_day_end_warning := false

var mortal_faith := STARTING_FAITH
var reality_strain := STARTING_STRAIN
var is_game_over := false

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

var endings_by_node_id : Dictionary = {}
var active_ending: Dictionary = {}

func _ready() -> void:
	for i in range(MAX_DAY + 1):
		days.append(_load_dialogue_day(i))
	_index_endings()
	reset_run()

# Restore every value that should be fresh at the start of a new run.
func reset_run() -> void:
	if showing_day_end_warning:
		current_day["entries"].pop_back()

	mortal_faith = STARTING_FAITH
	reality_strain = STARTING_STRAIN
	shift_blessings = 0
	total_blessings = 0
	blessings_quota = 0
	quota_warning_active = false
	faith_warning_active = false
	strain_warning_active = false
	faith_hit_today = false
	strain_hit_today = false
	showing_day_end_warning = false
	is_game_over = false
	tags.clear()
	word_fatigue.clear()
	active_ending.clear()

	day_counter = 0
	entry_counter = 0
	text_counter = 0
	current_day = days[0]
	blessings_quota = int(current_day.get("blessings_quota", 0))

	current_entry = current_day["entries"][0]
	current_entry_type = str(current_entry["type"])
	current_character = str(current_entry["character"])

	current_variant = current_entry["variants"][0]
	update_character()
	current_dialogue = current_variant["dialogues"]
	current_text = str(current_dialogue[0])
	check_if_last_text()

# Day 7 variants are indexed so a game over can jump straight to its ending.
func _index_endings() -> void:
	endings_by_node_id.clear()
	if days.size() <= MAX_DAY:
		return

	var ending_entries: Array = days[MAX_DAY].get("entries", [])
	for entry in ending_entries:
		for variant in entry.get("variants", []):
			var node_id := str(variant.get("node_id", ""))
			if not node_id.is_empty():
				endings_by_node_id[node_id] = {"entry": entry, "variant": variant}

func has_conditions(variant: Dictionary) -> bool:
	if !variant.has("conditions"): return false
	return !variant["conditions"].is_empty()

func update_character() -> void:
	current_character = str(current_entry["character"])
	current_expression = str(current_variant.get("expression", "idle"))
	
	var portrait: Variant = current_variant.get("portrait")
	current_portrait = str(portrait) if portrait != null else ""

func check_if_last_text() -> void:
	is_last_text = false
	if (text_counter + 1) > current_dialogue.size() - 1:
		is_last_text = true

func apply_variant_tag(variant: Dictionary) -> void:
	_append_tag(str(variant.get("adds_tag", "")))
	if variant.has("priority"):
		_append_tag("PRIMARY_ENDING_AWARDED")
	if variant.has("ending"):
		active_ending = variant

func _append_tag(tag: String) -> void:
	if not tag.is_empty() and not tags.has(tag):
		tags.append(tag)

func handle_decree(decree: String) -> bool:
	var evaluation := evaluate_decree(decree)
	var score: int = int(evaluation["score"])
	var points: int = int(evaluation["points"])
	var power_words: Array = evaluation["power_words"]

	apply_outcome(score, evaluation)
	_record_word_usage(power_words)

	# Blessings are shift-scoped and cannot exceed the current day's quota.
	var awarded_points := mini(points, maxi(blessings_quota - shift_blessings, 0))
	shift_blessings += awarded_points
	total_blessings += awarded_points
	blessings_awarded.emit(awarded_points)
	blessings_changed.emit(shift_blessings, blessings_quota)

	return not _check_fail_states()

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

# Apply the authored outcome for the selected score, then let the exaggeration
# tier push the Reality Strain meter in the direction the design describes.
func apply_outcome(score: int, evaluation: Dictionary) -> void:
	if not current_variant.has("outcomes"):
		return

	var outcomes: Dictionary = current_variant["outcomes"]
	var outcome_variant: Variant = outcomes.get(_score_key(score))
	if outcome_variant == null:
		outcome_variant = outcomes.get("neutral")
	if not outcome_variant is Dictionary:
		return

	var outcome: Dictionary = outcome_variant
	var faith_delta := float(outcome.get("faith_delta", 0))
	var strain_delta := float(outcome.get("strain_delta", 0))
	var exaggeration := int(evaluation.get("exaggeration", 1))

	if exaggeration >= 7:
		strain_delta += float(exaggeration - 6) * 3.0
	elif exaggeration <= 4:
		strain_delta -= float(5 - exaggeration) * 2.0

	mortal_faith = clampi(roundi(float(mortal_faith) + faith_delta), 0, MAX_METER)
	reality_strain = clampi(roundi(float(reality_strain) + strain_delta), 0, MAX_METER)

	current_expression = str(outcome.get("expression", current_expression))
	_append_tag(str(outcome.get("adds_tag", "")))

	meters_changed.emit(mortal_faith, reality_strain)

func _score_key(score: int) -> String:
	match score:
		Score.POSITIVE:
			return "positive"
		Score.NEGATIVE:
			return "negative"
		_:
			return "neutral"

func _check_fail_states() -> bool:
	if tags.has("TERESA_W1_NEG") and tags.has("TERESA_W2_NEG") and tags.has("TERESA_W3_NEG"):
		_trigger_game_over("TERESA_ALL_NEGATIVE")
		return true

	# Teresa's all-positive run prevents meter-based failure interrupts.
	if tags.has("TERESA_ALL_POSITIVE"):
		return false

	# Fail only when the same meter reaches its limit on consecutive days.
	if reality_strain >= MAX_METER:
		if strain_warning_active:
			_trigger_game_over("STRAIN_MAX")
			return true
		strain_hit_today = true

	if mortal_faith <= 0:
		if faith_warning_active:
			_trigger_game_over("FAITH_ZERO")
			return true
		faith_hit_today = true

	return false

func _trigger_game_over(fail_tag: String) -> void:
	if is_game_over:
		return

	is_game_over = true
	_append_tag(fail_tag)
	_append_tag("GAME_OVER_INTERRUPTED")

	var ending_id := "ENDING_FAIL_FORGOTTEN_GOD"
	if fail_tag == "STRAIN_MAX":
		ending_id = "ENDING_FAIL_REALITY_SHATTERS"
	elif fail_tag == "TERESA_ALL_NEGATIVE":
		ending_id = "ENDING_FAIL_TERESA_VERDICT"

	_start_ending(ending_id)
	game_over_triggered.emit(ending_id)

func _trigger_quota_failure() -> void:
	if is_game_over:
		return

	is_game_over = true
	_start_ending("ENDING_QUOTA_MISSED")
	game_over_triggered.emit("ENDING_QUOTA_MISSED")

# Jump straight into a single forced ending instead of walking through every
# Day 7 entry. The variant is detached from its conditions so it always plays.
func _start_ending(node_id: String) -> void:
	if not endings_by_node_id.has(node_id):
		push_error("Unknown ending: " + node_id)
		return

	var ending_data: Dictionary = endings_by_node_id[node_id]
	var source_entry: Dictionary = ending_data["entry"]
	var source_variant: Dictionary = ending_data["variant"]

	var forced_variant: Dictionary = source_variant.duplicate(true)
	forced_variant["conditions"] = {}

	var ending_entry := {
		"type": "message",
		"character": str(source_entry.get("character", "Bathala")),
		"variants": [forced_variant],
	}

	day_counter = MAX_DAY
	entry_counter = 0
	text_counter = 0
	word_fatigue.clear()
	blessings_quota = 0
	current_day = {"day": MAX_DAY, "entries": [ending_entry]}

	update_entry()
	advanced_entry.emit()

func _complete_ending() -> void:
	if active_ending.is_empty():
		return
	ending_completed.emit(
		str(active_ending.get("ending", "")),
		str(active_ending.get("ending_subtitle", ""))
	)
	active_ending.clear()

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
	if is_game_over:
		if day_counter == MAX_DAY:
			_complete_ending()
		return

	if day_counter >= MAX_DAY:
		_complete_ending()
		return

	if showing_day_end_warning:
		current_day["entries"].pop_back()
		showing_day_end_warning = false
	elif _process_day_end():
		return

	shift_blessings = 0
	day_counter += 1
	current_day = days[day_counter]
	entry_counter = 0
	text_counter = 0
	word_fatigue.clear()
	faith_hit_today = false
	strain_hit_today = false
	blessings_quota = int(current_day.get("blessings_quota", 0))
	update_entry()
	blessings_changed.emit(shift_blessings, blessings_quota)
	advanced_day.emit()

func _process_day_end() -> bool:
	var warning_dialogues: Array[String] = []

	if not _shift_quota_met():
		if quota_warning_active:
			_trigger_quota_failure()
			return true
		quota_warning_active = true
		_append_failure_warning(warning_dialogues, "QUOTA")
	else:
		quota_warning_active = false

	if tags.has("TERESA_ALL_POSITIVE"):
		faith_warning_active = false
		strain_warning_active = false
	else:
		if faith_hit_today:
			faith_warning_active = true
			_append_failure_warning(warning_dialogues, "FAITH")
		else:
			faith_warning_active = false

		if strain_hit_today:
			strain_warning_active = true
			_append_failure_warning(warning_dialogues, "STRAIN")
		else:
			strain_warning_active = false

	if day_counter == MAX_DAY - 1 and _shift_quota_met():
		_append_tag("BLESSINGS_QUOTA_MET")

	if not warning_dialogues.is_empty():
		_show_day_end_warnings(warning_dialogues)
		return true

	return false

func _append_failure_warning(dialogues: Array[String], warning_type: String) -> void:
	var failure_warnings: Dictionary = days[MAX_DAY].get("failure_warnings", {})
	var warning_lines: Variant = failure_warnings.get(warning_type)
	if not warning_lines is Array:
		push_error("Missing failure warning lines for " + warning_type)
		return

	for line in warning_lines:
		dialogues.append(str(line))

func _show_day_end_warnings(dialogues: Array[String]) -> void:
	var warning_entry := {
		"type": "message",
		"character": "Bathala",
		"variants": [{
			"expression": "negative",
			"portrait": "bathala 2.png",
			"dialogues": dialogues,
		}],
	}
	current_day["entries"].append(warning_entry)
	entry_counter = current_day["entries"].size() - 1
	text_counter = 0
	showing_day_end_warning = true
	update_entry()
	advanced_entry.emit()

func _shift_quota_met() -> bool:
	return shift_blessings >= blessings_quota

func advance_entry() -> void:
	if day_counter == MAX_DAY and entry_counter >= current_day["entries"].size() - 1:
		_complete_ending()
		return
	if (entry_counter + 1) > current_day["entries"].size() - 1:
		advance_day()
		return
	entry_counter += 1
	text_counter = 0
	update_entry()
	advanced_entry.emit()

func advance_text() -> void:
	if (text_counter + 1) > current_dialogue.size() - 1:
		advance_entry()
		return
	text_counter += 1
	current_text = current_dialogue[text_counter]
	check_if_last_text()
	advanced_text.emit()

func update_entry() -> void:
	current_entry = current_day["entries"][entry_counter]
	current_entry_type = str(current_entry["type"])
	current_character = str(current_entry["character"])
	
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
