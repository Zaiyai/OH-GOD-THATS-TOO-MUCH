extends Control

@export var gameplay_button : Button
@export var display_button : Button

@export var gameplay_page : Control
@export var display_page : Control

func _on_display_btn_pressed() -> void:
	gameplay_button.button_pressed = false
	display_button.button_pressed = true
	
	gameplay_page.visible = false
	display_page.visible = true

func _on_gameplay_btn_pressed() -> void:
	gameplay_button.button_pressed = true
	display_button.button_pressed = false
	
	gameplay_page.visible = true
	display_page.visible = false
