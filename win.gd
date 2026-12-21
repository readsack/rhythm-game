extends Control

@onready var label5: Label = $Control/TextureRect/VBoxContainer/Label5


func _ready() -> void:
	hide()


func show_win(score: int, opp_score: int = -1) -> void:
	var txt := str(score)
	if opp_score >= 0:
		txt += " vs " + str(opp_score)
	label5.text = txt
	if label5.has_method("changesize"):
		label5.changesize()
	show()
	get_tree().paused = true


func resume():
	get_tree().paused = false
	hide()


func _on_restart_pressed() -> void:
	resume()
	if Net.rcode != "":
		get_tree().change_scene_to_file("res://lobby.tscn")
	else:
		get_tree().reload_current_scene()


func _on_mainmenu_pressed() -> void:
	resume()
	Net.leave()
	get_tree().change_scene_to_file("res://title_screen.tscn")
