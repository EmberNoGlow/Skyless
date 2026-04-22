extends ColorRect

func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://src/main.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
