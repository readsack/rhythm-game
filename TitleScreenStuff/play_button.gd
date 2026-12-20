extends Button

#The variables you might want to change
var bigness: float = 1.3
var speed: float = 0.15
#You probably don't want to touch anything below this
var smoothingthing: Tween
var lessbigness = bigness - ((bigness - 1)/2)
@onready var hoversound: AudioStreamPlayer = $HoverSound
@onready var clicksound: AudioStreamPlayer = $ClickSound


func _ready() -> void:
	mouse_entered.connect(enter)
	mouse_exited.connect(exit)
	pressed.connect(click)
	resized.connect(pivot)
	pivot()

func pivot() -> void:
	pivot_offset = size / 2

func enter() -> void:
	hoversound.play()
	zoom(Vector2.ONE * bigness)
	
func exit() -> void:
	zoom(Vector2.ONE)
	

func click() -> void:
	clicksound.play()
	await zoom(Vector2.ONE * lessbigness).finished
	zoom(Vector2.ONE * bigness)


func zoom(target: Vector2) -> Tween:
	if smoothingthing:
		smoothingthing.kill()
	
	smoothingthing = create_tween()
	smoothingthing.set_trans(smoothingthing.TRANS_SINE)
	smoothingthing.set_ease(smoothingthing.EASE_OUT)
	smoothingthing.tween_property(self, "scale", target, speed)
	return smoothingthing
	
