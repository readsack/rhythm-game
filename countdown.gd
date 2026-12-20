extends Control

signal countdown_finished

@onready var label: Label = $Label


func _ready() -> void:
	label.text = "3"
	await get_tree().create_timer(1.0).timeout

	label.text = "2"
	await get_tree().create_timer(1.0).timeout

	label.text = "1"
	await get_tree().create_timer(1.0).timeout

	label.text = "GO!"
	await get_tree().create_timer(1.0).timeout

	countdown_finished.emit()
	queue_free()
