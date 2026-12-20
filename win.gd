extends Control



@onready var label5: Label = $Control/TextureRect/VBoxContainer/Label5


func resume():
	get_tree().paused = false
	hide()



func _on_restart_pressed() -> void:
	resume()
	get_tree().reload_current_scene()

func _on_mainmenu_pressed() -> void:
	resume()
	get_tree().change_scene_to_file("res://title_screen.tscn")


func show_win(final_score: int) -> void:
	label5.text = str(get_tree().root.get_child(0).SCORE)
	show()
	get_tree().paused = true
