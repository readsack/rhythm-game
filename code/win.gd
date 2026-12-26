extends Control

@onready var label5: Label = $Control/TextureRect/VBoxContainer/Label5


# uhhh go look at main.gd
func _ready() -> void:
	hide()


func show_win(score: int, opp_score: int = -1) -> void:
	## debug print("[win] me: ", score, " opp: ", opp_score)
	label5.text = str(score) if opp_score < 0 else "%d vs %d" % [score, opp_score]
	show()
	get_tree().paused = true


func resume() -> void:
	get_tree().paused = false
	hide()


# online goes back to the lobby, offline just restarts
func _on_restart_pressed() -> void:
	resume()
	if Net.rcode != "":
		get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	else:
		get_tree().reload_current_scene()


func _on_mainmenu_pressed() -> void:
	resume()
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
