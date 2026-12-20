extends Sprite2D

var hit_time:float
var lane:int

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	position.x = 80 + lane * 60

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
