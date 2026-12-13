extends TextEdit

@export var chime_player : AudioStreamPlayer
var chime_sounds: Array[AudioStream] = []

@export var points_popup : Control

func _ready() -> void:
	_load_chime_sounds()

func points_popup_fade_out() -> void:
	points_popup.modulate.a = 1.0
	
	var tween := create_tween()
	tween.tween_interval(1)
	tween.tween_property(points_popup, "modulate:a", 0.0, 0.5)
	
	await tween.finished

func _load_chime_sounds():
	var directory = DirAccess.open("res://assets/sfx/chime")
	
	if directory == null:
		push_warning("Chime sound folder not found.")
		return
	
	for file in directory.get_files():
		if file.get_extension().to_lower() not in ["ogg", "wav", "mp3"]:
			continue
		
		var sound = load("res://assets/sfx/chime/" + file) as AudioStream
		if sound:
			chime_sounds.append(sound)

# ON SUBMIT
func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER] and not event.shift_pressed:
			accept_event()
			handle_decree()

func _on_submit_button_pressed() -> void:
	handle_decree()

func handle_decree() -> void:
	if text.strip_edges().is_empty():
		return
	
	chime_player.stream = chime_sounds.pick_random()
	chime_player.play()
	
	var can_advance: bool = Dialogue.handle_decree(text)
	points_popup_fade_out()
	
	if can_advance:
		Dialogue.advance_entry()
	
	clear()
