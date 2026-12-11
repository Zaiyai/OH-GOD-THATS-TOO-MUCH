extends Control

@export var dayText : Label
@export var characterText : Label
@export var dialogueText : Label

@onready var optionButtons : Container = %OptionButtons
@export var okButton : Button

@export var textbox : TextEdit
@export var submitButton : Button

var dialogue : Dictionary

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	Dialogue.advanced_entry.connect(_on_advanced_entry)
	Dialogue.advanced_text.connect(_on_advanced_text)
	
	dayText.text = "Day " + str(Dialogue.day_counter)
	characterText.text = Dialogue.current_character
	dialogueText.text = Dialogue.current_text

func _on_advanced_text() -> void:
	toggle_input_type()
	dialogueText.text = Dialogue.current_text

func _on_advanced_entry() -> void:
	toggle_input_type()
	characterText.text = Dialogue.current_character
	dialogueText.text = Dialogue.current_text

func _on_advanced_day() -> void:
	dayText.text = "Day " + str(Dialogue.day_counter)
	_on_advanced_entry()

func _on_ok_button_pressed() -> void:
	Dialogue.advance_text()

func toggle_input_type() -> void:
	if Dialogue.current_entry_type == "wish" && Dialogue.is_last_text:
		textbox.visible = true
		submitButton.visible = true	
		okButton.visible = false
	else:
		textbox.visible = false
		submitButton.visible = false
		okButton.visible = true
