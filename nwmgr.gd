# networking!
extends Node

# signals
signal joined_room(PID: String, code: String)
signal lobby_updated(code: String, song: String, players: Array)
signal gamestart(song: String, delay: float)
signal noterec(PID: String, inst: String, lane: int, hit: bool, score: int)
signal s_error(msg: String)

var expl = WebSocketPeer.new()
var url = "wss://server-8bc8.onrender.com"
var PID = ""
var rcode = ""
var song = "megalovania"
var players = []
var avail = ["drums", "bass", "synth"]
var connected = false

# start time
var start_at_msec := 0
var final_score := 0
var opp_final_score := 0


func _ready() -> void:
	#keep doing stuff 
	process_mode = Node.PROCESS_MODE_ALWAYS
	expl.heartbeat_interval = 20.0


# actual render backend connection
func sconnect(target = url) -> void:
	var st = expl.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN or st == WebSocketPeer.STATE_CONNECTING:
		return
	url = target
	expl.connect_to_url(url)


# disappear sesame room
func leave() -> void:
	expl.close()
	connected = false
	rcode = ""
	PID = ""
	players = []


# checks for new messages every frame
func _process(_delta: float) -> void:
	var st = expl.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		connected = false
		return

	expl.poll()
	st = expl.get_ready_state()

	if st == WebSocketPeer.STATE_OPEN:
		connected = true
		while expl.get_available_packet_count() > 0:
			var raw = expl.get_packet().get_string_from_utf8()
			var data = JSON.parse_string(raw)
			if typeof(data) == TYPE_DICTIONARY:
				msghandle(data)
	elif st == WebSocketPeer.STATE_CLOSED:
		connected = false


# dict -> json -> server. everything below just uses this
func sendpkg(payload: Dictionary) -> void:
	if expl.get_ready_state() == WebSocketPeer.STATE_OPEN:
		expl.send_text(JSON.stringify(payload))

func create_room(selected_song := "megalovania") -> void:
	sendpkg({ "type": "create", "song": selected_song })

func jroomcode(code: String) -> void:
	sendpkg({ "type": "join", "code": code.strip_edges().to_upper() })

func pick_song(selected_song: String) -> void:
	sendpkg({ "type": "pick_song", "song": selected_song })

func p_inst(inst: String) -> void:
	sendpkg({ "type": "pick_instrument", "instrument": inst })

func toggle_ready() -> void:
	sendpkg({ "type": "ready" })

func finish() -> void:
	sendpkg({ "type": "finish" })

func notes(lane: int, hit: bool, score: int) -> void:
	sendpkg({
		"type": "note_event",
		"lane": lane,
		"hit": hit,
		"score": score
	})


# find players from list
func my_instrument() -> String:
	for p in players:
		if p.get("id", "") == PID:
			return p.get("instrument", "drums")
	return "drums"

func opp_instrument() -> String:
	for p in players:
		if p.get("id", "") != PID:
			return p.get("instrument", "")
	return ""


# server to signal translation layer 
func msghandle(msg: Dictionary) -> void:
	match msg.get("type", ""):
		"error":
			emit_signal("s_error", msg.get("msg", "noh"))
		"joined":
			PID = msg.get("playerId", "")
			rcode = msg.get("code", "")
			emit_signal("joined_room", PID, rcode)
		"lobby":
			rcode = msg.get("code", "")
			song = msg.get("song", song)
			players = msg.get("players", [])
			avail = msg.get("instruments", avail)
			emit_signal("lobby_updated", rcode, song, players)
		"start":
			song = msg.get("song", song)
			var delayms: float = msg.get("startDelayMs", 3000.0)
			start_at_msec = Time.get_ticks_msec() + int(delayms)
			emit_signal("gamestart", song, delayms / 1000.0)
		"peer_note":
			emit_signal(
				"noterec",
				msg.get("playerId", ""),
				msg.get("instrument", ""),
				int(msg.get("lane", 0)),
				bool(msg.get("hit", false)),
				int(msg.get("score", 0))
			)
