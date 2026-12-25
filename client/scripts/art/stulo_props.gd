extends RefCounted
## The furniture of Stulo Pacil, the student lounge, built from MeshKit shapes.

const WALL := Color("eeeae0")
const FRAME := Color("f6f4ec")
const WOOD := Color("a9703f")
const LEG := Color("b98652")
const RATTAN := Color("c99a62")
const PEBBLE := Color("e9e6dc")
const GLASS := [Color("cfe0c4"), Color("dce8d2"), Color("bdd3b0"), Color("e7eee0"), Color("a9c59a")]
const GREENS := [Color("2f6b2b"), Color("47883a"), Color("63a23f"), Color("1f5330")]


## Louvred glass in a white frame, along +X from the origin, facing +Z.
static func window_wall(s, l, width: float, height: float, rng: RandomNumberGenerator) -> void:
	s.box(Vector3(width / 2, 0.2, 0), Vector3(width, 0.4, 0.2), WALL, 0.02)
	var cols := int(ceil(width / 1.15))
	var rows := int(round((height - 0.4) / 0.42))
	var cw := width / cols
	var rh := (height - 0.4) / rows
	for c in cols:
		for r in rows:
			var at := Vector3((c + 0.5) * cw, 0.4 + (r + 0.5) * rh, -0.04)
			s.box(at, Vector3(cw - 0.05, rh - 0.1, 0.03), GLASS[rng.randi() % GLASS.size()], 0.0,
				Basis(Vector3.RIGHT, -0.22))
		s.box(Vector3(c * cw, 0.4 + (height - 0.4) / 2, 0.02), Vector3(0.07, height - 0.4, 0.08), FRAME, 0.0)
	for r in rows + 1:
		s.box(Vector3(width / 2, 0.4 + r * rh, 0.03), Vector3(width, 0.05, 0.06), FRAME, 0.0)
	# Black troughs on top, spilling creepers.
	var x := 0.6
	while x < width - 0.4:
		s.box(Vector3(x, height + 0.14, 0.02), Vector3(1.05, 0.24, 0.3), Color("1f1f22"), 0.04)
		for i in 9:
			var from := Vector3(x + rng.randf_range(-0.45, 0.45), height + 0.26, 0.16)
			var drop := rng.randf_range(0.15, 0.75)
			for j in int(drop / 0.11):
				l.leaf(from + Vector3(sin(j * 2.0) * 0.04, -j * 0.11, 0.03), Vector3(rng.randf_range(-1, 1), -0.4, 0.3).normalized(),
					Vector3.BACK, 0.13, 0.07, GREENS[rng.randi() % 3], 0.2, 0.1)
		x += 1.3


static func pillar(s, height: float) -> void:
	s.box(Vector3(0, height / 2, 0), Vector3(0.62, height, 0.62), WALL, 0.03)


## The glass roof's lowest beam and the rafters running back from it.
static func roof_edge(s, width: float) -> void:
	s.box(Vector3(width / 2, 0, 0), Vector3(width, 0.2, 0.22), Color("ddd6c6"), 0.02)
	var x := 0.0
	while x <= width:
		s.rod(Vector3(x, 0.05, 0), Vector3(x, 0.55, -1.5), 0.055, Color("ddd6c6"))
		x += 1.9
	s.rod(Vector3(0, 0.55, -1.5), Vector3(width, 0.55, -1.5), 0.05, Color("ddd6c6"))


## A dark ceiling fan hanging from where it is placed.
static func fan(s) -> void:
	var dark := Color("2c2622")
	s.rod(Vector3(0, 0.1, 0), Vector3(0, -0.35, 0), 0.03, dark)
	s.blob(Vector3(0, -0.42, 0), Vector3(0.16, 0.1, 0.16), dark)
	for i in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0 + 0.4)
		s.box(Vector3(0, -0.45, 0) + turn * Vector3(0.52, 0, 0), Vector3(0.82, 0.025, 0.17), dark, 0.01, turn)


static func screen(s) -> void:
	s.box(Vector3.ZERO, Vector3(1.55, 0.92, 0.09), Color("17171b"), 0.03)
	s.box(Vector3(0, 0, 0.05), Vector3(1.44, 0.8, 0.01), Color("2a3346"), 0.0)


## The long wooden ledge with a white face, to sit on.
static func ledge(s, width: float) -> void:
	s.box(Vector3(width / 2, 0.17, 0), Vector3(width, 0.34, 0.55), WALL, 0.02)
	s.box(Vector3(width / 2, 0.38, 0.02), Vector3(width, 0.09, 0.66), WOOD, 0.02)


static func blades(l, at: Vector3, height: float, rng: RandomNumberGenerator) -> void:
	for i in 9:
		var lean := Vector3(rng.randf_range(-0.35, 0.35), 1.0, rng.randf_range(-0.25, 0.25)).normalized()
		l.leaf(at + Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.1, 0.1)), lean, Vector3.BACK,
			height * rng.randf_range(0.7, 1.25), 0.07, GREENS[rng.randi() % 4], 0.05, 0.12)


## Broad leaves on long stalks.
static func paddle(s, l, at: Vector3, height: float, rng: RandomNumberGenerator) -> void:
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf()
		var lean := Vector3(cos(a) * 0.32, 1.0, sin(a) * 0.22).normalized()
		var top := at + lean * height * rng.randf_range(0.55, 1.0)
		s.tube([at, at.lerp(top, 0.5) + Vector3(0, 0.05, 0), top], [0.022, 0.016, 0.01], GREENS[0], 5)
		l.leaf(top - lean * 0.05, (lean + Vector3(cos(a), 0, sin(a)) * 0.45).normalized(), Vector3.BACK,
			height * 0.42, height * 0.17, GREENS[rng.randi() % 3], 0.12, 0.14)


static func bed(s, l, width: float, depth: float, rng: RandomNumberGenerator) -> void:
	var x := 0.35
	while x < width:
		var z := rng.randf_range(-depth / 2, depth / 2)
		if rng.randi() % 3 == 0 and (width < 20.0 or absf(x - width / 2) > 4.0):  # the banner stays clear
			paddle(s, l, Vector3(x, 0, z), rng.randf_range(1.15, 1.75), rng)
		else:
			blades(l, Vector3(x, 0, z), rng.randf_range(0.45, 0.9), rng)
		x += rng.randf_range(0.32, 0.55)


static func _leg(s, x: float, z: float, top: float, splay := 0.06, color := LEG) -> void:
	s.rod(Vector3(x * (1 + splay * 3), 0, z * (1 + splay * 3)), Vector3(x, top, z), 0.028, color, 6)


## A white chair with a woven back, its seat toward +Z.
static func chair(s) -> void:
	for x in [-0.14, 0.14]:
		for z in [-0.13, 0.13]:
			_leg(s, x, z, 0.36, 0.03, FRAME)
		s.rod(Vector3(x, 0.36, -0.14), Vector3(x * 1.05, 0.8, -0.2), 0.026, FRAME, 6)
	s.box(Vector3(0, 0.38, 0), Vector3(0.36, 0.05, 0.34), FRAME, 0.02)
	s.box(Vector3(0, 0.41, 0), Vector3(0.28, 0.02, 0.26), RATTAN, 0.01)
	var tilt := Basis(Vector3.RIGHT, -0.14)
	s.box(Vector3(0, 0.66, -0.175), Vector3(0.32, 0.27, 0.035), FRAME, 0.03, tilt)
	s.box(Vector3(0, 0.66, -0.152), Vector3(0.25, 0.2, 0.015), RATTAN, 0.01, tilt)


## A square white table with its chairs, all inside 0.7 m.
static func cafe_set(s) -> void:
	s.box(Vector3(0, 0.6, 0), Vector3(0.66, 0.06, 0.66), FRAME, 0.02)
	for x in [-0.22, 0.22]:
		for z in [-0.22, 0.22]:
			_leg(s, x, z, 0.58)
	var base: Transform3D = s.xform
	for i in 4:
		var a := TAU * i / 4.0 + 0.2
		s.xform = base * Transform3D(Basis(Vector3.UP, a + PI), Vector3(sin(a) * 0.5, 0, cos(a) * 0.5))
		chair(s)
	s.xform = base


static func round_top(s, at: Vector3, radius: float, height: float, color: Color) -> void:
	s.lathe(at + Vector3(0, height - 0.05, 0), [[0.0, 0.0, color.darkened(0.1)], [radius, 0.0, color.darkened(0.1)],
		[radius + 0.02, 0.025, color], [radius, 0.05, color], [0.0, 0.05, color]], 24)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		s.rod(at + Vector3(cos(a) * radius * 0.85, 0, sin(a) * radius * 0.85),
			at + Vector3(cos(a) * radius * 0.45, height - 0.05, sin(a) * radius * 0.45), 0.026, LEG, 6)


## Two round coffee tables, one tucked under the other.
static func nest_tables(s) -> void:
	round_top(s, Vector3(-0.1, 0, -0.05), 0.36, 0.56, Color("e7d3b2"))
	round_top(s, Vector3(0.22, 0, 0.18), 0.26, 0.4, FRAME)


static func laptop(s) -> void:
	s.box(Vector3(0, 0.012, 0), Vector3(0.3, 0.024, 0.22), Color("3c3f46"), 0.008)
	var up := Basis(Vector3.RIGHT, -0.25)
	s.box(Vector3(0, 0.12, -0.135), Vector3(0.3, 0.2, 0.016), Color("3c3f46"), 0.008, up)
	s.box(Vector3(0, 0.12, -0.124), Vector3(0.26, 0.16, 0.006), Color("7fd0ee"), 0.0, up)


static func beanbag(s, color: Color) -> void:
	s.blob(Vector3(0, 0.16, 0), Vector3(0.36, 0.2, 0.34), color, 0.08, 16, 10)
	s.blob(Vector3(-0.04, 0.34, -0.14), Vector3(0.24, 0.17, 0.2), color.lightened(0.06), 0.1, 14, 9)


## A low round table with a laptop and tissues, a beanbag drawn up to it.
static func low_table(s) -> void:
	round_top(s, Vector3(-0.12, 0, 0), 0.46, 0.34, Color("d9bd92"))
	var base: Transform3D = s.xform
	s.xform = base * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.22, 0.34, -0.05))
	laptop(s)
	s.xform = base
	s.box(Vector3(0.08, 0.39, 0.14), Vector3(0.2, 0.1, 0.12), Color("4a8fd6"), 0.02)
	s.blob(Vector3(0.08, 0.46, 0.14), Vector3(0.05, 0.035, 0.03), PEBBLE, 0.2, 8, 6)
	s.xform = base * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.7), Vector3(0.45, 0, -0.22))
	beanbag(s, Color("2f62b8"))
	s.xform = base


## A round bed of gravel ringed with white stones, full of tall leaves.
static func island(s, l, rng: RandomNumberGenerator) -> void:
	s.lathe(Vector3.ZERO, [[0.8, 0.0, WALL], [0.82, 0.2, WALL], [0.72, 0.24, FRAME], [0.68, 0.18, Color("6e6258")],
		[0.0, 0.2, Color("6e6258")]], 26)
	for i in 18:
		var a := TAU * i / 18.0
		s.blob(Vector3(cos(a) * 0.57, 0.22, sin(a) * 0.57), Vector3(0.08, 0.05, 0.07), PEBBLE, 0.15, 8, 6)
	paddle(s, l, Vector3(-0.08, 0.2, -0.1), 1.75, rng)
	paddle(s, l, Vector3(0.2, 0.2, 0.06), 1.15, rng)
	for spot in [Vector3(-0.3, 0.2, 0.2), Vector3(0.1, 0.2, 0.32), Vector3(0.34, 0.2, -0.24)]:
		blades(l, spot, 0.55, rng)


static func pot_plant(s, l, rng: RandomNumberGenerator) -> void:
	s.lathe(Vector3.ZERO, [[0.0, 0.0, WALL], [0.24, 0.0, WALL], [0.36, 0.46, FRAME], [0.4, 0.52, FRAME],
		[0.33, 0.52, Color("5b4636")], [0.0, 0.5, Color("5b4636")]], 20)
	paddle(s, l, Vector3(0, 0.5, 0), 1.0, rng)
	blades(l, Vector3(0.05, 0.5, 0.05), 0.45, rng)


## Three tiers of wooden seats with white faces, rising toward +X and running
## along +Z.
static func steps(s, length: float) -> void:
	for i in 3:
		var h := 0.38 * (i + 1)
		s.box(Vector3(i * 1.0 + 0.5, h / 2 - 0.02, length / 2), Vector3(1.0, h - 0.04, length), WALL, 0.02)
		s.box(Vector3(i * 1.0 + 0.44, h, length / 2), Vector3(1.12, 0.08, length + 0.06), WOOD, 0.02)
		var z := 1.2
		while z < length:
			s.box(Vector3(i * 1.0 - 0.01, h - 0.22, z), Vector3(0.02, 0.09, 0.13), Color("c9c6bd"), 0.0)
			z += 3.4


## The black photo backdrop with a string of little lights.
static func backdrop(s) -> void:
	s.box(Vector3(0, 1.15, 0), Vector3(1.9, 2.1, 0.07), Color("19191c"), 0.02)
	for x in [-0.95, 0.95]:
		s.rod(Vector3(x, 0, 0), Vector3(x, 2.25, 0), 0.035, Color("2c2c31"))
	for i in 12:
		var t := i / 11.0
		var at := Vector3(lerpf(-0.85, 0.85, t), 1.95 - sin(t * PI) * 0.28, 0.07)
		s.blob(at, Vector3.ONE * 0.04, Color("ffe9a0"), 0.0, 8, 6)


static func stand_fan(s) -> void:
	var dark := Color("26262a")
	s.blob(Vector3(0, 0.03, 0), Vector3(0.28, 0.05, 0.28), dark)
	s.rod(Vector3(0, 0, 0), Vector3(0, 1.25, 0), 0.035, dark)
	var ring := []
	var radii := []
	for i in 25:
		var a := TAU * i / 24.0
		ring.append(Vector3(cos(a) * 0.32, 1.45 + sin(a) * 0.32, 0.08))
		radii.append(0.022)
	s.tube(ring, radii, dark, 6, [], false)
	s.blob(Vector3(0, 1.45, 0), Vector3(0.11, 0.11, 0.14), dark)
	for i in 3:
		var turn := Basis(Vector3.BACK, TAU * i / 3.0)
		s.box(Vector3(0, 1.45, 0.1) + turn * Vector3(0.14, 0, 0), Vector3(0.24, 0.11, 0.015), Color("55555c"), 0.03, turn)


static func speaker(s) -> void:
	s.box(Vector3(0, 0.36, 0), Vector3(0.42, 0.72, 0.36), Color("202024"), 0.06)
	for y in [0.22, 0.52]:
		s.blob(Vector3(0, y, 0.19), Vector3(0.13 if y < 0.4 else 0.07, 0.13 if y < 0.4 else 0.07, 0.02), Color("4a4a52"))
