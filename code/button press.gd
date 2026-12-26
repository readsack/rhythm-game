extends Control


func playpressed() -> void:
	await get_tree().create_timer(0.3).timeout
	get_tree().change_scene_to_file("res://scenes/Trackpicker.tscn")
