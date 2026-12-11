extends Node

var button_sounds: Array[AudioStream] = []
var player: AudioStreamPlayer

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.bus = "Master"
	add_child(player)
	_load_button_sounds()
	get_tree().node_added.connect(_on_node_added)
	_connect_existing_buttons(get_tree().root)

func _load_button_sounds():
	var directory = DirAccess.open("res://assets/sfx/turnpage")

	if directory == null:
		push_warning("Button sound folder not found.")
		return

	for file in directory.get_files():
		if file.get_extension().to_lower() in ["wav"]:
			var sound = load("res://assets/sfx/turnpage/" + file) as AudioStream
			if sound:
					button_sounds.append(sound)

func _connect_existing_buttons(node: Node) -> void:
	if node is BaseButton and node.is_in_group("turn_page_button"):
		_connect_button(node)
	for child in node.get_children():
		_connect_existing_buttons(child)

func _on_node_added(node: Node) -> void:
	if node is BaseButton and node.is_in_group("turn_page_button"):
		_connect_button(node)

func _connect_button(button: BaseButton) -> void:
	if not button.pressed.is_connected(_play_button_sound):
		button.pressed.connect(_play_button_sound)

func _play_button_sound():
	if button_sounds.is_empty():
		return

	player.stream = button_sounds.pick_random()
	player.play()
