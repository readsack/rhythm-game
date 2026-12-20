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


func _ready() -> void:
	label5.text = get_tree().root.SCORE
	get_tree().paused = true
