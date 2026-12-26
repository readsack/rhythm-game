extends Node2D

@export var hit_notif_0: PackedScene
@export var hit_notif_1: PackedScene

@export var color0: Color
@export var color1: Color 

func spawn_notif(lane:int, side:int, score:int):
	var pos = Node2D.new()
	pos.global_position.x = 136 + lane * 100 + side * 600
	pos.global_position.y = 480
	var hit
	if(side == 0):
		hit = hit_notif_0.instantiate()
	else:
		hit = hit_notif_1.instantiate()
	hit.text = "+ " + str(score)
	pos.add_child(hit)
	get_tree().root.add_child(pos)
	hit._play(side)
	
	await hit.get_child(0).animation_finished
	pos.queue_free()
