extends Control


#change these
@export var minsize: Vector2 = Vector2(230, 390)
var hoverscale: float = 1.3
var lesshoverscale: float = 1.15
var hoverspeed: float = 0.2
@export var scene:String

#dont chaneg stuff below


func _gui_input(event: InputEvent):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			click()





var tween: Tween


func _ready() -> void:
	custom_minimum_size = minsize

	mouse_entered.connect(enter)
	mouse_exited.connect(exited)


func enter():
	resize_card(minsize * hoverscale)


func exited():
	resize_card(minsize)


func click():
	await resize_card(minsize * lesshoverscale).finished

	await resize_card(minsize * hoverscale).finished

	get_tree().change_scene_to_file(scene)

func resize_card(target_size: Vector2) -> Tween:
	if tween:
		tween.kill()

	tween = create_tween()

	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(self,"custom_minimum_size",target_size,hoverspeed)
	return tween
