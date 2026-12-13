extends CanvasLayer

const PORTRAIT_DIRECTORY := "res://assets/images/characters/"

@export var dialogue_screen : Control
@export var title_screen : Control

@export var dayText : Label
@export var characterTexture : TextureRect
@export var pointsText : Label

var on_title_screen = false
var portrait_cache : Dictionary = {}

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	Dialogue.advanced_entry.connect(_on_advanced_entry)
	Dialogue.blessings_awarded.connect(_on_blessings_awarded)
	dayText.text = "Day " + str(Dialogue.day_counter)
	if pointsText != null:
		pointsText.visible = false
	update_character()
	
func _on_advanced_day() -> void:
	dayText.text = "Day " + str(Dialogue.day_counter)
	on_title_screen = true
	dialogue_screen.visible = false
	title_screen.visible = true
	characterTexture.visible = false
	update_character()

func _on_advanced_entry() -> void:
	update_character()

func _on_blessings_awarded(points: int) -> void:
	if pointsText == null:
		push_warning("Points label is not assigned.")
		return
	
	pointsText.text = "+ " + str(points)
	pointsText.visible = true

func update_character() -> void:
	if characterTexture == null:
		push_warning("Character texture is not assigned.")
		return
	
	var texture := _load_portrait(Dialogue.current_portrait)
	characterTexture.texture = texture
	characterTexture.visible = texture != null and not on_title_screen

func _load_portrait(portrait: String) -> Texture2D:
	if portrait.is_empty():
		return null
	
	if portrait_cache.has(portrait):
		return portrait_cache[portrait] as Texture2D
	
	var path := PORTRAIT_DIRECTORY + portrait
	if not ResourceLoader.exists(path):
		push_warning("Portrait not found: " + path)
		portrait_cache[portrait] = null
		return null
	
	var texture := load(path) as Texture2D
	portrait_cache[portrait] = texture
	return texture

func _on_title_screen_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if on_title_screen:
				on_title_screen = false
				dialogue_screen.visible = true
				title_screen.visible = false
				update_character()
				characterTexture.visible = true
