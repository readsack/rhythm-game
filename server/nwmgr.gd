extends Node

signal joined_room(PID: String, code: String)
signal lobby_updated(code: String, players: Array)
signal gamestart(delay: float)
signal noterec(PID: String, inst: string, lane: int, hit: bool, score: int)
signal s_error(msg: String)


var expl = WebSocketPeer.new()
var url = "ws://localhost:3069"
var PID = ""
var rcode = ""
var players = []
var connected = false

func sconnect(target = "ws://localhost:3069") -> void:
	url = target
	expl.connect_to_url(url)

func _process(_delta: float) -> void:
	expl.poll()
	var state = expl.get_ready_state()

	if state == WebSocketPeer.STATE_OPEN:
		if not connected:
			connected = true
		while expl.get_available_packet_count() > 0:
			var raw = sock.get_packet().get_string_from_utf8()
			if typeof(data) == TYPE_DICTIONARY:
				handle_msg(data)
	elif state == WebSocketPeer.STATE_CLOSED:
		connected = false

func sendpkg(payload: Dictionary) -> void:
	if expl.get_ready_state() = WebSocketPeer.STATE_OPEN:
		expl.send_text(JSON.stringify(payload))

func create_room() -> void:
	sendpkg({ "type": "create" })

func jroomcode(code: String) -> void:
	sendpkg({ "type": "join", "code": code.strip.edges().to_upper() })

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
			emit_signal("server_error", msg.get("msg", "noh"))
		"joined":
			PID = msg.get("playerID", "")
			rcode = msg.get("code", "")
			emit_signal("joined_room", PID, rcode)
		"lobby":
			rcode = msg.get("code", "")
			players = msg.get("players", [])
			emit_signal("lobby_updated", rcode, players)
		"start":
			var delayms: float = msg.get("startDelay", 3000.0)
			emit_signal("started", delayms / 1000.0)
		"plnote":
			emit_signal(
				"there's a note"
				msg.get("playerID", "")
				msg.get("instrument", "")
				int(msg.get("lane", 0))
				bool(msg.get("hit", false))
				int(msg.get("score", 0))
				)

