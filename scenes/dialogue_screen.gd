extends Control

@export var dayText : Label
@export var characterText : Label
@export var dialogueText : Label

@onready var optionButtons : Container = %OptionButtons
@export var okButton : Button
@export var yesButton : Button
@export var maybeButton : Button
@export var noButton : Button

var dialogue : Dictionary

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	Dialogue.advanced_entry.connect(_on_advanced_entry)
	Dialogue.advanced_text.connect(_on_advanced_text)
	
	dayText.text = "Day " + str(Dialogue.day_counter)
	characterText.text = Dialogue.current_character
	dialogueText.text = Dialogue.current_text

func _on_advanced_text() -> void:
	if Dialogue.current_entry_type == "wish" && Dialogue.is_last_text:
		optionButtons.visible = true
		okButton.visible = false
	else:
		optionButtons.visible = false
		okButton.visible = true
	
	dialogueText.text = Dialogue.current_text

func _on_advanced_entry() -> void:
	characterText.text = Dialogue.current_character
	dialogueText.text = Dialogue.current_text

func _on_advanced_day() -> void:
	dayText.text = "Day " + str(Dialogue.day_counter)
	_on_advanced_entry()

func _on_yes_button_pressed() -> void:
	Dialogue.add_tag(Dialogue.Score.POSITIVE)
	Dialogue.advance_entry()
	
func _on_maybe_button_pressed() -> void:
	Dialogue.add_tag(Dialogue.Score.NEUTRAL)
	Dialogue.advance_entry()

func _on_no_button_pressed() -> void:
	Dialogue.add_tag(Dialogue.Score.NEGATIVE)
	Dialogue.advance_entry()
	
func _on_ok_button_pressed() -> void:
	Dialogue.advance_text()
