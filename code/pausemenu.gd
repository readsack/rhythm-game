extends Control



func resume():
	get_tree().paused = false
	hide()

func pause():
	get_tree().paused = true
	visible = true

func getesc():
	if Input.is_action_just_pressed("esc") and get_tree().paused == false:
		pause()
	elif Input.is_action_just_pressed("esc") and get_tree().paused == true:
		resume()




func _on_resume_pressed() -> void:
	resume()


func _on_restart_pressed() -> void:
	resume()
	get_tree().reload_current_scene()

func _on_mainmenu_pressed() -> void:
	resume()
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")



func _process(delta):
	getesc()

func _ready() -> void:
	visible = false
