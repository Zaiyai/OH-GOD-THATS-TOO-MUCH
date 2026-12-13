extends CanvasLayer

const PORTRAIT_DIRECTORY := "res://assets/images/characters/"
const BLESSINGS_FLASH_COLOR := Color("#99fe8e")
const METER_RED_COLOR := Color("#a6291f")
const BLESSINGS_FLASH_DURATION := 1.0
const BLESSINGS_FADE_DURATION := 0.5

@export var dialogue_screen : Control
@export var title_screen : Control

@export var dayText : Label
@export var characterContainer : Control
@export var characterTexture : TextureRect
@export var pointsText : Label
@export var faithText : Label
@export var strainText : Label

var on_title_screen = false
var on_ending_title_screen = false
var last_displayed_character := ""
var portrait_cache : Dictionary = {}
var blessings_base_modulate := Color.WHITE
var faith_base_modulate := Color.WHITE
var strain_base_modulate := Color.WHITE
var last_faith := 0
var last_strain := 0
var blessings_tween: Tween
var faith_tween: Tween
var strain_tween: Tween
var character_transition_tween: Tween

func _ready() -> void:
	Dialogue.advanced_day.connect(_on_advanced_day)
	Dialogue.advanced_entry.connect(_on_advanced_entry)
	Dialogue.blessings_awarded.connect(_on_blessings_awarded)
	Dialogue.blessings_changed.connect(_on_blessings_changed)
	Dialogue.meters_changed.connect(_on_meters_changed)
	Dialogue.game_over_triggered.connect(_on_game_over_triggered)
	Dialogue.ending_completed.connect(_on_ending_completed)
	
	last_displayed_character = Dialogue.current_character
	if pointsText != null:
		blessings_base_modulate = pointsText.modulate
		_update_blessings_display(Dialogue.shift_blessings, Dialogue.blessings_quota)
	if faithText != null:
		faith_base_modulate = faithText.modulate
	if strainText != null:
		strain_base_modulate = strainText.modulate
	last_faith = Dialogue.mortal_faith
	last_strain = Dialogue.reality_strain
	
	_apply_meters(Dialogue.mortal_faith, Dialogue.reality_strain)
	update_character()
	
func _on_advanced_day() -> void:
	dayText.text = "Day " + str(Dialogue.day_counter)
	on_title_screen = true
	on_ending_title_screen = false
	dialogue_screen.visible = false
	title_screen.visible = true
	update_character()

func _on_advanced_entry() -> void:
	if Dialogue.current_character == last_displayed_character:
		update_character()
		return

	_animate_if_speaker_changed(true)

func _on_game_over_triggered(_ending_tag: String) -> void:
	on_title_screen = false
	on_ending_title_screen = false
	title_screen.visible = false
	dialogue_screen.visible = true
	dayText.text = "Day " + str(Dialogue.day_counter)

func _on_ending_completed(ending_title: String, ending_subtitle: String) -> void:
	on_title_screen = true
	on_ending_title_screen = true
	dialogue_screen.visible = false
	title_screen.visible = true
	title_screen.show_ending(ending_title, ending_subtitle)
	update_character()

func _on_blessings_changed(current: int, quota: int) -> void:
	_update_blessings_display(current, quota)

func _update_blessings_display(current: int, quota: int) -> void:
	if pointsText == null:
		return
	
	pointsText.text = str(current) + "/" + str(quota)

func _on_blessings_awarded(_points: int) -> void:
	_flash_blessings()

func _flash_blessings() -> void:
	if pointsText == null:
		return

	if blessings_tween != null:
		blessings_tween.kill()

	pointsText.modulate = BLESSINGS_FLASH_COLOR
	blessings_tween = create_tween()
	blessings_tween.tween_interval(BLESSINGS_FLASH_DURATION)
	blessings_tween.tween_property(pointsText, "modulate", blessings_base_modulate, BLESSINGS_FADE_DURATION)

func _on_meters_changed(faith: int, strain: int) -> void:
	_apply_meters(faith, strain)
	if faith != last_faith:
		var faith_color := BLESSINGS_FLASH_COLOR if faith > last_faith else METER_RED_COLOR
		faith_tween = _flash_label(faithText, faith_base_modulate, faith_tween, faith_color)
	if strain != last_strain:
		var strain_color := METER_RED_COLOR if strain > last_strain else BLESSINGS_FLASH_COLOR
		strain_tween = _flash_label(strainText, strain_base_modulate, strain_tween, strain_color)
	last_faith = faith
	last_strain = strain

func _flash_label(label: Label, base_modulate: Color, current_tween: Tween, flash_color: Color) -> Tween:
	if label == null:
		return current_tween

	if current_tween != null:
		current_tween.kill()

	label.modulate = flash_color
	var tween := create_tween()
	tween.tween_interval(BLESSINGS_FLASH_DURATION)
	tween.tween_property(label, "modulate", base_modulate, BLESSINGS_FADE_DURATION)
	return tween

func _apply_meters(faith: int, strain: int) -> void:
	if faithText != null:
		faithText.text = str(faith) + "%"
	if strainText != null:
		strainText.text = str(strain) + "%"

func update_character() -> void:
	if characterTexture == null:
		push_warning("Character texture is not assigned.")
		return
	
	var texture := _load_portrait(Dialogue.current_portrait)
	characterTexture.texture = texture
	characterTexture.visible = texture != null and not on_title_screen

func _animate_if_speaker_changed(animate_exit: bool = false) -> void:
	if Dialogue.current_character == last_displayed_character:
		return
	if on_title_screen or not dialogue_screen.is_visible_in_tree():
		update_character()
		return

	last_displayed_character = Dialogue.current_character
	if characterContainer == null:
		push_warning("Character container is not assigned.")
		return

	dialogue_screen.call("begin_character_entrance")
	_transition_character(animate_exit)

func _transition_character(animate_exit: bool) -> void:
	var target_x := characterContainer.position.x
	var travel_distance := characterContainer.size.x + 16.0

	if animate_exit and characterTexture != null and characterTexture.visible:
		var exit_x := target_x - travel_distance
		await _tween_character_to_x(exit_x)

	update_character()
	characterContainer.position.x = target_x - travel_distance
	await _tween_character_to_x(target_x)
	dialogue_screen.call("finish_character_entrance")

func _tween_character_to_x(target_x: float) -> void:
	character_transition_tween = create_tween()
	character_transition_tween.tween_property(
		characterContainer,
		"position:x",
		target_x,
		randf_range(1.0, 3.0)
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await character_transition_tween.finished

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
				if on_ending_title_screen:
					get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
					return

				on_title_screen = false
				dialogue_screen.visible = true
				title_screen.visible = false
				update_character()
				_animate_if_speaker_changed()
