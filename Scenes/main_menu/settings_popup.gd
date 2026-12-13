extends Control

@export var gameplay_button : Button
@export var display_button : Button
@export var credits_button : Button

@export var gameplay_page : Control
@export var display_page : Control
@export var credits_page : Control

@export var voice_slider : HSlider
@export var sfx_slider : HSlider
@export var bg_slider : HSlider

@export var voice_mute : CheckButton
@export var sfx_mute : CheckButton
@export var bg_mute : CheckButton

@onready var sfx_bus = AudioServer.get_bus_index("SFX")
@onready var bg_bus = AudioServer.get_bus_index("Music")
@onready var voice_bus = AudioServer.get_bus_index("Voice")

func _ready() -> void:
	AudioServer.set_bus_volume_db(bg_bus, linear_to_db(bg_slider.value))
	AudioServer.set_bus_volume_db(voice_bus, linear_to_db(voice_slider.value))
	AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(sfx_slider.value))

func _on_display_btn_pressed() -> void:
	gameplay_button.button_pressed = false
	display_button.button_pressed = true
	credits_button.button_pressed = false
	
	gameplay_page.visible = false
	display_page.visible = true
	credits_page.visible = false

func _on_gameplay_btn_pressed() -> void:
	gameplay_button.button_pressed = true
	display_button.button_pressed = false
	credits_button.button_pressed = false
	
	gameplay_page.visible = true
	display_page.visible = false
	credits_page.visible = false

func _on_credits_btn_pressed() -> void:
	gameplay_button.button_pressed = false
	display_button.button_pressed = false
	credits_button.button_pressed = true
	
	gameplay_page.visible = false
	display_page.visible = false
	credits_page.visible = true

var old_bg_slider_value = 100
var old_sfx_slider_value = 100
var old_voice_slider_value = 100

func _on_bg_mute_pressed() -> void:
	if bg_mute.button_pressed:
		bg_slider.value = 0
	else:
		bg_slider.value = old_bg_slider_value

func _on_sfx_mute_pressed() -> void:
	if sfx_mute.button_pressed:
		sfx_slider.value = 0
	else:
		sfx_slider.value = old_sfx_slider_value

func _on_voice_mute_pressed() -> void:
	if voice_mute.button_pressed:
		voice_slider.value = 0
	else:
		voice_slider.value = old_voice_slider_value

func _on_bg_slider_value_changed(value: float) -> void:
	if !bg_mute.button_pressed:
		old_bg_slider_value = bg_slider.value
	AudioServer.set_bus_volume_db(bg_bus, linear_to_db(bg_slider.value))

func _on_sfxslider_value_changed(value: float) -> void:
	if !sfx_mute.button_pressed:
		old_sfx_slider_value = sfx_slider.value
	AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(sfx_slider.value))

func _on_voice_slider_value_changed(value: float) -> void:
	if !voice_mute.button_pressed:
		old_voice_slider_value = voice_slider.value
	AudioServer.set_bus_volume_db(voice_bus, linear_to_db(voice_slider.value))
