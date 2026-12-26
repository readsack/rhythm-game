extends Sprite2D

var hit_time:float
var lane:int
var side: int
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	position.x = 136 + lane * 100 + side * 600

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
