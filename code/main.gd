extends Node2D

@onready var player = $AudioStreamPlayer2D

@export var charts_p1: Array[String]
@export var charts_p2: Array[String]
@export var song: AudioStream
@export var beat_prefab: PackedScene

# what belongs to what (fyi sans song calls synth "melody" for some reason)
const INST_KEYS := {
	"drums": ["drums"],
	"bass": ["bass"],
	"synth": ["synth", "melody"],
}


var active_notes = [] # u hit these
var ghost_notes = [] # you DONT hit these (just for show. for now, that is)
var SCORE = 0 
var opp_score = 0
var total_beats = 0
var online := false # ts becomes true if u joined frm a lobby
var finished := false
var started := false # also becomes true if you actually.. yk.. start
var win_menu: Control

# actually makes the notes (also, p.s: each entry should be [time (ms), lane, 0 (the zero only for now, it represents hold notes and im too lazy to make them right now)])
func spawn_chart(paths, side: int, into: Array) -> void:
	for path in paths:
		var file = FileAccess.open(path, FileAccess.READ)
		if file == null:
			push_error("Chart not found: " + str(path))
			continue

		var data = JSON.parse_string(file.get_as_text())
		if data == null:
			push_error("Invalid chart JSON: " + str(path))
			continue

		for entry in data["notes"]:
			var note = beat_prefab.instantiate()
			note.hit_time = float(entry[0]) / 1000.0
			note.lane = int(entry[1])
			note.side = side
			add_child(note)
			into.append(note)
			total_beats += 1

# seperates charts for each instrument
func paths_for(inst: String) -> Array:
	var out := []
	var all := []
	for p in charts_p1:
		all.append(p)
	for p in charts_p2:
		all.append(p)
	for p in all:
		var fname: String = p.get_file().to_lower()
		for key in INST_KEYS.get(inst, []):
			if key in fname:
				out.append(p)
				break
	return out

# sync
func get_song_position():
	return (player.get_playback_position() + AudioServer.get_time_since_last_mix())


func _ready() -> void:
	player.stream = song
	#every stem (vocals + uncharted instruments too) always plays in the bg
	if song is AudioStreamSynchronized:
		for i in song.stream_count:
			song.set_sync_stream_volume(i, 0.0)
	SCORE = 0
	online = Net.rcode != ""

# IF YOU'RE ONLINE YOU'RE USING THE CHART ON THE LEFT. THE LEFT.

	if online:
		spawn_chart(paths_for(Net.my_instrument()), 0, active_notes)
		var opp := Net.opp_instrument()
		if opp != "":
			spawn_chart(paths_for(opp), 1, ghost_notes)
		Net.noterec.connect(_on_peer_note)
		var wait := (Net.start_at_msec - Time.get_ticks_msec()) / 1000.0
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
	else: # -- this just normal local 2player
		spawn_chart(charts_p1, 0, active_notes)
		spawn_chart(charts_p2, 1, active_notes)

	win_menu = find_win()
	win_menu.hide()
	player.finished.connect(_finish)
	player.play()
	started = true

# "bye"
func _exit_tree() -> void:
	if online and Net.noterec.is_connected(_on_peer_note):
		Net.noterec.disconnect(_on_peer_note)


func _input(event):
	if finished:
		return
	for l in 4:
		if event.is_action_pressed("p1_%d" % (l + 1)):
			hit_note(l, 0)
		if not online and event.is_action_pressed("p2_%d" % (l + 1)):
			hit_note(l, 1)


func hit_note(lane: int, side: int):
	var song_time = get_song_position()

	var closest_note = null
	var closest_difference = 0.1

	for i in active_notes.size():
		var note = active_notes[i]
		if note.lane != lane or note.side != side:
			continue

		var difference = abs(note.hit_time - song_time)
		if difference <= closest_difference:
			closest_difference = difference
			closest_note = i

	if closest_note != null:
		active_notes[closest_note].queue_free()
		active_notes.remove_at(closest_note)
		var score: float = 11 - (closest_difference * 100)
		SCORE += int(score)
		$NotifSpawner.spawn_notif(lane, side, int(score))
		if online:
			Net.notes(lane, true, SCORE)
	else:
		if online:
			Net.notes(lane, false, SCORE)

# p2p updates
func _on_peer_note(_pid, _inst, lane, hit, score):
	opp_score = score
	if not hit:
		return
	var t = get_song_position()
	var best = -1
	var best_diff = 0.3
	for i in ghost_notes.size():
		var g = ghost_notes[i]
		if g.lane != lane:
			continue
		var d = abs(g.hit_time - t)
		if d <= best_diff:
			best_diff = d
			best = i
	if best != -1:
		ghost_notes[best].queue_free()
		ghost_notes.remove_at(best)
	$NotifSpawner.spawn_notif(lane, 1, 10)


func _process(_delta: float) -> void:
	var txt = "SCORE: " + str(SCORE)
	if online:
		txt += "  |  OPP: " + str(opp_score)
	$CanvasLayer/SCORE.text = txt

	var t = get_song_position()

	for i in range(active_notes.size() - 1, -1, -1):
		var note = active_notes[i]
		note.position.y = 550 - ((note.hit_time - t) * 500)
		if t > note.hit_time + 1.0:
			if online:
				Net.notes(note.lane, false, SCORE)
			active_notes.remove_at(i)
			note.queue_free()

	for i in range(ghost_notes.size() - 1, -1, -1):
		var g = ghost_notes[i]
		g.position.y = 550 - ((g.hit_time - t) * 500)
		if t > g.hit_time + 1.0:
			ghost_notes.remove_at(i)
			g.queue_free()

# pls dont change this if you dont know what ur doing or else you'll be stuck in limbo
	if not finished and started:
		var cleared = t > 1.0 and active_notes.is_empty() and ghost_notes.is_empty()
		if cleared or not player.playing:
			_finish()


func find_win() -> Control:
	for c in $CanvasLayer2.get_children():
		if c.has_method("show_win"):
			return c
	var w = preload("res://scenes/winmenu.tscn").instantiate()
	$CanvasLayer2.add_child(w)
	w.name = "pausemenu2"
	return w


func _finish() -> void:
	if finished:
		return
	finished = true
	Net.final_score = SCORE
	Net.opp_final_score = opp_score
	if online:
		Net.finish()
	win_menu.show_win(SCORE, opp_score if online else -1)
