# more hella unfinished shi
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
var retry := 0.0


func _ready() -> void:
	for k in SONGS:
		song_pick.add_item(k)
		song_keys.append(k)

	Net.joined_room.connect(_on_joined)
	Net.lobby_updated.connect(_on_lobby)
	Net.s_error.connect(_on_error)
	Net.gamestart.connect(_on_start)

	%Create.pressed.connect(func(): Net.create_room(song_keys[song_pick.selected]))
	%Join.pressed.connect(_join)
	code_input.text_submitted.connect(func(_t): _join())
	%Drums.pressed.connect(func(): Net.p_inst("drums"))
	%Bass.pressed.connect(func(): Net.p_inst("bass"))
	%Synth.pressed.connect(func(): Net.p_inst("synth"))
	%Ready.pressed.connect(Net.toggle_ready)
	song_pick.item_selected.connect(func(i): Net.pick_song(song_keys[i]))
	%Back.pressed.connect(_back)

	Net.sconnect()
	if Net.rcode != "":
		_on_lobby(Net.rcode, Net.song, Net.players)


func _process(delta: float) -> void:
	var in_room = Net.rcode != ""
	if not Net.connected:
		status.text = "connecting... (render takea  bit)"
		code_label.text = ""
		players_label.text = ""
		retry -= delta
		if retry <= 0.0:
			retry = 2.0
			Net.sconnect()
	else:
		status.text = "waiting in room" if in_room else "connected, create or join a room"

	%Create.disabled = not Net.connected or in_room
	%Join.disabled = not Net.connected or in_room
	%Ready.disabled = not in_room
	_set_inst(%Drums, "drums")
	_set_inst(%Bass, "bass")
	_set_inst(%Synth, "synth")


# greyed out = song doesnt have it or the other guy florida man'd it
func _set_inst(button: Button, inst: String) -> void:
	button.disabled = Net.rcode == "" or inst not in Net.avail or inst == Net.opp_instrument()


func _join() -> void:
	if not %Join.disabled and code_input.text.strip_edges() != "":
		Net.jroomcode(code_input.text)


func _on_joined(_pid: String, code: String) -> void:
	code_label.text = "Room: " + code
	err.text = ""


# redraw everything
func _on_lobby(code: String, song: String, players: Array) -> void:
	## debug print("[lobby] ", code, " ", song, " ", players)
	code_label.text = "Room: " + code
	var idx = song_keys.find(song)
	if idx != -1:
		song_pick.select(idx)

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
	## debug print("[lobby] start ", song, " in ", _delay)
	var path = SONGS.get(song, "")
	if path == "":
		err.text = "no level for song: " + song
		return
	get_tree().change_scene_to_file(path)


func _back() -> void:
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/Trackpicker.tscn")
