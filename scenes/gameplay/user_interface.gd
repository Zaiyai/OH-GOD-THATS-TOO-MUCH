extends CanvasLayer

@export var dialogue_screen : Control
@export var title_screen : Control

@export var dayText : Label
@export var characterTexture : TextureRect

var on_title_screen = false

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	#dayText.text = "Day " + str(Dialogue.day_counter)
	
func _on_advanced_day() -> void:
	dayText.text = "Day " + str(Dialogue.day_counter)
	on_title_screen = true
	dialogue_screen.visible = false
	title_screen.visible = true

func _on_title_screen_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if on_title_screen:
				on_title_screen = false
				dialogue_screen.visible = true
				title_screen.visible = false
