extends RefCounted
## Draws a match slightly in the past, so that snapshots arriving unevenly
## still move everyone smoothly. Events are handed out when the picture reaches
## the moment they happened.

const DELAY := 3.0  # ticks: 100 ms behind the newest snapshot
const RESYNC := 15.0  # further off than this (a stall or a new round), jump
const TELEPORT := 3.0  # metres; further than this is a reset, not movement
const STALE := 30.0  # ticks: an older event is old news, unless it ends the match

var _buffer: Array[Dictionary] = []  # oldest first
var _events: Array = []  # [tick, event]
var _time := -1.0  # the tick being shown


func clear() -> void:
	_buffer.clear()
	_events.clear()
	_time = -1.0


func push(state: Dictionary) -> void:
	for event in state.events:
		_events.append([state.tick, event])
	_buffer.append(state)


## Returns {state, events} for this frame, or {} before the first snapshot.
func sample(delta: float) -> Dictionary:
	if _buffer.is_empty():
		return {}
	var newest: int = _buffer.back().tick
	var target := newest - DELAY
	if _time < 0.0 or absf(target - _time) > RESYNC:
		_time = target
	else:  # run at 30 ticks a second, a little faster or slower to hold the delay
		_time += delta * 30.0 * (1.0 + clampf((target - _time) * 0.05, -0.15, 0.15))
	_time = minf(_time, newest)  # nothing beyond what has arrived is known
	while _buffer.size() > 1 and _buffer[1].tick <= _time:
		_buffer.pop_front()

	var events := []
	while not _events.is_empty() and _events[0][0] <= maxf(_time, _buffer[0].tick):
		var due: Array = _events.pop_front()
		# A hidden tab comes back to many seconds of events: skip the old ones
		# rather than play them all at once.
		if _time - due[0] <= STALE or due[1].type == "matchEnd":
			events.append(due[1])

	var state: Dictionary = _buffer[0]
	if _buffer.size() > 1 and _time > state.tick:
		var next: Dictionary = _buffer[1]
		state = _between(state, next, (_time - state.tick) / float(next.tick - state.tick))
	return {"state": state, "events": events}


## `a` moved part of the way to `b`; everything but positions stays as in `a`.
func _between(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := a.duplicate()
	var players := []
	for i in a.players.size():
		var p: Dictionary = a.players[i].duplicate()
		var q: Dictionary = b.players[i]
		if absf(q.x - p.x) < TELEPORT and absf(q.z - p.z) < TELEPORT:
			p.x = lerpf(p.x, q.x, t)
			p.z = lerpf(p.z, q.z, t)
			p.yaw = lerp_angle(p.yaw, q.yaw, t)
		players.append(p)
	out.players = players
	var s: Dictionary = a.sandal.duplicate()
	var u: Dictionary = b.sandal
	if s.state == u.state and s.holder == u.holder and absf(u.x - s.x) < TELEPORT and absf(u.z - s.z) < TELEPORT:
		s.x = lerpf(s.x, u.x, t)
		s.y = lerpf(s.y, u.y, t)
		s.z = lerpf(s.z, u.z, t)
	out.sandal = s
	out.timer = lerpf(a.timer, b.timer, t) if b.phase == a.phase else a.timer
	return out
