extends RefCounted
## The things of a fishing village: coconut palms, jukung boats, a house on
## stilts, nets and fish drying in the sun. Each takes a kit for solid parts and,
## where it has leaves or netting, one for those.

const MeshKit := preload("res://scripts/art/meshkit.gd")
const Props := preload("res://scripts/art/props.gd")

const WOOD := Props.WOOD
const WOOD_DARK := Props.WOOD_DARK
const BAMBOO := Props.BAMBOO
const BAMBOO_DARK := Props.BAMBOO_DARK
const WHITE := Props.WHITE
const RED := Props.RED
const TRUNK := Color("8d6c48")
const FRONDS := [Color("3f8a35"), Color("55a03e"), Color("6fb145")]
const NET := Color("356b62")
const CORAL := Color("cdbfa8")


## A coconut palm that leans `lean` metres towards +X at its crown.
static func palm(s: MeshKit, l: MeshKit, height: float, lean: float, seed_value := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var top := Vector3(lean, height, 0)
	var path := []
	var radii := []
	for i in 9:  # ringed, and thick at the foot
		var t := i / 8.0
		path.append(Vector3(lean * t * t, height * t, 0))
		radii.append(lerpf(0.23, 0.11, t) * (1.12 if i % 2 else 1.0))
	s.tube(path, radii, TRUNK, 9)
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var along := Vector3(cos(a), rng.randf_range(0.25, 0.75), sin(a))
		l.leaf(top, along, Vector3.UP, rng.randf_range(1.9, 2.5), 0.62, FRONDS[i % 3], 0.62, 0.35, 0.35, 8)
	for i in 4:
		var a := i * 1.7
		s.blob(top + Vector3(cos(a) * 0.19, -0.22, sin(a) * 0.19), Vector3(0.15, 0.18, 0.15),
			Color("7d8f3a") if i % 2 else Color("93792f"), 0.0, 10, 7)


## Lumps of dead coral piled round a foot, out to `reach`.
static func coral_ring(s: MeshKit, reach: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 9:
		var a := TAU * i / 9.0
		var size := rng.randf_range(0.17, 0.25)
		s.blob(Vector3(cos(a) * (reach - size), size * 0.55, sin(a) * (reach - size)),
			Vector3(size, size * 0.75, size), CORAL.darkened(rng.randf() * 0.16), 0.3, 10, 7)


## A jukung: a narrow hull with a float on an arm at each side. Its bow faces +X.
static func jukung(s: MeshKit, l: MeshKit, paint: Color) -> void:
	s.tube([Vector3(-2.2, 0.78, 0), Vector3(-1.7, 0.4, 0), Vector3(-0.7, 0.28, 0), Vector3(0.7, 0.28, 0),
		Vector3(1.6, 0.36, 0), Vector3(2.3, 0.88, 0)], [0.04, 0.22, 0.34, 0.34, 0.24, 0.04], paint, 10)
	s.tube([Vector3(-1.7, 0.52, 0), Vector3(-0.7, 0.55, 0), Vector3(0.7, 0.55, 0), Vector3(1.6, 0.53, 0)],
		[0.09, 0.19, 0.19, 0.09], WHITE, 8)
	s.box(Vector3(0, 0.66, 0), Vector3(2.0, 0.07, 0.42), WOOD_DARK, 0.02)
	for x in [-0.8, 0.9]:
		s.tube([Vector3(x, 0.34, -1.25), Vector3(x, 0.72, -0.5), Vector3(x, 0.72, 0.5), Vector3(x, 0.34, 1.25)],
			[0.04, 0.045, 0.045, 0.04], BAMBOO_DARK, 7)
	for z in [-1.25, 1.25]:
		s.tube([Vector3(-1.7, 0.3, z), Vector3(-1.2, 0.22, z), Vector3(1.3, 0.22, z), Vector3(1.9, 0.34, z)],
			[0.03, 0.1, 0.1, 0.03], BAMBOO, 8)
	s.rod(Vector3(0.45, 0.6, 0), Vector3(0.45, 2.5, 0), 0.045, BAMBOO, 7)
	# The sail, furled on its boom, and a small pennant.
	s.tube([Vector3(0.45, 1.25, 0), Vector3(-0.4, 1.18, 0), Vector3(-1.5, 1.08, 0)], [0.11, 0.13, 0.05], Color("e8dfc8"), 8)
	l.grid([PackedVector3Array([Vector3(0.45, 2.5, 0), Vector3(0.45, 2.28, 0)]),
		PackedVector3Array([Vector3(0.95, 2.4, 0.06), Vector3(0.95, 2.38, 0.06)])],
		[PackedVector3Array([Vector3.BACK, Vector3.BACK]), PackedVector3Array([Vector3.BACK, Vector3.BACK])],
		[RED, RED], false, [0.0, 0.3])


## A house on stilts with a ladder up to its porch, facing +Z.
static func stilt_house(s: MeshKit, wall: Color, roof: Color) -> void:
	for x in [-1.5, 0.0, 1.5]:
		for z in [-0.95, 0.95]:
			s.rod(Vector3(x, 0, z), Vector3(x, 1.1, z), 0.09, WOOD_DARK, 7)
	s.box(Vector3(0, 1.14, 0.15), Vector3(3.5, 0.14, 2.6), WOOD, 0.03)
	s.box(Vector3(0, 1.92, -0.2), Vector3(3.0, 1.42, 1.7), wall, 0.04)
	for x in [-1.1, -0.55, 0.0, 0.55, 1.1]:  # seams of the planks
		s.box(Vector3(x, 1.92, 0.66), Vector3(0.025, 1.36, 0.01), wall.darkened(0.2), 0.0)
	s.box(Vector3(0.55, 1.72, 0.68), Vector3(0.62, 1.02, 0.05), WOOD_DARK, 0.02)
	s.box(Vector3(-0.75, 2.02, 0.68), Vector3(0.62, 0.52, 0.05), WHITE, 0.02)
	s.box(Vector3(-0.75, 2.02, 0.71), Vector3(0.48, 0.38, 0.02), Color("39505c"), 0.0)
	for face in [-1.0, 1.0]:
		var tilt := Basis(Vector3.RIGHT, face * 0.6)
		for i in 5:  # rows of thatch or tin
			var down := (i - 2) * 0.28
			s.box(Vector3(0, 3.02, -0.2) + tilt * Vector3(0, 0, face * (0.62 + down)),
				Vector3(3.55, 0.09, 0.3), roof.darkened(0.12 if i % 2 else 0.0), 0.03, tilt)
	s.rod(Vector3(-1.8, 3.42, -0.2), Vector3(1.8, 3.42, -0.2), 0.08, roof.darkened(0.3), 8)
	for x in [-1.65, -0.3, 1.65]:  # the porch rail
		s.rod(Vector3(x, 1.2, 1.4), Vector3(x, 1.75, 1.4), 0.04, BAMBOO, 6)
	s.rod(Vector3(-1.65, 1.72, 1.4), Vector3(-0.3, 1.72, 1.4), 0.035, BAMBOO, 6)
	for x in [0.45, 1.05]:  # the ladder
		s.rod(Vector3(x, 0, 2.05), Vector3(x, 1.2, 1.45), 0.04, BAMBOO_DARK, 6)
	for i in 4:
		var t := (i + 0.5) / 4.0
		s.rod(Vector3(0.45, t * 1.2, 2.05 - t * 0.6), Vector3(1.05, t * 1.2, 2.05 - t * 0.6), 0.03, BAMBOO, 6)


## A net hung out to dry: it sags between two posts and drapes to the sand,
## corks along its top.
static func drying_net(s: MeshKit, l: MeshKit, width: float) -> void:
	var half := width / 2.0
	for side in [-1.0, 1.0]:
		s.rod(Vector3(side * half, 0, 0), Vector3(side * (half + 0.12), 1.75, 0), 0.065, BAMBOO_DARK, 7)
	var at := func(u: float, v: float) -> Vector3:  # u along the rope, v down the net
		var sag := sin(PI * u)
		return Vector3(lerpf(-half, half, u), maxf(1.68 - sag * 0.38 - v * (1.0 + sag * 0.55), 0.03),
			v * v * 0.75 * sag + sin(u * 17.0) * 0.07 * v)
	for i in 17:
		var u := i / 16.0
		for j in 6:
			l.rod(at.call(u, j / 6.0), at.call(u, (j + 1) / 6.0), 0.008, NET, 3)
	for j in 7:
		for i in 16:
			l.rod(at.call(i / 16.0, j / 6.0), at.call((i + 1) / 16.0, j / 6.0), 0.008 if j else 0.02, NET, 3)
	for i in 8:
		s.blob(at.call((i + 0.5) / 8.0, 0.0), Vector3(0.09, 0.07, 0.07),
			Color("d9663a") if i % 2 else Color("e8b23a"), 0.0, 8, 6)


## A bamboo table of split fish salting in the sun.
static func fish_rack(s: MeshKit) -> void:
	for x in [-1.3, 1.3]:
		for z in [-0.55, 0.55]:
			s.rod(Vector3(x, 0, z), Vector3(x, 0.72, z), 0.05, BAMBOO_DARK, 6)
	for z in [-0.55, 0.55]:
		s.rod(Vector3(-1.42, 0.7, z), Vector3(1.42, 0.7, z), 0.045, BAMBOO, 6)
	for i in 15:
		var x := -1.3 + i * 0.186
		s.rod(Vector3(x, 0.74, -0.6), Vector3(x, 0.74, 0.6), 0.022, BAMBOO, 5)
	for row in 3:
		for i in 7:
			var at := Vector3(-1.1 + i * 0.37 + (row % 2) * 0.05, 0.785, -0.36 + row * 0.36)
			var silver := Color("b9c4cc") if (row + i) % 3 else Color("d6c08a")
			s.blob(at, Vector3(0.075, 0.025, 0.13), silver, 0.0, 9, 5)
			s.blob(at + Vector3(0, 0, -0.16), Vector3(0.06, 0.012, 0.045), silver.darkened(0.2), 0.0, 6, 4)


## Two crates of the morning's catch (the game treats them as a 0.5 m circle).
static func fish_crates(s: MeshKit) -> void:
	var blue := Color("3a79a8")
	for y in [0.2, 0.6]:
		var turn := Basis(Vector3.UP, 0.12 if y > 0.3 else -0.08)
		s.box(Vector3(0, y, 0), Vector3(0.84, 0.36, 0.68), blue, 0.05, turn)
		for side in [-1.0, 1.0]:  # the rim and the slots
			s.box(Vector3(0, y + 0.17, 0) + turn * Vector3(0, 0, side * 0.34), Vector3(0.88, 0.06, 0.05), blue.lightened(0.18), 0.02, turn)
			for i in 4:
				s.box(Vector3(0, y - 0.03, 0) + turn * Vector3(-0.27 + i * 0.18, 0, side * 0.345),
					Vector3(0.09, 0.16, 0.012), blue.darkened(0.45), 0.0, turn)
	s.blob(Vector3(0, 0.77, 0), Vector3(0.34, 0.06, 0.27), Color("dbe8ee"), 0.4, 14, 6)  # ice
	for i in 7:
		s.blob(Vector3(-0.24 + i * 0.08, 0.83, sin(i * 1.9) * 0.14), Vector3(0.17, 0.045, 0.062),
			Color("93a7b6") if i % 2 else Color("e0795a"), 0.0, 9, 5, Basis(Vector3.UP, sin(i * 2.7) * 0.7))


## A pandan clump: stiff narrow blades (a 0.45 m circle).
static func pandan(s: MeshKit, l: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	s.tube([Vector3.ZERO, Vector3(0.04, 0.5, 0)], [0.17, 0.11], TRUNK, 8)
	for i in 30:
		var a := i * 2.4
		var lift := 0.35 + (i % 5) * 0.28
		l.leaf(Vector3(0, 0.32 + (i % 3) * 0.15, 0), Vector3(cos(a), lift, sin(a)), Vector3.UP,
			rng.randf_range(0.6, 0.95), 0.13, FRONDS[i % 3], 0.35, 0.15, 0.4, 5)


static func shell(s: MeshKit, color: Color) -> void:
	s.blob(Vector3(0, 0.02, 0), Vector3(0.11, 0.045, 0.085), color, 0.2, 9, 5)


static func starfish(s: MeshKit) -> void:
	for i in 5:
		var a := TAU * i / 5.0
		s.tube([Vector3(0, 0.035, 0), Vector3(cos(a) * 0.22, 0.02, sin(a) * 0.22)], [0.06, 0.012], Color("e0723f"), 6)


static func driftwood(s: MeshKit) -> void:
	var grey := Color("9c8b72")
	s.tube([Vector3(-0.7, 0.07, 0), Vector3(-0.1, 0.11, 0.08), Vector3(0.65, 0.08, -0.03)], [0.07, 0.1, 0.05], grey, 7)
	s.tube([Vector3(0.05, 0.1, 0.06), Vector3(0.3, 0.19, 0.34)], [0.05, 0.02], grey, 6)
