extends CanvasLayer

@export var settings_popup : Control
@export var back_button : Control
@export var buttons_container : Control

func _on_back_button_pressed() -> void:
	settings_popup.visible = false
	buttons_container.visible = true

func _on_start_btn_pressed() -> void:
	Dialogue.reset_run()
	get_tree().change_scene_to_file("res://Scenes/gameplay/gameplay.tscn")

func _on_new_game_btn_pressed() -> void:
	_on_start_btn_pressed()

func _on_setttings_btn_pressed() -> void:
	settings_popup.visible = true
	buttons_container.visible = false

func _on_exit_btn_pressed() -> void:
	get_tree().quit()
