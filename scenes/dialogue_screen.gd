extends Control

@export var dayText : Label
@export var characterText : Label
@export var dialogueText : Label

@export var yesButton : Button
@export var maybeButton : Button
@export var noButton : Button

var dialogue : Dictionary

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	Dialogue.advanced_wish.connect(_on_advanced_wish)
	
	dayText.text = "Day " + str(Dialogue.day_counter + 1)
	characterText.text = Dialogue.current_character
	dialogueText.text = Dialogue.current_dialogue

func _on_advanced_wish() -> void:
	characterText.text = Dialogue.current_character
	dialogueText.text = Dialogue.current_dialogue

func _on_advanced_day() -> void:
	dayText.text = "Day " + str(Dialogue.day_counter + 1)
	_on_advanced_wish()

func _on_yes_button_pressed() -> void:
	Dialogue.add_tag(Dialogue.Score.POSITIVE)
	Dialogue.advance_wish()
	
func _on_maybe_button_pressed() -> void:
	Dialogue.add_tag(Dialogue.Score.NEUTRAL)
	Dialogue.advance_wish()

func _on_no_button_pressed() -> void:
	Dialogue.add_tag(Dialogue.Score.NEGATIVE)
	Dialogue.advance_wish()
	
