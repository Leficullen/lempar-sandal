extends RefCounted
## The things that stand in the school yard, built in code like art/props.gd.
## Every building, name and badge here is made up.

const Props := preload("res://scripts/art/props.gd")
const CREAM := Color("f1e4bd")
const GREEN := Color("2f7a57")
const TILE := Color("b4522f")
const ROOM := 4.6  # one classroom's width


## One classroom, door on the left of its front, facing +Z: louvred windows under
## air bricks, a tiled roof over the veranda, and what the pupils leave outside.
static func classroom(s, l, office: bool, number := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var d := 2.6
	var top := 2.35
	var ridge := 3.6
	var w := ROOM
	var front := d / 2.0
	var glass := Color("3f6272")
	s.box(Vector3(0, 0.16, 0.35), Vector3(w, 0.32, d + 0.9), Color("a7a097"), 0.04)  # raised floor and veranda
	s.box(Vector3(0, 0.325, front + 0.42), Vector3(w, 0.02, 0.78), Color("b9604a"), 0.0)  # red floor tiles
	for i in 9:
		s.box(Vector3(-w / 2.0 + (i + 0.5) * w / 9.0, 0.337, front + 0.42), Vector3(0.02, 0.004, 0.78), Color("8f4636"), 0.0)
	s.box(Vector3(-1.35, 0.08, front + 0.98), Vector3(1.3, 0.16, 0.34), Color("bdb6aa"), 0.03)  # a step
	s.box(Vector3(0, top / 2.0 + 0.2, 0), Vector3(w, top - 0.25, d), CREAM, 0.03)
	s.box(Vector3(0, 0.62, front + 0.01), Vector3(w, 0.62, 0.04), GREEN, 0.0)  # painted skirting
	s.box(Vector3(0, 0.95, front + 0.015), Vector3(w, 0.05, 0.05), GREEN.darkened(0.25), 0.0)
	for face in [-1.0, 1.0]:
		var eave := Vector3(0, top - 0.02, face * (front + (0.85 if face > 0 else 0.3)))
		var peak := Vector3(0, ridge, 0)
		var slope := peak - eave
		var tilt := Basis(Vector3.RIGHT, atan2(slope.y, absf(slope.z)) * face)
		var rows := 8
		for i in rows:
			var at := eave.lerp(peak, (i + 0.5) / rows)
			s.box(at, Vector3(w + 0.02, 0.09, slope.length() / rows + 0.05), TILE.darkened(0.1 if i % 2 else 0.0), 0.0, tilt)
			if face < 0.0:
				continue
			for n in 15:  # pan tiles, a few of them newer
				var tile := TILE.lightened(0.09)
				if rng.randf() < 0.1:
					tile = Color("cf7a4a")
				elif rng.randf() < 0.08:
					tile = TILE.darkened(0.22)
				_pan_tile(l, at + tilt * Vector3(-w / 2.0 + (n + 0.5) * w / 15.0, 0.04, 0.01), tilt,
					slope.length() / rows + 0.03, tile)
	s.rod(Vector3(-w / 2.0, ridge + 0.05, 0), Vector3(w / 2.0, ridge + 0.05, 0), 0.09, TILE.darkened(0.25))
	s.box(Vector3(0, top - 0.06, front + 0.86), Vector3(w, 0.16, 0.05), Props.WHITE, 0.0)  # the eave's board
	for x in [-w / 2.0 + 0.12, w / 2.0 - 0.12]:
		s.box(Vector3(x, 1.25, front + 0.68), Vector3(0.14, 1.9, 0.14), GREEN, 0.02)
		s.box(Vector3(x, 0.44, front + 0.68), Vector3(0.24, 0.24, 0.24), Props.WHITE, 0.02)
	# Two panelled doors, one ajar, and the air bricks over them.
	var door := Vector3(-1.35, 0.33, front)
	s.box(door + Vector3(0, 0.82, 0.02), Vector3(0.98, 1.64, 0.08), Props.WHITE, 0.02)
	s.box(door + Vector3(0, 0.79, 0.045), Vector3(0.82, 1.52, 0.04), Color("2c2620"), 0.0)
	for side in [-1.0, 1.0]:
		var swing := Basis(Vector3.UP, 0.0 if side < 0 else 0.55)
		var hinge := door + Vector3(side * 0.41, 0.79, 0.07)
		s.box(hinge + swing * Vector3(-side * 0.2, 0, 0), Vector3(0.4, 1.52, 0.05), GREEN.darkened(0.1), 0.015, swing)
		for y in [0.36, -0.36]:
			s.box(hinge + swing * Vector3(-side * 0.2, y, 0.028), Vector3(0.26, 0.54, 0.02), GREEN.darkened(0.3), 0.0, swing)
		s.blob(hinge + swing * Vector3(-side * 0.36, 0.0, 0.05), Vector3.ONE * 0.028, Color("e0b23c"), 0.0, 8, 6)
	for x in ([0.65] if office else [0.15, 1.35]):
		var at := Vector3(x, 1.4, front + 0.02)
		var wide: float = 1.9 if office else 0.98
		s.box(at, Vector3(wide, 0.8, 0.08), Props.WHITE, 0.02)
		s.box(at + Vector3(0, 0, 0.03), Vector3(wide - 0.14, 0.66, 0.05), glass, 0.0)
		for i in 5:  # louvres, tipped open
			s.box(at + Vector3(0, -0.26 + i * 0.13, 0.075), Vector3(wide - 0.14, 0.1, 0.012), Color("9fc3cc"), 0.0,
				Basis(Vector3.RIGHT, -0.65))
		for i in (3 if office else 1):
			var middle := (i - (1 if office else 0)) * (0.48 if office else 0.0)
			s.box(at + Vector3(middle, 0, 0.1), Vector3(0.045, 0.72, 0.03), Props.WHITE, 0.0)
		s.box(at + Vector3(0, -0.44, 0.07), Vector3(wide + 0.12, 0.06, 0.16), GREEN.darkened(0.1), 0.015)
		for i in int(wide / 0.24):  # air bricks
			var brick := Vector3(x + (i - (int(wide / 0.24) - 1) / 2.0) * 0.24, 1.96, front + 0.02)
			s.box(brick, Vector3(0.2, 0.2, 0.04), Props.WHITE, 0.0)
			s.box(brick + Vector3(0, 0, 0.022), Vector3(0.11, 0.11, 0.01), Color("5b5148"), 0.0, Basis(Vector3.BACK, PI / 4))
	# The shoe rack by the door: shoes stay outside.
	var rack := Vector3(-0.42, 0.33, front + 0.24)
	if not office:
		for y in [0.1, 0.36]:
			s.box(rack + Vector3(0, y, 0), Vector3(0.62, 0.035, 0.26), Props.WOOD, 0.0)
			for i in 3:
				var paint: Color = [Color("2b2b30"), Color("f4f2ec"), Color("c8372b"), Color("2f6fd1")][rng.randi() % 4]
				for side in [-0.042, 0.042]:
					s.blob(rack + Vector3(-0.2 + i * 0.2 + side, y + 0.05, 0.02), Vector3(0.036, 0.04, 0.1), paint, 0.0, 6, 4)
		for x in [-0.3, 0.3]:
			s.box(rack + Vector3(x, 0.22, 0), Vector3(0.035, 0.44, 0.26), Props.WOOD_DARK, 0.0)
	# A notice board or the teachers' bench, and plants along the veranda.
	if office:
		s.box(Vector3(0.7, 0.62, front + 0.32), Vector3(1.3, 0.06, 0.32), Props.WOOD, 0.015)
		for x in [0.18, 1.22]:
			s.box(Vector3(x, 0.47, front + 0.32), Vector3(0.07, 0.28, 0.28), Props.WOOD_DARK, 0.0)
	for x in ([-2.0, 1.85] if number % 2 else [1.72]):
		Props._pot(s, l, Vector3(x, 0.33, front + 0.42), rng)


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


## A clump of leafy balls, clipped by the caretaker but not lately. The small ones
## of the flower beds are many and far off: a leaf there is two triangles, not
## twelve.
static func bush(s, l, at: Vector3, size: float, rng: RandomNumberGenerator, flower := false) -> void:
	var greens := [Color("3f7a2e"), Color("54933a"), Color("72ac42")]
	var tone := rng.randi() % 3
	var core: Color = greens[tone].darkened(0.22)
	var small := size < 0.4
	var clumps := [[Vector3(0, 0.78, 0), 0.8], [Vector3(-0.5, 0.52, 0.22), 0.6], [Vector3(0.48, 0.55, 0.26), 0.58],
		[Vector3(0.06, 0.5, -0.45), 0.6]]
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	if small:
		clumps = [[Vector3(0, 0.66, 0), 0.82], [Vector3(-0.5, 0.45, 0.1), 0.6], [Vector3(0.5, 0.48, 0.05), 0.6]]
	for i in clumps.size():
		var middle: Vector3 = at + turn * clumps[i][0] * size
		var r: float = clumps[i][1] * size
		if small:
			l.blob(middle, Vector3(r, r * 0.85, r) * 0.9, core, 0.12, 7, 4)
		else:
			s.blob(middle, Vector3(r, r * 0.85, r) * 0.9, core, 0.12, 9, 6)
		var leaves := int(6.0 + r * 78.0)
		for n in leaves:  # spread evenly over the ball, pointing out and down
			var up := 1.0 - (n + 0.5) * 1.5 / leaves
			var a := n * 2.4 + rng.randf() * 0.5
			var out := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
			var side := out.cross(Vector3.UP).normalized()
			var along := out * 0.7 + side * rng.randf_range(-0.6, 0.6) + Vector3.DOWN * 0.15
			var length := (0.09 + size * 0.2) * rng.randf_range(0.8, 1.2)
			var green := (greens[tone] as Color).lightened(0.1 * maxf(up, 0.0) + rng.randf() * 0.07)
			if small:
				_leaflet(l, middle + out * r * 0.8, along, out, length, 0.07 + size * 0.17, green)
			else:
				l.leaf(middle + out * r * 0.8, along, out + Vector3.UP, length, 0.07 + size * 0.17, green, 0.25, 0.08, 0.3, 4)
	if flower:
		var petal: Color = [Color("e8564a"), Color("f2c230"), Color("f7f3e8"), Color("e87fae")][rng.randi() % 4]
		for i in 6:
			var a := TAU * (i + rng.randf() * 0.6) / 6.0
			var out := Vector3(cos(a), rng.randf_range(0.5, 1.3), sin(a)).normalized()
			var heart: Vector3 = at + Vector3(0, size * 0.65, 0) + out * size * 1.05
			var side := out.cross(Vector3.UP).normalized()
			for n in 5:
				_leaflet(l, heart, side.rotated(out, TAU * n / 5.0) + out * 0.25, out, 0.08, 0.075, petal)
			var middle := []
			for n in 5:
				middle.append(heart + out * 0.024 + side.rotated(out, TAU * n / 5.0) * 0.022)
			l.face(middle, out, Color("e0a52c"), 0.08)


## A leaf or petal as one flat diamond, widest past its middle.
static func _leaflet(l, from: Vector3, along: Vector3, up: Vector3, length: float, width: float, color: Color) -> void:
	along = along.normalized()
	var side := along.cross(up).normalized() * width / 2.0
	var wide := from + along * length * 0.55
	l.face([from, wide - side, from + along * length, wide + side], side.cross(along).normalized(), color, 0.08)


## One raised row of pan tiles: its top and two sides, all that is ever seen.
static func _pan_tile(l, at: Vector3, tilt: Basis, length: float, color: Color) -> void:
	var end := tilt * Vector3(0, 0, length / 2.0)
	var spots := [tilt * Vector3(-0.075, 0, 0), tilt * Vector3(-0.045, 0.045, 0), tilt * Vector3(0.045, 0.045, 0),
		tilt * Vector3(0.075, 0, 0)]
	var normals := [tilt * Vector3(-0.83, 0.55, 0), tilt * Vector3.UP, tilt * Vector3(0.83, 0.55, 0)]
	for i in 3:
		l.face([at + spots[i] - end, at + spots[i + 1] - end, at + spots[i + 1] + end, at + spots[i] + end], normals[i],
			color.darkened(0.0 if i == 1 else 0.22))


## A water tank on a brick base, as wide as the game's circle (0.8 m).
static func water_tank(s) -> void:
	var orange := Color("e07b2c")
	s.lathe(Vector3.ZERO, [[0.0, 0.0, Color("a7a097")], [0.8, 0.0, Color("a7a097")], [0.8, 0.5, Color("bdb6aa")],
		[0.74, 0.56, Color("bdb6aa")], [0.0, 0.56, Color("bdb6aa")]], 24)
	var wall := [[0.0, 0.56, orange], [0.66, 0.56, orange]]
	for i in 5:  # ribbed, as they are
		var y := 0.66 + i * 0.26
		wall.append_array([[0.7, y, orange], [0.7, y + 0.14, orange], [0.65, y + 0.2, orange.darkened(0.18)]])
	wall.append_array([[0.66, 1.98, orange], [0.3, 2.2, orange], [0.27, 2.21, orange.darkened(0.25)],
		[0.27, 2.32, orange.darkened(0.25)], [0.0, 2.34, orange.darkened(0.25)]])
	s.lathe(Vector3.ZERO, wall, 24)
	s.rod(Vector3(0.1, 0.72, 0.68), Vector3(0.1, 0.72, 0.92), 0.035, Color("8a9299"))  # the tap
	s.rod(Vector3(0.1, 0.74, 0.88), Vector3(0.1, 0.6, 0.88), 0.03, Color("8a9299"))


## Class chairs out of use, one upon the other.
static func chair_pile(s) -> void:
	var seat := Color("b9793f")
	var steel := Color("39424a")
	for i in 4:
		var turn := Basis(Vector3.UP, [0.1, 0.22, -0.05, 0.14][i])
		var y := 0.42 + i * 0.2
		var lean := Vector3(0.02 * i, 0, 0)
		s.box(lean + Vector3(0, y, 0), Vector3(0.6, 0.06, 0.56), seat.darkened(0.08 * (i % 2)), 0.02, turn)
		s.box(lean + turn * Vector3(0, y + 0.38, -0.27), Vector3(0.6, 0.2, 0.05), seat, 0.02, turn)
		for x in [-0.27, 0.27]:
			s.rod(lean + turn * Vector3(x, y, -0.27), lean + turn * Vector3(x, y + 0.46, -0.28), 0.022, steel)
			for z in [-0.25, 0.25]:
				var foot := 0.0 if i == 0 else y - 0.17
				s.rod(lean + turn * Vector3(x, y, z), lean + turn * Vector3(x, foot, z), 0.022, steel)
