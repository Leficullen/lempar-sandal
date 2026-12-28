extends RefCounted
## Draws a match slightly in the past, so that snapshots arriving unevenly still
## move everyone smoothly. How far in the past follows the connection: close on a
## steady one, further back on a shaky one. When the next snapshot is late anyway,
## movement is carried on for a moment instead of freezing. Events are handed out
## when the picture reaches the moment they happened.

const Snapshots := preload("res://scripts/net/snapshots.gd")

# Times are in ticks unless named otherwise.
const MIN_DELAY := 3.0  # 50 ms
const START_DELAY := 6.0
const MAX_DELAY := 15.0  # 250 ms
const MARGIN := 2.0  # kept on top of the lateness seen lately
const GUESS := 6.0  # how far movement is carried past the newest snapshot
const RESYNC := 30.0  # further off than this (a stall or a new round), jump
const TELEPORT := 3.0  # metres; further than this is a reset, not movement
const STALE := 60.0  # an older event is old news, unless it ends the match
const WINDOW := 120  # arrivals remembered: two seconds

var delay := START_DELAY  # how far behind the picture is
var late := 0.0  # how late snapshots run, all but the worst few

var _buffer: Array[Dictionary] = []  # oldest first
var _events: Array = []  # [tick, event]
var _offsets: Array[float] = []  # arrival time minus snapshot tick, per arrival
var _best := 0.0  # the smallest offset: what a punctual snapshot looks like
var _time := -1.0  # the tick being shown


func clear() -> void:
	_buffer.clear()
	_events.clear()
	_offsets.clear()
	_time = -1.0
	delay = START_DELAY
	late = 0.0


## `now` is in seconds; tests set it.
func push(state: Dictionary, now := Time.get_ticks_usec() / 1e6) -> void:
	for event in state.events:
		_events.append([state.tick, event])
	_buffer.append(state)

	var offset: float = now * Snapshots.TICK_RATE - state.tick
	if not _offsets.is_empty() and absf(offset - _best) > RESYNC:
		_offsets.clear()  # the match stood still, or the tab slept: start again
	_offsets.append(offset)
	if _offsets.size() > WINDOW:
		_offsets.pop_front()
	_best = _offsets.min()
	var sorted := _offsets.duplicate()
	sorted.sort()
	late = sorted[int((sorted.size() - 1) * 0.95)] - _best
	var wanted := clampf(late + MARGIN, MIN_DELAY, MAX_DELAY)
	# Fall back at once when the line gets worse; creep forward when it is better.
	delay = wanted if wanted > delay else move_toward(delay, wanted, 0.02)


## Returns {state, events} for this frame, or {} before the first snapshot.
func sample(delta: float, now := Time.get_ticks_usec() / 1e6) -> Dictionary:
	if _buffer.is_empty():
		return {}
	var newest: int = _buffer.back().tick
	# Where the server is by the punctual snapshots' clock, less the delay.
	var target := now * Snapshots.TICK_RATE - _best - delay
	if _time < 0.0 or absf(target - _time) > RESYNC:
		_time = minf(target, newest)
	else:  # run a little faster or slower to close in on the target
		_time += delta * Snapshots.TICK_RATE * (1.0 + clampf((target - _time) * 0.025, -0.1, 0.1))
	_time = minf(_time, newest + GUESS)
	# Two are kept even when late, to know which way things were going.
	while _buffer.size() > 2 and _buffer[1].tick <= _time:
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


## Positions `t` of the way from `a` to `b`. Past 1 it is a guess beyond `b`,
## carried on only for what was still moving, with everything else as in `b`.
func _between(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var beyond := t > 1.0
	var out := (b if beyond else a).duplicate()
	var players := []
	for i in a.players.size():
		var p: Dictionary = a.players[i]
		var q: Dictionary = b.players[i]
		var shown: Dictionary = (q if beyond else p).duplicate()
		if absf(q.x - p.x) < TELEPORT and absf(q.z - p.z) < TELEPORT and (q.moving or not beyond):
			shown.x = lerpf(p.x, q.x, t)
			shown.z = lerpf(p.z, q.z, t)
			shown.yaw = lerp_angle(p.yaw, q.yaw, minf(t, 1.0))
		players.append(shown)
	out.players = players
	var s: Dictionary = a.sandal
	var u: Dictionary = b.sandal
	var ball: Dictionary = (u if beyond else s).duplicate()
	if s.state == u.state and s.holder == u.holder and absf(u.x - s.x) < TELEPORT and absf(u.z - s.z) < TELEPORT:
		ball.x = lerpf(s.x, u.x, t)
		ball.y = maxf(lerpf(s.y, u.y, t), 0.0)  # a guess must not sink into the ground
		ball.z = lerpf(s.z, u.z, t)
	out.sandal = ball
	if a.has("water") and b.has("water"):
		out.water = lerpf(a.water, b.water, t)
	if b.phase == a.phase:
		out.timer = lerpf(a.timer, b.timer, t)
	return out
