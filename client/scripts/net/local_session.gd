extends RefCounted
## A match against bots, simulated in this page by the Go code built to
## WebAssembly.

const Snapshots := preload("res://scripts/net/snapshots.gd")
const TICK := Snapshots.TICK

var js  # browser window object
var _acc := 0.0


func _init(window) -> void:
	js = window


## Returns {config, you, state}.
func start(team_size: int, map := "kampung") -> Dictionary:
	return _opened(js.lsNew(team_size, randi() % 1000000, map))


## The practice lesson; its state comes with a `lesson` entry.
func start_lesson() -> Dictionary:
	return _opened(js.lsLesson())


func skip_step() -> void:
	js.lsSkip()


func _opened(json: String) -> Dictionary:
	var data: Dictionary = JSON.parse_string(json)
	data.config.teamSize = int(data.config.teamSize)
	data.you = int(data.you)
	data.state = Snapshots.clean(data.state)
	_acc = 0.0
	return data


## Returns {state, events, sent} after stepping the match, or {} when it did not
## step. `sent` says that the one-shot actions in `input` have been used.
func advance(input: Dictionary, delta: float, paused: bool) -> Dictionary:
	if paused:
		return {}
	_acc = minf(_acc + delta, 0.25)
	var ticks := int(_acc / TICK)
	if ticks == 0:
		return {}
	_acc -= ticks * TICK
	var state := Snapshots.clean(JSON.parse_string(js.lsStep(JSON.stringify(input), ticks)))
	return {"state": state, "events": state.events, "sent": true}
