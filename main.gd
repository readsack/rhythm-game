extends Node2D

@onready var player = $AudioStreamPlayer2D
# Called when the node enters the scene tree for the first time.
@export var charts_p1: Array[String]
@export var charts_p2: Array[String]

@export var song: AudioStream 



var chart_notes
var CHART_PATH = "res://musik/megalovania_melody.json"
@export var beat_prefab:PackedScene
var active_notes = []
var SCORE = 0
var total_beats = 0
func load_chart(paths: Array[String], side: int):
	for path in paths:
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
			note.side = side
			add_child(note)
			active_notes.append(note)
			total_beats+=1
		



var SPEED = 10.0

func get_song_position():
	return (player.get_playback_position() + AudioServer.get_time_since_last_mix())


func _ready() -> void:
	player.stream = song
	SCORE = 0
	load_chart(charts_p1, 0)
	load_chart(charts_p2, 1)
	var win_menu = get_node_or_null("CanvasLayer2/pausemenu2")
	if win_menu == null:
		win_menu = preload("res://winmenu.tscn").instantiate()
		$CanvasLayer2.add_child(win_menu)
		win_menu.name = "pausemenu2"
	win_menu.hide()
	player.finished.connect(_on_song_finished)
	player.play()

func _input(event):
	var side = 0
	var lane = -1 
	if(event.is_action_pressed("p1_1")):
		lane = 0
	elif event.is_action_pressed("p1_2"):
		lane = 1
	elif event.is_action_pressed("p1_3"):
		lane = 2
	elif event.is_action_pressed("p1_4"):
		lane = 3
		
	if(lane != -1):
		hit_note(lane, side)
	
	lane = -1
	
	if(event.is_action_pressed("p2_1")):
		lane = 0
		side = 1
	elif event.is_action_pressed("p2_2"):
		lane = 1
		side = 1
	elif event.is_action_pressed("p2_3"):
		lane = 2
		side = 1
	elif event.is_action_pressed("p2_4"):
		lane = 3
		side = 1
	
	if(lane != -1):
		hit_note(lane, side)
	

func hit_note(lane: int, side: int):
	var song_time = get_song_position()

	var closest_note = null
	var closest_difference = 0.1

	for i in active_notes.size():
		var note = active_notes[i]
		if note.lane != lane || note.side != side:
			continue

		var difference = abs(note.hit_time - song_time)

		if difference <= closest_difference:
			closest_difference = difference
			closest_note = i

	if closest_note != null:
		active_notes[closest_note].queue_free()
		active_notes.remove_at(closest_note)
		print("GOOD HIT! SIDE: ", side)
		var score:float = 11 - (closest_difference*100)
		SCORE += int(score)
		$NotifSpawner.spawn_notif(lane, side, score)
	else:
		print("MISS!")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	$CanvasLayer/SCORE.text = "SCORE: " + str(SCORE)
	var song_ms = get_song_position()
	for i in active_notes.size():
		if(i >= active_notes.size()):
				continue
		var note = active_notes[i];
		note.position.y = 550 - ((note.hit_time - song_ms) * 500)
		if(song_ms > note.hit_time + 10):
			active_notes.remove_at(i)
			note.queue_free()
		else:
			pass
			#print(note.hit_time)


func _on_song_finished() -> void:
	$CanvasLayer2/pausemenu2.show_win(SCORE)
