extends Control


#change these
@export var minsize: Vector2 = Vector2(230, 390)
var hoverscale: float = 1.3
var hoverspeed: float = 0.2


#dont chaneg stuff below


var tween: Tween


func _ready() -> void:
	custom_minimum_size = minsize

	mouse_entered.connect(enter)
	mouse_exited.connect(exited)


func enter() -> void:
	resize_card(minsize * hoverscale)


func exited() -> void:
	resize_card(minsize)


func resize_card(target_size: Vector2) -> void:
	if tween:
		tween.kill()

	tween = create_tween()

	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(self,"custom_minimum_size",target_size,hoverspeed)
	
