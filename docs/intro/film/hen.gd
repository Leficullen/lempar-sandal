extends Node3D
## A kampung hen. She walks on planted feet while her head holds still and then
## darts ahead, scratches and pecks, and when frightened crouches, leaps and
## beats her wings feather by feather. Faces +X; every call poses her afresh.

const MeshKit := preload("res://scripts/art/meshkit.gd")
const E := preload("ease.gd")
const BROWN := Color("a4502a")
const DARK := Color("33201f")
const GOLD := Color("d98a3c")
const LEG := Color("d9a03a")
const STEP := 0.115  # how far each foot goes
const FEATHERS := 9

var _body := Node3D.new()
var _head := Node3D.new()
var _neck: MeshInstance3D
var _tail: Array[Node3D] = []
var _wings := []
var _legs := []


func _init() -> void:
	add_child(_body)
	add_child(_head)
	var body := MeshKit.new()
	body.blob(Vector3(-0.005, 0, 0), Vector3(0.135, 0.095, 0.092), BROWN, 0.0, 22, 14, Basis(Vector3.BACK, 0.16))
	body.blob(Vector3(0.075, 0.018, 0), Vector3(0.078, 0.082, 0.072), GOLD.darkened(0.18), 0.0, 18, 12)
	body.blob(Vector3(-0.092, 0.030, 0), Vector3(0.075, 0.048, 0.050), BROWN, 0.0, 18, 11, Basis(Vector3.BACK, -0.45))
	for side in [-1.0, 1.0]:
		body.blob(Vector3(0.0, -0.062, side * 0.042), Vector3(0.050, 0.052, 0.036), BROWN.lightened(0.06), 0.0, 14, 9)
	body.node(_body, 0.0035)
	for i in 9:
		var feather := MeshKit.new()
		feather.leaf(Vector3.ZERO, Vector3(-1, 0.0, 0), Vector3(0, 0, 1), 0.20 - absf(i - 4) * 0.010, 0.055, DARK.lightened(0.05 * (i % 2)), 0.45, 0.0)
		var holder := Node3D.new()
		_body.add_child(holder)
		feather.node(holder, 0.0025)
		_tail.append(holder)
	var first := MeshKit.new()
	first.tube([Vector3.ZERO, Vector3.UP], [0.05, 0.03], GOLD)
	_neck = first.node(self, 0.003)
	var head := MeshKit.new()
	head.blob(Vector3.ZERO, Vector3(0.041, 0.037, 0.033), GOLD, 0.0, 18, 12)
	head.tube([Vector3(0.030, 0.0, 0), Vector3(0.055, -0.004, 0), Vector3(0.076, -0.015, 0)], [0.017, 0.011, 0.002], Color("e8b23a"))
	for i in 4:
		head.blob(Vector3(0.028 - i * 0.017, 0.040 - absf(i - 1.4) * 0.005, 0), Vector3(0.012, 0.019, 0.006), Color("d5302a"), 0.0, 10, 7)
	for side in [-1.0, 1.0]:
		head.blob(Vector3(0.030, -0.034, side * 0.010), Vector3(0.009, 0.019, 0.007), Color("d5302a"), 0.0, 10, 7)
		head.blob(Vector3(0.016, 0.009, side * 0.0295), Vector3(0.0105, 0.0105, 0.005), Color("f2a93a"), 0.0, 12, 8)
		head.blob(Vector3(0.0175, 0.009, side * 0.0325), Vector3(0.0065, 0.0065, 0.004), Color("0e080a"), 0.0, 10, 7)
	head.node(_head, 0.0025)
	for side in [-1.0, 1.0]:
		var wing := {"side": side, "root": Node3D.new(), "quills": []}
		_body.add_child(wing.root)
		wing.root.position = Vector3(0.055, 0.035, side * 0.076)
		var cover := MeshKit.new()
		cover.blob(Vector3(-0.055, -0.008, side * 0.008), Vector3(0.078, 0.052, 0.020), BROWN.darkened(0.10), 0.0, 16, 10, Basis(Vector3.BACK, 0.18))
		wing.cover = cover.node(wing.root, 0.003)
		for i in FEATHERS:
			var quill := MeshKit.new()
			quill.leaf(Vector3.ZERO, Vector3(-1, 0, 0), Vector3.UP, 0.155 + 0.095 * i / (FEATHERS - 1.0), 0.062, BROWN.lerp(DARK, 0.15 + 0.6 * i / (FEATHERS - 1.0)), 0.10, 0.0)
			var holder := Node3D.new()
			wing.root.add_child(holder)
			quill.node(holder, 0.0025)
			wing.quills.append(holder)
		_wings.append(wing)
		var leg := {"side": side, "shin": Node3D.new(), "foot": Node3D.new()}
		add_child(leg.shin)
		add_child(leg.foot)
		var shin := MeshKit.new()
		shin.tube([Vector3.ZERO, Vector3(0, 0, -0.5), Vector3(0, 0, -1)], [0.009, 0.0065, 0.007], LEG, 8)
		shin.node(leg.shin, 0.0)
		var foot := MeshKit.new()
		for a in [-0.55, 0.0, 0.55, PI]:
			var long := 0.045 if a < 3.0 else 0.020
			foot.tube([Vector3(0, 0.006, 0), Vector3(cos(a) * long * 0.6, 0.007, sin(a) * long * 0.6), Vector3(cos(a) * long, 0.002, sin(a) * long)], [0.0065, 0.005, 0.002], LEG, 7)
		foot.node(leg.foot, 0.0015)
		_legs.append(leg)
	scale = Vector3.ONE * 1.15


## at, yaw      where she stands, degrees round from +X
## walked       how far she has walked, which moves her feet and her head
## peck         1 with her beak to the ground
## look, tilt   where her head turns, radians
## crouch       1 when gathered to leap
## open, beat   how far her wings are out, and where they are in a beat
## pitch        her body tipped up
## air          1 with her feet off the ground
## scratch      -1 to 1, one foot raking back and then the other
## fright       1 with her neck stretched and her feathers up
func pose(at: Vector3, yaw: float, more := {}) -> void:
	position = at
	rotation = Vector3(0, deg_to_rad(yaw), 0)
	var walked: float = more.get("walked", 0.0) / scale.x
	var peck: float = more.get("peck", 0.0)
	var crouch: float = more.get("crouch", 0.0)
	var open: float = more.get("open", 0.0)
	var beat: float = more.get("beat", 0.0)
	var air: float = more.get("air", 0.0)
	var fright: float = more.get("fright", 0.0)
	var scratch: float = more.get("scratch", 0.0)
	var stroke := sin(beat) * open
	var paces := walked / STEP
	var lift := absf(sin(paces * PI)) * 0.006
	_body.position = Vector3(0.012 * peck, 0.205 + lift - 0.055 * crouch - 0.012 * peck + stroke * -0.018 * air, 0)
	var lean: float = more.get("pitch", 0.0) - 0.48 * peck + 0.10 * crouch + 0.12 * fright * (1.0 - air)
	_body.rotation = Vector3(sin(paces * PI) * 0.05 * (1.0 - air), sin(paces * PI) * 0.04, lean)

	# The head keeps its place in the world while the body goes under it, then darts on.
	var f := fposmod(paces, 1.0)
	var dart := lerpf(0.5, -0.5, f / 0.72) if f < 0.72 else lerpf(-0.5, 0.5, E.curve((f - 0.72) / 0.28, "smooth"))
	var moving := clampf(absf(more.get("pace", 1.0 if walked > 0.0 else 0.0)), 0.0, 1.0)
	var up := Vector3(0.135 + 0.02 * fright, 0.325 + 0.045 * fright - 0.05 * crouch, 0)
	up += Vector3(dart * STEP * 0.62 * moving, 0, 0)
	up = up.lerp(Vector3(0.225, 0.040, 0.0), peck)
	up += Vector3(0.03 * air, stroke * -0.012 - 0.02 * air, 0)
	_head.position = up
	_head.rotation = Vector3(more.get("tilt", 0.0), more.get("look", 0.0), -1.15 * peck + 0.10 * fright)
	var chest := _body.transform * Vector3(0.070, 0.045, 0)
	var nape := up + _head.basis * Vector3(-0.012, -0.012, 0)
	var bow := (nape - chest).length() * 0.45
	var points := []
	var radii := []
	for i in 9:
		var u := i / 8.0
		points.append(chest.bezier_interpolate(chest + (_body.basis * Vector3(0.45, 0.9, 0)).normalized() * bow, nape - (_head.basis * Vector3(0.25, 1, 0)).normalized() * bow * 0.8, nape, u))
		radii.append(lerpf(0.062, 0.031, pow(u, 0.75)) * (1.0 + 0.12 * fright))
	var k := MeshKit.new()
	k.tube(points, radii, GOLD, 16)
	_neck.mesh = k.mesh()

	var fan: float = more.get("fan", 0.0) + 0.7 * open + 0.3 * fright
	for i in _tail.size():
		var s := (i - 4) / 4.0
		_tail[i].position = Vector3(-0.115, 0.045, s * 0.014)
		_tail[i].rotation = Vector3(s * 0.4, -s * (0.20 + 0.45 * fan), -(0.95 - absf(s) * 0.28 + 0.15 * sin(beat + 1.0) * open))

	for wing in _wings:
		var side: float = wing.side
		# Down hard with the feathers flat, up with them drawn in.
		var draw := open * (1.0 - 0.30 * maxf(0.0, cos(beat)))
		wing.root.rotation = Vector3(side * (0.15 - sin(beat) * 0.95) * open, -side * 0.25 * open, 0.0)
		(wing.cover as Node3D).scale = Vector3(1.0, 1.0 - 0.35 * open, 1.0)
		for i in FEATHERS:
			var u := i / (FEATHERS - 1.0)
			var folded := Basis(Vector3.UP, -side * (0.16 + 0.012 * i)) * Basis(Vector3.BACK, 0.02 + 0.040 * i) * Basis(Vector3.RIGHT, side * 1.25)
			var away := lerpf(0.25, 1.75, pow(u, 0.8))
			var bend := -side * sin(beat - 0.9 * u) * 0.35 * u
			var spread := Basis(Vector3.RIGHT, bend) * Basis(Vector3.UP, side * away)
			var quill: Node3D = wing.quills[i]
			quill.transform = Transform3D(Basis(folded.get_rotation_quaternion().slerp(spread.get_rotation_quaternion(), draw)),
				Vector3(-0.030 - 0.006 * i, -0.008 + 0.003 * i, side * (0.012 + 0.0018 * i)).lerp(Vector3(-0.045 + 0.050 * u, 0, side * (0.015 + 0.115 * u)), draw))

	for leg in _legs:
		var side: float = leg.side
		var mine := paces / 2.0 + (0.5 if side > 0.0 else 0.0)
		var g := fposmod(mine, 1.0)
		var ahead := lerpf(0.5, -0.5, g / 0.6) if g < 0.6 else lerpf(-0.5, 0.5, E.curve((g - 0.6) / 0.4, "smooth"))
		var high := 0.0 if g < 0.6 else sin((g - 0.6) / 0.4 * PI) * 0.045
		var foot := Vector3(0.005 + ahead * STEP * 1.25 * moving, high * moving, side * 0.040)
		var rake := maxf(0.0, scratch * side)
		foot += Vector3(-0.075 * rake + 0.03 * sin(rake * PI), 0.035 * sin(rake * PI), 0)
		foot = foot.lerp(Vector3(-0.055 + 0.02 * sin(beat * 0.5 + side), 0.045, side * 0.036), air)
		var hip := _body.transform * Vector3(-0.004, -0.095, side * 0.042)
		var ankle := foot + Vector3(0, 0.008, 0)
		var reach := ankle - hip
		(leg.shin as Node3D).transform = Transform3D(Basis.looking_at(reach.normalized(), Vector3.RIGHT).scaled_local(Vector3(1, 1, reach.length())), hip)
		(leg.foot as Node3D).position = foot
		(leg.foot as Node3D).rotation = Vector3(0, 0, -0.9 * air - high * 9.0 * moving)
