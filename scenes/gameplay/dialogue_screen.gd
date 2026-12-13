extends Control

@export var bottomContainer : Control
@export var characterNameContainer : Control

@export var characterText : Label
@export var dialogueText : Label
@export var spaceHelperText : Label

@export var textbox : TextEdit
@export var submitButton : Button

@onready var dialogueContainer : Control = $DialogueContainer

var dialogue : Dictionary
var character_entrance_active := false

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	Dialogue.advanced_entry.connect(_on_advanced_entry)
	Dialogue.advanced_text.connect(_on_advanced_text)
	Dialogue.game_over_triggered.connect(_on_game_over_triggered)
	
	characterText.text = Dialogue.current_character
	dialogueText.text = Dialogue.current_text

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if character_entrance_active:
		return

	if _settings_popup_is_open():
		return

	if Dialogue.current_entry_type == "wish" and Dialogue.is_last_text:
		return

	if event is InputEventKey and event.keycode == KEY_SPACE:
		if event.pressed and not event.echo:
			Dialogue.advance_text()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			call_deferred("_advance_text_if_available")
	elif event is InputEventScreenTouch and event.pressed:
		call_deferred("_advance_text_if_available")

func _advance_text_if_available() -> void:
	if not is_visible_in_tree() or character_entrance_active or _settings_popup_is_open():
		return

	if Dialogue.current_entry_type == "wish" and Dialogue.is_last_text:
		return

	Dialogue.advance_text()

func _settings_popup_is_open() -> bool:
	var settings_popup := get_node_or_null("../SettingsPopup") as Control
	return settings_popup != null and settings_popup.is_visible_in_tree()

func begin_character_entrance() -> void:
	character_entrance_active = true
	characterNameContainer.visible = false
	dialogueContainer.visible = false
	bottomContainer.visible = false

func finish_character_entrance() -> void:
	character_entrance_active = false
	characterNameContainer.visible = true
	dialogueContainer.visible = true
	toggle_input_type()

func _on_advanced_text() -> void:
	toggle_input_type()
	dialogueText.text = Dialogue.current_text

func _on_advanced_entry() -> void:
	toggle_input_type()
	characterText.text = Dialogue.current_character
	dialogueText.text = Dialogue.current_text

func _on_advanced_day() -> void:
	_on_advanced_entry()

func _on_game_over_triggered(_ending_tag: String) -> void:
	characterText.text = Dialogue.current_character
	dialogueText.text = Dialogue.current_text
	textbox.visible = false
	submitButton.visible = false
	spaceHelperText.visible = true
	bottomContainer.visible = false

func toggle_input_type() -> void:
	if Dialogue.current_entry_type == "wish" && Dialogue.is_last_text:
		textbox.visible = true
		submitButton.visible = true
		spaceHelperText.visible = false
		bottomContainer.visible = true
	else:
		textbox.visible = false
		submitButton.visible = false
		spaceHelperText.visible = true
		bottomContainer.visible = false
