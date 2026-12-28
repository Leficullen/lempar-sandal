extends Node
## A room on the game server, over a WebSocket. The server simulates; this sends
## what the player does and receives snapshots. A dropped connection is retried.
## Your own child is drawn ahead of the snapshots, so that it moves at once: the
## Go code built to WebAssembly predicts it with the server's movement rules.

signal room_changed(room: Dictionary)
signal started(config: Dictionary, you: int, state: Dictionary, intro: float)
signal refused(message: String)  # the room cannot be entered; nothing to retry
signal lost  # the connection dropped; retrying
signal restored
signal refused_action(message: String)  # in the room, but not allowed
signal said(player: int, phrase: int)  # one of the ready-made phrases
signal queued(found: int, busy: bool)  # still looking for opponents
signal asked(yes: int, need: int, mine: bool, left: float)  # found: are you ready?

const Snapshots := preload("res://scripts/net/snapshots.gd")
const Looks := preload("res://scripts/looks.gd")
const Interpolation := preload("res://scripts/net/interpolation.gd")
const VERSION := 5  # must match room.Version on the server
const TICK := Snapshots.TICK
const RETRY_EVERY := 2.0
const GIVE_UP := 60.0
const CONNECT_LIMIT := 8.0

var url := ""
var code := ""
var token := ""
var id := -1
var room := {}
var ping_ms := -1
var server_late_ms := 0
var look := []  # how your child is dressed, or [] for the place's own: see looks.gd
var js  # browser window object, for predicting; null outside a browser

var _peer: WebSocketPeer
var _name := ""
var _request := {}
var _greeted := false
var _in_line := false  # waiting in the queue
var _lost_for := -1.0  # seconds since the connection dropped, or -1
var _wait := 0.0
var _trying := 0.0
var _clock := 0.0  # time not yet counted as a tick
var _you := -1
var _predicting := false
var _ping_wait := 0.0
var _silent := 0.0  # seconds since the last answer to a ping
var _view := Interpolation.new()


func _ready() -> void:
	# Read what has arrived before the match is drawn, not a frame after.
	process_priority = -1


## `request` is {"t": "create", "size": n}, {"t": "join", "code": c} or
## {"t": "queue"}, which waits for opponents until a match starts.
func open(address: String, nickname: String, request: Dictionary) -> void:
	url = address
	_name = nickname
	_request = request
	_connect()


## Leaves the room for good.
func leave() -> void:
	if _peer and _peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		send({"t": "leave"})
		_peer.close()
	_peer = null
	_lost_for = -1.0
	set_process(false)


func send(message: Dictionary) -> void:
	if _peer and _peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_peer.send_text(JSON.stringify(message))


func is_host() -> bool:
	return not room.is_empty() and int(room.host) == id


## The ping now, or -1 when answers have stopped coming.
func ping_now() -> int:
	return ping_ms if _silent < 3.0 else -1


## How unevenly snapshots arrive, in ms.
func jitter_ms() -> int:
	return roundi(_view.late * Snapshots.TICK * 1000.0)


## The same shape as the local session: {state, events, sent}.
func advance(input: Dictionary, delta: float, paused: bool) -> Dictionary:
	var out := {}
	# Input goes out once a tick. Rounding keeps a 60 fps screen at exactly one a
	# frame, however unevenly the frames come.
	_clock = minf(_clock + delta, 0.25)
	var ticks := maxi(roundi(_clock / TICK), 0)
	if input.throw or input["pass"] or input.dodge:
		ticks = maxi(ticks, 1)  # not a moment's wait for these
	if ticks > 0:
		_clock -= ticks * TICK
		var message := input.duplicate()
		if paused:  # the menu is open: stand still, the match goes on
			message.merge({"mx": 0.0, "mz": 0.0, "interact": false}, true)
		if _predicting:
			message.seq = int(js.lsPredictInput(JSON.stringify(message), ticks))
		message.t = "input"
		send(message)
		out.sent = true
	out.merge(_view.sample(delta))
	if out.has("state") and _predicting:
		out.state = _with_own_child(out.state, delta)
	return out


## The same picture with your child where it is now, not where it was.
func _with_own_child(state: Dictionary, delta: float) -> Dictionary:
	if _you >= state.players.size() or not state.players[_you].alive:
		return state
	var json := str(js.lsPredictDraw(0.5 + _clock / TICK, delta))
	if json == "":
		return state
	var guess: Dictionary = JSON.parse_string(json)
	var mine: Dictionary = state.players[_you].duplicate()
	for key in ["x", "z", "yaw", "moving", "dodging", "dodgeCool"]:
		mine[key] = guess[key]
	mine.predicted = true
	var players: Array = state.players.duplicate()
	players[_you] = mine
	var out := state.duplicate()  # the buffered snapshot itself stays as sent
	out.players = players
	return out


func _connect() -> void:
	_peer = WebSocketPeer.new()
	# A hidden tab stops reading; leave room for what arrives meanwhile.
	_peer.inbound_buffer_size = 1 << 22
	_peer.max_queued_packets = 8192
	_greeted = false
	_trying = 0.0
	if _peer.connect_to_url(url) != OK:
		_peer = null
		_wait = RETRY_EVERY if code != "" else 0.0
	set_process(true)


func _process(delta: float) -> void:
	if _lost_for >= 0.0:
		_lost_for += delta
		if _lost_for > GIVE_UP:
			_fail("Tidak bisa tersambung lagi ke server.")
			return
	if _peer == null:
		_wait -= delta
		if _wait <= 0.0:
			if _lost_for < 0.0:
				_fail("Tidak bisa menghubungi server.")
			else:
				_connect()
		return
	_peer.poll()
	while _peer and _peer.get_available_packet_count() > 0:
		var text := _peer.get_packet().get_string_from_utf8()
		var message = JSON.parse_string(text)
		if message is Dictionary:
			_receive(message, text)
	if _peer == null:
		return
	match _peer.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			_trying += delta
			if _trying > CONNECT_LIMIT:
				_drop()
		WebSocketPeer.STATE_OPEN:
			if not _greeted:
				_greeted = true
				var hello := {"t": "hello", "v": VERSION, "name": _name}
				if not look.is_empty():
					hello.look = look
				send(hello)
				send(_request)
			_silent += delta
			_ping_wait -= delta
			if _ping_wait <= 0.0:
				_ping_wait = 1.0
				send({"t": "ping", "ts": Time.get_ticks_msec()})
		WebSocketPeer.STATE_CLOSED:
			_drop()


## The connection is gone. Once in a room or the queue, keep trying to get back
## into it; the queue then starts from its end.
func _drop() -> void:
	_peer = null
	_wait = RETRY_EVERY
	if code == "" and not _in_line:
		_wait = 0.0
		return
	if code != "":
		_request = {"t": "join", "code": code, "token": token}
	if _lost_for < 0.0:
		_lost_for = 0.0
		lost.emit()


func _fail(message: String) -> void:
	leave()
	refused.emit(message)


func _receive(message: Dictionary, text: String) -> void:
	match message.t:
		"welcome":
			id = int(message.id)
			token = message.token
			code = message.code
			_in_line = false
			if _lost_for >= 0.0:
				_lost_for = -1.0
				restored.emit()
		"room":
			room = message
			for member in room.members:
				member.id = int(member.id)
				member.team = int(member.team)
				member.player = int(member.player)
				member.look = Looks.clean(member.get("look"))
			room.size = int(room.size)
			room_changed.emit(room)
		"queue":
			_in_line = true
			if _lost_for >= 0.0:
				_lost_for = -1.0
				restored.emit()
			queued.emit(int(message.found), message.get("busy", false))
		"ready":
			asked.emit(int(message.yes), int(message.need), bool(message.mine), float(message.left))
		"say":
			said.emit(int(message.player), int(message.say))
		"start":
			var config: Dictionary = message.config
			config.teamSize = int(config.teamSize)
			_view.clear()
			_you = int(message.you)
			_predicting = js != null and bool(js.lsReady) and bool(js.lsPredictStart(text, _you))
			started.emit(config, int(message.you), Snapshots.clean(message.state), float(message.get("intro", 0.0)))
		"snapshot":
			if _predicting:
				js.lsPredictCorrect(text)
			_view.push(Snapshots.clean(message.s))
		"error":
			if id < 0 or _lost_for >= 0.0:  # turned away at the door
				_fail(message.message)
			else:  # a refused action, such as joining a full team
				refused_action.emit(message.message)
		"pong":
			ping_ms = Time.get_ticks_msec() - int(message.ts)
			server_late_ms = int(message.get("late", 0))
			_silent = 0.0
