extends TextEdit

# ON SUBMIT
func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER] and not event.shift_pressed:
			accept_event()
			handle_decree()

func _on_submit_button_pressed() -> void:
	handle_decree()

func handle_decree() -> void:
	if text.contains("yes"):
		Dialogue.add_tag(Dialogue.Score.POSITIVE)
	elif text.contains("no"):
		Dialogue.add_tag(Dialogue.Score.NEGATIVE)
	else:
		Dialogue.add_tag(Dialogue.Score.NEUTRAL)
	print(text)
	
	Dialogue.advance_entry()
	clear()
