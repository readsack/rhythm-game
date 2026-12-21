extends Control

const SONGS := {
	"megalovania": "res://levels/megalovania.tscn",
	"sugarcrash": "res://levels/sugarcrash.tscn",
	"idol": "res://levels/idol.tscn",
	"buzz": "res://levels/buzz.tscn",
	"rickroll": "res://levels/rickroll.tscn",
}

@onready var status: Label = %Status
@onready var code_label: Label = %Code
@onready var players_label: Label = %Players
@onready var err: Label = %Err
@onready var code_input: LineEdit = %CodeInput
@onready var song_pick: OptionButton = %SongPick

var song_keys: Array = []


func _ready() -> void:
	for k in SONGS.keys():
		song_pick.add_item(k)
		song_keys.append(k)

	Net.joined_room.connect(_on_joined)
	Net.lobby_updated.connect(_on_lobby)
	Net.s_error.connect(_on_error)
	Net.gamestart.connect(_on_start)

	%Create.pressed.connect(func(): Net.create_room(song_keys[song_pick.selected]))
	%Join.pressed.connect(func(): Net.jroomcode(code_input.text))
	%Drums.pressed.connect(func(): Net.p_inst("drums"))
	%Bass.pressed.connect(func(): Net.p_inst("bass"))
	%Synth.pressed.connect(func(): Net.p_inst("synth"))
	%Ready.pressed.connect(Net.toggle_ready)
	song_pick.item_selected.connect(func(i): Net.pick_song(song_keys[i]))
	%Back.pressed.connect(_back)

	Net.sconnect()
	_set_controls(false)
	status.text = "connecting... (render can take a min to wake up)"


func _exit_tree() -> void:
	if Net.joined_room.is_connected(_on_joined): Net.joined_room.disconnect(_on_joined)
	if Net.lobby_updated.is_connected(_on_lobby): Net.lobby_updated.disconnect(_on_lobby)
	if Net.s_error.is_connected(_on_error): Net.s_error.disconnect(_on_error)
	if Net.gamestart.is_connected(_on_start): Net.gamestart.disconnect(_on_start)


func _process(_d: float) -> void:
	if Net.connected and status.text.begins_with("connecting"):
		status.text = "connected, create or join a room"
		_set_controls(true)
	elif not Net.connected and not status.text.begins_with("connecting"):
		status.text = "disconnected, retrying..."
		_set_controls(false)
		Net.sconnect()


func _set_controls(on: bool) -> void:
	%Create.disabled = not on
	%Join.disabled = not on


func _on_joined(_pid: String, code: String) -> void:
	code_label.text = "Room: " + code
	err.text = ""


func _on_lobby(code: String, song: String, players: Array) -> void:
	code_label.text = "Room: " + code
	var idx = song_keys.find(song)
	if idx != -1:
		song_pick.select(idx)

	%Drums.disabled = not ("drums" in Net.avail)
	%Bass.disabled = not ("bass" in Net.avail)
	%Synth.disabled = not ("synth" in Net.avail)

	var lines := []
	for p in players:
		var me = " (you)" if p["id"] == Net.PID else ""
		lines.append("%s%s - %s - %s" % [
			p["id"], me, p["instrument"], "READY" if p["ready"] else "not ready"
		])
	players_label.text = "\n".join(lines)


func _on_error(msg: String) -> void:
	err.text = msg


func _on_start(song: String, _delay: float) -> void:
	var path = SONGS.get(song, "")
	if path == "":
		err.text = "no level for song: " + song
		return
	get_tree().change_scene_to_file(path)


func _back() -> void:
	Net.leave()
	get_tree().change_scene_to_file("res://Trackpicker.tscn")
