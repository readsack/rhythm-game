extends Control


@export var bgs: Array[Texture2D] = []


#Edit these to change the feel of the backgrounds
var bigness: float = 1.1                 #The scale of the image(scale is a keyword so can't use that as a variabe) 
var move: float = 30.0        #how much the bg will move(in px) 
var speed: float = 3.0        #how quick the image will follow the cursor. 50+ will basically teleport the image to the cursor

#I dont think you need to change anything below this ngl

@onready var frame: TextureRect = $image
var offset = Vector2(0,0)


func _ready() -> void:
	frame.texture = bgs.pick_random()
	zoomimg()
	resized.connect(zoomimg)
	
	
func zoomimg() -> void:
	frame.size = size * bigness
	frame.position = -(frame.size - size) / 2.0
	

func _process(delta: float) -> void:
	if size.x <= 0 or size.y <= 0:
		return
	else:
		var cursorpos = get_local_mouse_position()
	
