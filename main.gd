extends Node2D

@onready var player = $AudioStreamPlayer2D
# Called when the node enters the scene tree for the first time.

var chart_notes
var CHART_PATH = "res://musik/megalovania_drums.json"
@export var beat_prefab:PackedScene
var active_notes = []

func load_chart(path:String):
	var file = FileAccess.open(path, FileAccess.READ)

	if file == null:
		push_error("Chart not found!")
		return

	var data = JSON.parse_string(file.get_as_text())

	if data == null:
		push_error("Invalid chart JSON!")
		return

	chart_notes = data["notes"]

	# Create all notes.
	for entry in chart_notes:
		var note = beat_prefab.instantiate()
		

		note.hit_time = float(entry[0]) / 1000.0
		note.lane = int(entry[1])
		print(note.hit_time)
		add_child(note)
		active_notes.append(note)

	print("Loaded ", active_notes.size(), " notes!")


var SPEED = 10.0

func _ready() -> void:
	load_chart("res://musik/megalovania_melody.json")
	player.pitch_scale = 0.8
	player.play()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var song_ms = (player.get_playback_position() + AudioServer.get_time_since_last_mix())
	
	for i in active_notes.size():
		if(i >= active_notes.size()):
				continue
		var note = active_notes[i];
		note.position.y = 600 - ((note.hit_time - song_ms) * 400)
		if(song_ms > note.hit_time):
			active_notes.remove_at(i)
			note.queue_free()
		else:
			pass
			#print(note.hit_time)
