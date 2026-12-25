extends RefCounted
## The things that stand in the school yard, built in code like art/props.gd.
## Every building, name and badge here is made up.

const Props := preload("res://scripts/art/props.gd")
const CREAM := Color("f1e4bd")
const GREEN := Color("2f7a57")
const TILE := Color("b4522f")
const ROOM := 4.6  # one classroom's width


## One classroom, door on the left of its front, facing +Z.
static func classroom(s, office: bool) -> void:
	var d := 2.6
	var top := 2.35
	var ridge := 3.6
	var w := ROOM
	s.box(Vector3(0, 0.16, 0.35), Vector3(w, 0.32, d + 0.9), Color("a7a097"), 0.04)  # raised floor and veranda
	s.box(Vector3(0, top / 2.0 + 0.2, 0), Vector3(w, top - 0.25, d), CREAM, 0.03)
	s.box(Vector3(0, 0.62, d / 2.0 + 0.01), Vector3(w, 0.62, 0.04), GREEN, 0.0)  # painted skirting
	for face in [-1.0, 1.0]:
		var eave := Vector3(0, top - 0.02, face * (d / 2.0 + (0.85 if face > 0 else 0.3)))
		var peak := Vector3(0, ridge, 0)
		var slope := peak - eave
		var tilt := Basis(Vector3.RIGHT, atan2(slope.y, absf(slope.z)) * face)
		for i in 7:
			s.box(eave.lerp(peak, (i + 0.5) / 7.0), Vector3(w + 0.02, 0.09, slope.length() / 7.0 + 0.05),
				TILE.darkened(0.1 if i % 2 else 0.0), 0.02, tilt)
	s.rod(Vector3(-w / 2.0, ridge + 0.05, 0), Vector3(w / 2.0, ridge + 0.05, 0), 0.09, TILE.darkened(0.25))
	for x in [-w / 2.0 + 0.12, w / 2.0 - 0.12]:
		s.box(Vector3(x, 1.15, d / 2.0 + 0.68), Vector3(0.14, 1.8, 0.14), GREEN, 0.02)
	var door := Vector3(-1.35, 0.3, d / 2.0)
	s.box(door + Vector3(0, 0.82, 0.02), Vector3(0.98, 1.64, 0.08), Props.WHITE, 0.02)
	for side in [-1.0, 1.0]:
		s.box(door + Vector3(side * 0.21, 0.79, 0.07), Vector3(0.4, 1.52, 0.05), GREEN.darkened(0.1), 0.015)
		s.blob(door + Vector3(side * 0.05, 0.8, 0.12), Vector3.ONE * 0.025, Color("e0b23c"), 0.0, 8, 6)
	for x in ([0.65] if office else [0.15, 1.35]):
		var at := Vector3(x, 1.35, d / 2.0 + 0.02)
		var wide: float = 1.9 if office else 0.95
		s.box(at, Vector3(wide, 0.86, 0.08), Props.WHITE, 0.02)
		s.box(at + Vector3(0, 0, 0.03), Vector3(wide - 0.14, 0.72, 0.05), Color("3f6272"), 0.01)
		var x0 := -wide / 2.0 + 0.3
		while x0 < wide / 2.0:
			s.box(at + Vector3(x0, 0, 0.065), Vector3(0.04, 0.72, 0.03), Props.WHITE, 0.0)
			x0 += 0.3
		s.box(at + Vector3(0, 0, 0.065), Vector3(wide - 0.14, 0.04, 0.03), Props.WHITE, 0.0)


static func hoop(s) -> void:  # mouth toward +Z
	s.box(Vector3(0, 1.5, -0.25), Vector3(0.14, 3.0, 0.14), Color("3a6ea5"), 0.03)
	s.box(Vector3(0, 2.85, -0.12), Vector3(1.3, 0.85, 0.07), Props.WHITE, 0.02)
	s.box(Vector3(0, 2.78, -0.07), Vector3(0.46, 0.34, 0.02), Props.RED, 0.0)
	s.box(Vector3(0, 2.78, -0.055), Vector3(0.38, 0.26, 0.02), Props.WHITE, 0.0)
	s.torus(Vector3(0, 2.6, 0.22), Basis(Vector3.RIGHT, PI / 2), 0.25, 0.025, Color("e8742c"), 20, 6)
	for i in 10:
		var a := TAU * i / 10.0
		s.rod(Vector3(cos(a) * 0.25, 2.6, 0.22 + sin(a) * 0.25), Vector3(cos(a) * 0.15, 2.25, 0.22 + sin(a) * 0.15), 0.007, Props.WHITE, 4)


static func bell_post(s) -> void:
	for x in [-0.35, 0.35]:
		s.box(Vector3(x, 0.9, 0), Vector3(0.1, 1.8, 0.1), Props.WOOD_DARK, 0.02)
	s.box(Vector3(0, 1.82, 0), Vector3(0.95, 0.12, 0.14), Props.WOOD_DARK, 0.02)
	s.lathe(Vector3(0, 1.3, 0), [[0.0, 0.42, Color("c99a3a")], [0.12, 0.4, Color("d8aa42")], [0.17, 0.2, Color("d8aa42")],
		[0.24, 0.0, Color("b98a2e")], [0.18, 0.0, Color("7a5a1e")], [0.0, 0.02, Color("7a5a1e")]], 16)


static func basin(s) -> void:  # a wash stand with taps
	s.box(Vector3(0, 0.55, 0), Vector3(2.2, 0.18, 0.55), Color("9fc4d6"), 0.05)
	for x in [-0.9, 0.9]:
		s.box(Vector3(x, 0.25, 0), Vector3(0.18, 0.5, 0.4), Color("cfd8dc"), 0.02)
	s.box(Vector3(0, 0.9, -0.25), Vector3(2.2, 0.55, 0.08), Props.WHITE, 0.02)
	for x in [-0.7, 0.0, 0.7]:
		s.rod(Vector3(x, 0.92, -0.2), Vector3(x, 0.92, 0.02), 0.028, Color("b9c2c8"), 8)
		s.rod(Vector3(x, 0.92, 0.02), Vector3(x, 0.83, 0.02), 0.022, Color("b9c2c8"), 8)


static func bush(s, l, at: Vector3, size: float, rng: RandomNumberGenerator, flower := false) -> void:
	var green: Color = [Color("3f7a2e"), Color("54933a"), Color("72ac42")][rng.randi() % 3]
	s.blob(at + Vector3(0, size * 0.7, 0), Vector3(size, size * 0.8, size), green, 0.18, 10, 7)
	if flower:
		for i in 7:
			var a := rng.randf() * TAU
			s.blob(at + Vector3(cos(a) * size * 0.75, size * rng.randf_range(0.8, 1.3), sin(a) * size * 0.75),
				Vector3.ONE * 0.05, [Color("e8564a"), Color("f2c230"), Color("f7f3e8")][rng.randi() % 3], 0.0, 6, 5)
