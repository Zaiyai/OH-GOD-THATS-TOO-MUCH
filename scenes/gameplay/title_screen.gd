extends Control

@export var title : Control
@export var subtitle : Control

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	
func _on_advanced_day() -> void:
	title.text = "Day " + str(Dialogue.day_counter)
	subtitle.text = ""
	
	if Dialogue.day_counter == 7:
		subtitle.text = "Judgement Day"

func show_ending(ending_title: String, ending_subtitle: String) -> void:
	title.text = ending_title
	subtitle.text = ending_subtitle
