extends Node

signal joined_room(PID: String, code: String)
signal lobby_updated(code: String, song: String, players: Array)
signal gamestart(song: String, delay: float)
signal noterec(PID: String, inst: String, lane: int, hit: bool, score: int)
signal s_error(msg: String)

var expl = WebSocketPeer.new()
var url = "wss://https://server-8bc8.onrender.com"
var PID = ""
var rcode = ""
var song = "creepy_nuts_daten"
var players = []
var connected = false

func sconnect(target = url) -> void:
	url = target
	expl.connect_to_url(url)

func _process(_delta: float) -> void:
	expl.poll()
	var state = expl.get_ready_state()

	if state == WebSocketPeer.STATE_OPEN:
		if not connected:
			connected = true
		while expl.get_available_packet_count() > 0:
			var raw = expl.get_packet().get_string_from_utf8()
			var data = JSON.parse_string(raw)
			if typeof(data) == TYPE_DICTIONARY:
				msghandle(data)
	elif state == WebSocketPeer.STATE_CLOSED:
		connected = false

func sendpkg(payload: Dictionary) -> void:
	if expl.get_ready_state() == WebSocketPeer.STATE_OPEN:
		expl.send_text(JSON.stringify(payload))

func create_room(selected_song := "creepy_nuts_daten") -> void:
	sendpkg({ "type": "create", "song": selected_song })

func jroomcode(code: String) -> void:
	sendpkg({ "type": "join", "code": code.strip_edges().to_upper() })

func pick_song(selected_song: String) -> void:
	sendpkg({ "type": "pick_song", "song": selected_song })

func p_inst(inst: String) -> void:
	sendpkg({ "type": "pick_instrument", "instrument": inst })

func toggle_ready() -> void:
	sendpkg({ "type": "ready" })

func notes(lane: int, hit: bool, score: int) -> void:
	sendpkg({
		"type": "note_event",
		"lane": lane,
		"hit": hit,
		"score": score
	})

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
			emit_signal("lobby_updated", rcode, song, players)
		"start":
			song = msg.get("song", song)
			var delayms: float = msg.get("startDelayMs", 3000.0)
			emit_signal("gamestart", song, delayms / 1000.0)
		"plnote":
			emit_signal(
				"noterec",
				msg.get("playerId", ""),
				msg.get("instrument", ""),
				int(msg.get("lane", 0)),
				bool(msg.get("hit", false)),
				int(msg.get("score", 0))
			)

