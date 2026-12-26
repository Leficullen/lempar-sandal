extends Control
## Thumb controls for phones: a stick that appears under the left thumb, and
## buttons by the right one. Each finger is followed on its own, so both thumbs
## work at once. LEMPAR is dragged to aim: the longer the drag, the further the
## throw. Letting go throws; letting go near the middle does not. A short tap
## that is not on a button is passed on, for the children in the field.

signal throw_released(drag: Vector2)
signal throw_cancelled
signal pass_pressed
signal dodge_pressed
signal tapped(at: Vector2)

const Ui := preload("res://scripts/art/ui_style.gd")
const STICK := 100.0  # reach of the stick
const DEAD := 30.0  # a shorter aim drag is no throw
const RANGE := 190.0  # drag beyond DEAD for the longest throw
const TAP_SLIP := 24.0  # how far a tapping finger may slide
const TAP_MS := 350
const NAMES := {"throw": "LEMPAR", "dodge": "HINDAR", "pass": "OPER", "build": "SUSUN"}
const FILLS := {"throw": Color("d99a2b"), "dodge": Color("2f66b5"), "pass": Color("3d9a52"), "build": Color("c4412f")}

var move := Vector2.ZERO
var building := false  # SUSUN is held down
var aiming := false
var aim_drag := Vector2.ZERO
var enabled := false:
	set(value):
		if value != enabled:
			enabled = value
			visible = value
			_release_all()

var _buttons := {}  # name -> shown
var _cool := 0.0  # share of the dodge still to recharge
var _fingers := {}  # finger index -> "stick" or a button name
var _taps := {}  # finger index -> [where it came down, ms, frame]; while it may be a tap
var _origin := Vector2.ZERO  # where the stick finger came down
var _aim_from := Vector2.ZERO
var _font := Ui.font()


## A drag's throw strength, 0 to 1.
static func power(drag: Vector2) -> float:
	return clampf((drag.length() - DEAD) / RANGE, 0.0, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


## Which buttons make sense right now.
func offer(throw: bool, pass_to: bool, dodge: bool, build: bool, cool: float) -> void:
	_buttons = {"throw": throw, "pass": pass_to, "dodge": dodge, "build": build}
	_cool = clampf(cool, 0.0, 1.0)
	# A button that goes away lets its finger go, without doing anything.
	for finger in _fingers.keys():
		var held: String = _fingers[finger]
		if held != "stick" and not _buttons[held]:
			_fingers.erase(finger)
			if held == "throw":
				aiming = false
			elif held == "build":
				building = false
	queue_redraw()


func _at(button: String) -> Vector2:
	match button:
		"pass":
			return size + Vector2(-330, -112)
		"build":
			return size + Vector2(-150, -330)
	return size + Vector2(-142, -148)  # LEMPAR and HINDAR never show together


func _radius(button: String) -> float:
	return {"throw": 86.0, "dodge": 82.0, "pass": 64.0, "build": 72.0}[button]


func _release_all() -> void:
	_fingers.clear()
	_taps.clear()
	move = Vector2.ZERO
	building = false
	aiming = false
	aim_drag = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:  # the fingers will not be heard from
		_release_all()


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_lift(event.index, event.canceled)
	elif event is InputEventScreenDrag:
		if _taps.has(event.index) and event.position.distance_to(_taps[event.index][0]) > TAP_SLIP:
			_taps.erase(event.index)
		match _fingers.get(event.index, ""):
			"stick":
				var pull: Vector2 = (event.position - _origin) / STICK
				move = Vector2.ZERO if pull.length() < 0.18 else pull.limit_length(1.0)
			"throw":
				aim_drag = event.position - _aim_from


func _press(finger: int, at: Vector2) -> void:
	for button in NAMES:
		if _buttons.get(button, false) and at.distance_to(_at(button)) <= _radius(button) * 1.2:
			_fingers[finger] = button
			match button:
				"throw":
					aiming = true
					aim_drag = Vector2.ZERO
					_aim_from = at
				"build":
					building = true
				"pass":
					pass_pressed.emit()
				"dodge":
					dodge_pressed.emit()
			return
	_taps[finger] = [at, Time.get_ticks_msec(), Engine.get_process_frames()]
	if at.x < size.x * 0.45 and at.y > 140.0 and not "stick" in _fingers.values():
		_fingers[finger] = "stick"
		_origin = at


func _lift(finger: int, cancelled: bool) -> void:
	if _taps.has(finger):
		var down: Array = _taps[finger]
		_taps.erase(finger)
		# A slow phone may not see the lift until the next frame, however quick.
		if not cancelled and (Time.get_ticks_msec() - down[1] <= TAP_MS
				or Engine.get_process_frames() - down[2] <= 1):
			tapped.emit(down[0])
	var held: String = _fingers.get(finger, "")
	_fingers.erase(finger)
	match held:
		"stick":
			move = Vector2.ZERO
		"build":
			building = false
		"throw":
			aiming = false
			if not cancelled and aim_drag.length() > DEAD:
				throw_released.emit(aim_drag)
			elif not cancelled:
				throw_cancelled.emit()


func _draw() -> void:
	var held := "stick" in _fingers.values()
	var base := _origin if held else Vector2(190, size.y - 170)
	var faint := 1.0 if held else 0.55
	draw_circle(base, STICK, Color(0.1, 0.06, 0.03, 0.22 * faint), true, -1.0, true)
	draw_arc(base, STICK, 0, TAU, 48, Color(1, 0.95, 0.85, 0.75 * faint), 5.0, true)
	var knob := base + move * STICK
	draw_circle(knob, 44, Color(1, 0.95, 0.85, 0.85 * faint), true, -1.0, true)
	draw_arc(knob, 44, 0, TAU, 32, Color(Ui.INK, faint), 4.0, true)
	for button in NAMES:
		if _buttons.get(button, false):
			_draw_button(button)


func _draw_button(button: String) -> void:
	var centre := _at(button)
	var radius := _radius(button)
	var down: bool = button in _fingers.values()
	var fill: Color = FILLS[button]
	if down:
		fill = fill.lightened(0.18)
		radius *= 1.06
	draw_circle(centre + Vector2(4, 7), radius, Color(0.08, 0.04, 0.01, 0.4), true, -1.0, true)
	draw_circle(centre, radius, Color(fill, 0.92), true, -1.0, true)
	draw_arc(centre, radius * 0.8, 0, TAU, 48, Color(0, 0, 0, 0.18), 4.0, true)
	draw_circle(centre, radius, Ui.INK, false, 5.0, true)
	if button == "dodge" and _cool > 0.0:  # what is left of the wait, as a wedge
		var wedge := PackedVector2Array([centre])
		for i in 25:
			var a := -PI / 2 + TAU * _cool * i / 24.0
			wedge.append(centre + Vector2(cos(a), sin(a)) * (radius - 4.0))
		if _cool > 0.02:
			draw_colored_polygon(wedge, Color(0.05, 0.03, 0.02, 0.55))
	var size_of := int(radius * 0.34)
	draw_string_outline(_font, centre + Vector2(-radius, size_of * 0.36), NAMES[button],
		HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size_of, 7, Ui.INK)
	draw_string(_font, centre + Vector2(-radius, size_of * 0.36), NAMES[button],
		HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size_of, Color("fff6e2"))
	if button == "throw":
		_draw_aim(centre, radius)


func _draw_aim(centre: Vector2, radius: float) -> void:
	var words := "tahan & geser"
	if aiming:
		var ready := aim_drag.length() > DEAD
		words = "lepas untuk melempar" if ready else "geser untuk membidik"
		if ready:
			var tip := centre + aim_drag.limit_length(DEAD + RANGE)
			var along := aim_drag.normalized()
			draw_line(centre + along * radius, tip, Ui.INK, 14.0, true)
			draw_line(centre + along * radius, tip, Color("fff3a0"), 8.0, true)
			draw_colored_polygon(PackedVector2Array([tip + along * 22.0, tip + along.orthogonal() * 16.0,
				tip - along.orthogonal() * 16.0]), Color("fff3a0"))
	var at := centre + Vector2(-150, -radius - 14)
	draw_string_outline(_font, at, words, HORIZONTAL_ALIGNMENT_CENTER, 300, 21, 7, Ui.INK)
	draw_string(_font, at, words, HORIZONTAL_ALIGNMENT_CENTER, 300, 21, Color("fff6e2"))
