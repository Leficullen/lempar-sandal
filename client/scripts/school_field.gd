class_name SchoolField
extends Field
## The elementary school yard: the same size and obstacles as the kampung, as
## the simulation's config says, with a long classroom block at the far side,
## paving blocks underfoot and a painted wall round it.

const SchoolProps := preload("res://scripts/art/school_props.gd")
const ROOM := SchoolProps.ROOM
## Along the block, left to right; a narrower yard shows the middle of the list.
const ROOMS := ["UKS", "KELAS 1", "KELAS 2", "KELAS 3", "RUANG GURU", "KELAS 4", "KELAS 5", "KELAS 6",
	"PERPUSTAKAAN", "KOPERASI"]


func _ground(w: float, h: float, line_x: float, ring: float) -> void:
	var mat := _ground_material(w, h, line_x, ring)
	mat.set_shader_parameter("paved", true)
	mat.set_shader_parameter("earth_dark", Color("9c8f84"))
	mat.set_shader_parameter("earth_light", Color("bfb2a0"))


func _street(w: float, h: float) -> void:
	var count := int(ceil((w * 2 + 6.0) / ROOM))
	var left := -count * ROOM / 2.0
	var first := maxi(0, int((ROOMS.size() - count) / 2.0))
	var row := Vector3(left + ROOM / 2.0, 0, -h - 3.3)
	var sign_at := Vector3(-1.35, 2.14, 2.2)  # forward of the eave, over the door
	_place(func(s, l):  # all in one, as they are always seen together
		for i in count:
			SchoolProps.classroom(s, l, ROOMS[(first + i) % ROOMS.size()] == "RUANG GURU", i)
			s.box(sign_at, Vector3(1.5, 0.36, 0.05), Color("1f5c44"), 0.02)
			s.xform = s.xform.translated_local(Vector3(ROOM, 0, 0))
			l.xform = s.xform, row, 0.0, 1.0, false)
	for i in count:
		_sign(ROOMS[(first + i) % ROOMS.size()], row + sign_at + Vector3(i * ROOM, 0, 0.04))
	# The name board on two posts in front of the roof.
	var board := Vector3(0, 0, -h - 1.35)
	_place(func(s, _l):
		for x in [-2.6, 2.6]:
			s.box(Vector3(x, 1.45, 0), Vector3(0.14, 2.9, 0.14), Props.WOOD_DARK, 0.02)
		s.box(Vector3(0, 2.75, 0), Vector3(5.5, 0.72, 0.1), Color("1f5c44"), 0.03)
		s.box(Vector3(0, 2.75, -0.03), Vector3(5.66, 0.86, 0.06), Props.WHITE, 0.02), board)
	_sign("SD NEGERI HARAPAN BANGSA", board + Vector3(0, 2.75, 0.07))
	_place(func(s, l): Props.flag(s, l), Vector3(-5.2, 0, -h - 1.25), 0.0, 1.05)
	for side in [-1.0, 1.0]:  # bunting either side of the board
		var x0: float = 3.4 if side > 0 else -w
		var x1: float = w if side > 0 else -6.0
		_place(func(s, l): Props.bunting(s, l, x1 - x0, 2.5), Vector3(x0, 0, -h - 1.15), 0.0, 1.0, false)


func _sides(w: float, h: float) -> void:
	_place(func(s, _l): SchoolProps.hoop(s), Vector3(w + 1.6, 0, 0.6), -PI / 2)
	for i in 3:
		_place(func(s, _l): Props.bicycle(s), Vector3(-w - 1.9, 0, h * 0.02 + i * 0.95), 0.15, 1.1)
	var kantin := Vector3(-w - 3.0, 0, -h * 0.55)
	var turn := PI / 2 - 0.45  # toward the yard and the camera
	_place(func(s, l): Props.warung(s, l), kantin, turn)
	_sign("KANTIN SEKOLAH", kantin + Basis(Vector3.UP, turn) * Vector3(0, 2.74, 0.42), turn)
	_place(func(s, _l): SchoolProps.basin(s), Vector3(w + 2.2, 0, -h * 0.55), -PI / 2)
	_place(func(s, _l): SchoolProps.bell_post(s), Vector3(w + 1.9, 0, -h + 0.2))


func _obstacle(o: Dictionary) -> void:
	var make := func(s, l) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(o.x * 10 + o.z)
		match o.kind:
			"pohon":  # the shade tree, in a round planter
				s.lathe(Vector3.ZERO, [[0.62, 0.0, Color("c9c2b4")], [0.82, 0.0, Color("c9c2b4")], [0.82, 0.34, Props.WHITE],
					[0.66, 0.36, Props.WHITE], [0.62, 0.28, Color("6b4a30")], [0.0, 0.28, Color("6b4a30")]], 24)
				Props.mango_tree(s, l)
			"bangku":  # a long school bench
				for z in [-0.14, 0.02, 0.18]:
					s.box(Vector3(0, 0.46, z), Vector3(1.4, 0.06, 0.14), Props.WOOD, 0.015)
				for y in [0.72, 0.9]:
					s.box(Vector3(0, y, -0.28), Vector3(1.4, 0.13, 0.05), Props.WOOD, 0.015)
				for x in [-0.6, 0.6]:
					s.box(Vector3(x, 0.22, 0.14), Vector3(0.09, 0.44, 0.09), Color("39424a"), 0.01)
					s.box(Vector3(x, 0.48, -0.24), Vector3(0.09, 0.96, 0.09), Color("39424a"), 0.01)
			"drum":  # two bins: green and yellow
				for side in [-1.0, 1.0]:
					var paint: Color = Color("3f8f4a") if side < 0 else Color("e2b23c")
					s.lathe(Vector3(side * 0.23, 0, 0), [[0.0, 0.0, paint.darkened(0.3)], [0.19, 0.0, paint.darkened(0.3)],
						[0.23, 0.78, paint], [0.25, 0.8, paint.darkened(0.15)], [0.25, 0.86, paint.darkened(0.15)],
						[0.1, 0.98, paint], [0.0, 1.0, paint]], 18)
			"pisang":  # a clipped tree in a big pot
				s.lathe(Vector3.ZERO, [[0.0, 0.0, Color("b0603c")], [0.3, 0.0, Color("b0603c")], [0.42, 0.45, Color("c87a4e")],
					[0.45, 0.52, Color("c87a4e")], [0.36, 0.52, Color("5b3a26")], [0.0, 0.5, Color("5b3a26")]], 18)
				s.rod(Vector3(0, 0.5, 0), Vector3(0, 1.05, 0), 0.07, Color("7a5537"))
				SchoolProps.bush(s, l, Vector3(0, 0.75, 0), 0.48, rng)
			"semak":  # a thick bush in a ring of bricks
				for i in 12:
					var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0)
					s.box(way * 0.55, Vector3(0.16, 0.22, 0.26), Props.RED.darkened(0.15 if i % 2 else 0.0), 0.02,
						Basis(Vector3.UP, TAU * i / 12.0))
				for spot in [Vector3(-0.2, 0.05, 0.12), Vector3(0.22, 0.05, 0.08), Vector3(0, 0.4, -0.08)]:
					SchoolProps.bush(s, l, spot, 0.44, rng, spot.y > 0.1)
			"toren":
				SchoolProps.water_tank(s)
			"kursi":
				SchoolProps.chair_pile(s)
			_:  # a flower planter
				s.box(Vector3(0, 0.2, 0), Vector3(1.25, 0.4, 0.8), Color("c9c2b4"), 0.06)
				s.box(Vector3(0, 0.3, 0), Vector3(1.29, 0.1, 0.84), Props.RED, 0.03)
				for x in [-0.36, 0.05, 0.4]:
					SchoolProps.bush(s, l, Vector3(x, 0.32, rng.randf_range(-0.12, 0.12)), 0.27, rng, true)
	_place(make, Vector3(o.x, 0, o.z))


func _plants(w: float, h: float, rng: RandomNumberGenerator) -> void:
	# Flower beds along the sides and the near edge.
	_place(func(s, l):
		for side in [-1.0, 1.0]:
			var z := -h + 1.0
			while z < h:
				if not (side < 0 and z > -h * 0.8 and z < h * 0.45):
					SchoolProps.bush(s, l, Vector3(side * (w + 3.7), 0, z), 0.34, rng, rng.randi() % 3 == 0)
				z += 1.0
		var x := -w - 1.0
		while x < w + 1.0:
			SchoolProps.bush(s, l, Vector3(x, 0, h + 2.6), 0.3, rng, rng.randi() % 4 == 0)
			x += 0.85, Vector3.ZERO, 0.0, 1.0, false)


## A painted wall round the yard, with trees beyond it.
func _grove(w: float, h: float, rng: RandomNumberGenerator) -> void:
	var back := -h - 5.6
	_place(func(s, _l):
		var x := -w - 9.0
		while x < w + 9.0:
			s.box(Vector3(x + 1.2, 0.95, back), Vector3(2.4, 1.9, 0.16), SchoolProps.CREAM, 0.0)
			x += 2.4
		for side in [-1.0, 1.0]:
			var z := back
			while z < h + 4.0:
				s.box(Vector3(side * (w + 4.9), 0.7, z + 1.2), Vector3(0.16, 1.4, 2.4), SchoolProps.CREAM, 0.0)
				s.box(Vector3(side * (w + 4.9), 0.3, z + 1.2), Vector3(0.2, 0.6, 2.4), Props.RED.darkened(0.1), 0.0)
				s.box(Vector3(side * (w + 4.9), 0.8, z), Vector3(0.3, 1.6, 0.3), Props.WHITE, 0.02)
				z += 2.4, Vector3.ZERO, 0.0, 1.0, false)
	var spots := []
	var x := -w - 12.0
	while x <= w + 12.0:
		spots.append(Vector3(x + rng.randf_range(-0.8, 0.8), 0, back - 1.6 - rng.randf()))
		x += 3.1
	for side in [-1.0, 1.0]:
		var z := back + 1.0
		while z <= h + 2.0:
			spots.append(Vector3(side * (w + 6.6 + rng.randf_range(-0.4, 1.2)), 0, z))
			z += 3.3
	var s := MeshKit.new()
	var l := MeshKit.new()
	Props.far_tree(s, l)
	for kit in [s, l]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = kit.mesh()
		many.instance_count = spots.size()
		for i in spots.size():
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(
				Vector3.ONE * rng.randf_range(0.95, 1.3)), spots[i]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = MeshKit.material(0.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
