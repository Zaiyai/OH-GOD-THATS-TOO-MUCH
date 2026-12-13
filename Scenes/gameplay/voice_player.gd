extends AudioStreamPlayer

const VOICE_ROOT := "res://assets/voices/"
const VOICE_MAP_PATH := "res://data/voice_lines.json"

var voice_lines: Dictionary = {}
var current_voice_key: String = ""

@onready var dialogue_screen := get_parent() as CanvasItem

func _ready() -> void:
	bus = "Voice"
	_load_voice_lines()

	Dialogue.advanced_text.connect(_refresh_current_line)
	Dialogue.advanced_entry.connect(_refresh_current_line)
	Dialogue.advanced_day.connect(_on_advanced_day)
	Dialogue.game_over_triggered.connect(_on_game_over)

	if dialogue_screen != null:
		dialogue_screen.visibility_changed.connect(_refresh_current_line)

	_refresh_current_line()

func _load_voice_lines() -> void:
	if not FileAccess.file_exists(VOICE_MAP_PATH):
		push_warning("Voice line map not found: " + VOICE_MAP_PATH)
		return

	var json_text := FileAccess.get_file_as_string(VOICE_MAP_PATH)
	var parsed: Variant = JSON.parse_string(json_text)
	if parsed is Dictionary:
		voice_lines = parsed
	else:
		push_warning("Voice line map is not valid JSON: " + VOICE_MAP_PATH)

# The dialogue screen is hidden behind the day title card for a moment, so wait
# until the line is actually on screen before starting its recording.
func _refresh_current_line() -> void:
	if Dialogue.is_game_over:
		_stop_voice()
		return
	if dialogue_screen != null and not dialogue_screen.is_visible_in_tree():
		return

	_play_current_line()

# Play the recording that belongs to the line currently on screen. Missing
# recordings are skipped so the dialogue still works for unvoiced characters.
func _play_current_line() -> void:
	var node_id := str(Dialogue.current_variant.get("node_id", ""))
	var lines: Array = voice_lines.get(node_id, [])
	var line_index: int = Dialogue.text_counter

	var voice_name := ""
	if line_index >= 0 and line_index < lines.size():
		voice_name = str(lines[line_index])

	if voice_name.is_empty():
		_stop_voice()
		return

	# Some recordings cover more than one displayed line, so keep playing when
	# the same recording backs the next line of the same entry.
	var voice_key := node_id + "|" + voice_name
	if voice_key == current_voice_key:
		return

	var path := VOICE_ROOT + Dialogue.current_character + "/" + voice_name + ".ogg"
	if not ResourceLoader.exists(path):
		_stop_voice()
		return

	var audio := load(path) as AudioStream
	if audio == null:
		_stop_voice()
		return

	stream = audio
	current_voice_key = voice_key
	play()

func _on_advanced_day() -> void:
	_stop_voice()

func _on_game_over(_ending_tag: String) -> void:
	_stop_voice()

func _stop_voice() -> void:
	stop()
	stream = null
	current_voice_key = ""
