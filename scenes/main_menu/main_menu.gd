extends CanvasLayer

@export var menu_overlay : Control
@export var back_button_container : Control
@export var buttons_container : Control
@export var buttons : Control

func _ready() -> void:
	for button in buttons.get_children():
		if button.is_in_group("menu_buttons"):
			button.pressed.connect(_on_menu_button_pressed)

func _on_menu_button_pressed() -> void:
	menu_overlay.visible = true
	back_button_container.visible = true
	buttons_container.visible = false

func _on_back_button_pressed() -> void:
	menu_overlay.visible = false
	back_button_container.visible = false
	buttons_container.visible = true

func _on_settings_btn_pressed() -> void:
	pass

func _on_start_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/gameplay/gameplay.tscn")
