extends Control
## Thumb controls for phones: a stick that appears under the left thumb, and
## buttons by the right one. Each finger is followed on its own, so both thumbs
## work at once. LEMPAR is dragged to aim: the longer the drag, the further the
## throw. Letting go throws; letting go near the middle does not. A short tap
## that is not on a button is passed on, for the children in the field.
##
## Where each control is and how big can be changed: see layout_screen.gd.

signal throw_released(drag: Vector2)
signal throw_cancelled
signal pass_pressed
signal dodge_pressed
signal grab_pressed
signal tapped(at: Vector2)

const Ui := preload("res://scripts/art/ui_style.gd")
const STICK := 100.0  # reach of the stick
const DEAD := 30.0  # a shorter aim drag is no throw
const RANGE := 190.0  # drag beyond DEAD for the longest throw
const TAP_SLIP := 24.0  # how far a tapping finger may slide
const TAP_MS := 350
const NAMES := {"throw": "LEMPAR", "dodge": "HINDAR", "pass": "OPER", "build": "SUSUN", "grab": "PEGANG"}
## Each control's place: how far its middle is from the left edge (or the right
## one, below zero) and from the bottom, and its size. LEMPAR and HINDAR
## share one, as they never show together; so do SUSUN and PEGANG.
const PLACES := {"stick": [190.0, -170.0, 1.0], "main": [-142.0, -148.0, 1.0], "pass": [-330.0, -112.0, 1.0],
	"build": [-150.0, -330.0, 1.0]}
const PLACE_OF := {"throw": "main", "dodge": "main", "pass": "pass", "build": "build", "grab": "build",
	"stick": "stick"}
const SMALLEST := 0.7
const LARGEST := 1.5
const FILLS := {"throw": Color("d99a2b"), "dodge": Color("2f66b5"), "pass": Color("3d9a52"), "build": Color("c4412f"),
	"grab": Color("d9682b")}

var layout := PLACES.duplicate(true)
var arranging := false  # shown to be moved about, not to play with
var keep_off: Array[Control] = []  # what lies over the field and takes its own taps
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
var _grab_cool := 0.0  # and of the grab
var _caught := false  # in a hold, which HINDAR gets out of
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
func offer(throw: bool, pass_to: bool, dodge: bool, build: bool, cool: float, grab := false,
		grab_cool := 0.0, caught := false) -> void:
	_buttons = {"throw": throw, "pass": pass_to, "dodge": dodge, "build": build, "grab": grab}
	_cool = clampf(cool, 0.0, 1.0)
	_grab_cool = clampf(grab_cool, 0.0, 1.0)
	_caught = caught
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


## The middle of a control, always whole on the screen.
func at(button: String) -> Vector2:
	var place: Array = layout[PLACE_OF[button]]
	var edge := Vector2.ONE * (radius_of(button) + 6.0)
	return Vector2(place[0] if place[0] >= 0.0 else size.x + place[0], size.y + place[1]).clamp(edge, size - edge)


func radius_of(button: String) -> float:
	return {"throw": 86.0, "dodge": 82.0, "pass": 64.0, "build": 72.0, "grab": 72.0, "stick": STICK}[button] \
		* layout[PLACE_OF[button]][2]


## Puts a control's middle somewhere else, measured from the nearer side.
func put(button: String, where: Vector2) -> void:
	var place: Array = layout[PLACE_OF[button]]
	place[0] = where.x if where.x < size.x / 2.0 else where.x - size.x
	place[1] = where.y - size.y
	queue_redraw()


## Takes a saved layout, keeping the usual place for whatever is wrong in it.
func set_layout(saved: Variant) -> void:
	layout = PLACES.duplicate(true)
	if saved is Dictionary:
		for spot in PLACES:
			var place = saved.get(spot)
			if place is Array and place.size() == 3 and place.all(func(n): return n is float or n is int):
				layout[spot] = [float(place[0]), float(place[1]), clampf(place[2], SMALLEST, LARGEST)]
	queue_redraw()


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
	if not enabled or arranging:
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
				var pull: Vector2 = (event.position - _origin) / radius_of("stick")
				move = Vector2.ZERO if pull.length() < 0.18 else pull.limit_length(1.0)
			"throw":
				aim_drag = event.position - _aim_from


func _press(finger: int, where: Vector2) -> void:
	for control in keep_off:
		if control.is_visible_in_tree() and control.get_global_rect().has_point(where):
			return
	for button in NAMES:
		if _buttons.get(button, false) and where.distance_to(at(button)) <= radius_of(button) * 1.2:
			_fingers[finger] = button
			match button:
				"throw":
					aiming = true
					aim_drag = Vector2.ZERO
					_aim_from = where
				"build":
					building = true
				"pass":
					pass_pressed.emit()
				"dodge":
					dodge_pressed.emit()
				"grab":
					grab_pressed.emit()
			return
	_taps[finger] = [where, Time.get_ticks_msec(), Engine.get_process_frames()]
	# The stick comes to the thumb, anywhere on its own side.
	var beside := where.x < size.x * 0.45 if at("stick").x < size.x / 2.0 else where.x > size.x * 0.55
	if beside and where.y > 140.0 and not "stick" in _fingers.values():
		_fingers[finger] = "stick"
		_origin = where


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
	var base := _origin if held else at("stick")
	var faint := 1.0 if held or arranging else 0.55
	var reach := radius_of("stick")
	draw_circle(base, reach, Color(0.1, 0.06, 0.03, 0.22 * faint), true, -1.0, true)
	draw_arc(base, reach, 0, TAU, 48, Color(1, 0.95, 0.85, 0.75 * faint), 5.0, true)
	var knob := base + move * reach
	draw_circle(knob, reach * 0.44, Color(1, 0.95, 0.85, 0.85 * faint), true, -1.0, true)
	draw_arc(knob, reach * 0.44, 0, TAU, 32, Color(Ui.INK, faint), 4.0, true)
	for button in NAMES:
		if _buttons.get(button, false):
			_draw_button(button)


func _draw_button(button: String) -> void:
	var centre := at(button)
	var radius := radius_of(button)
	var down: bool = button in _fingers.values()
	var fill: Color = FILLS[button]
	if down:
		fill = fill.lightened(0.18)
		radius *= 1.06
	draw_circle(centre + Vector2(4, 7), radius, Color(0.08, 0.04, 0.01, 0.4), true, -1.0, true)
	draw_circle(centre, radius, Color(fill, 0.92), true, -1.0, true)
	draw_arc(centre, radius * 0.8, 0, TAU, 48, Color(0, 0, 0, 0.18), 4.0, true)
	draw_circle(centre, radius, Ui.INK, false, 5.0, true)
	var waiting: float = _cool if button == "dodge" else (_grab_cool if button == "grab" else 0.0)
	if waiting > 0.0:  # what is left of the wait, as a wedge
		var wedge := PackedVector2Array([centre])
		for i in 25:
			var a := -PI / 2 + TAU * waiting * i / 24.0
			wedge.append(centre + Vector2(cos(a), sin(a)) * (radius - 4.0))
		if waiting > 0.02:
			draw_colored_polygon(wedge, Color(0.05, 0.03, 0.02, 0.55))
	var size_of := int(radius * 0.34)
	var word: String = "LEPAS" if button == "dodge" and _caught else NAMES[button]
	draw_string_outline(_font, centre + Vector2(-radius, size_of * 0.36), word,
		HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size_of, 7, Ui.INK)
	draw_string(_font, centre + Vector2(-radius, size_of * 0.36), word,
		HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size_of, Color("fff6e2"))
	if button == "throw":
		_draw_aim(centre, radius)
	elif button == "build" and arranging:
		draw_string(_font, centre + Vector2(-radius, radius * 0.45), "dan PEGANG", HORIZONTAL_ALIGNMENT_CENTER,
			radius * 2.0, int(radius * 0.21), Color("fff6e2"))


func _draw_aim(centre: Vector2, radius: float) -> void:
	if arranging:  # inside, as a neighbour may be close
		draw_string(_font, centre + Vector2(-radius, radius * 0.45), "dan HINDAR", HORIZONTAL_ALIGNMENT_CENTER,
			radius * 2.0, int(radius * 0.21), Color("fff6e2"))
		return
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
	var above := centre + Vector2(-150, -radius - 14)
	draw_string_outline(_font, above, words, HORIZONTAL_ALIGNMENT_CENTER, 300, 21, 7, Ui.INK)
	draw_string(_font, above, words, HORIZONTAL_ALIGNMENT_CENTER, 300, 21, Color("fff6e2"))
