extends Node3D


func _on_play_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			$AudioPlayers/buttonPressed.play()
			get_tree().change_scene_to_file("res://Scenes/main.tscn")


func _on_options_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			pass


func _on_quit_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			get_tree().quit()


func on_mouse_entered_and_exited() -> void:
	$AudioPlayers/buttonHovering.play()
