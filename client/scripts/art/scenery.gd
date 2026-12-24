extends Node3D
## The whole play area, laid out from the simulation config. Static props are
## merged into as few meshes as possible.

const MeshKit := preload("res://scripts/art/meshkit.gd")
const Props := preload("res://scripts/art/props.gd")
const GROUND := preload("res://shaders/ground.gdshader")


func build(cfg: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	var w: float = cfg.fieldHalfW
	var h: float = cfg.fieldHalfH
	_ground(w, h, cfg.lineX, cfg.buildReach)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var s := MeshKit.new()
	var l := MeshKit.new()

	var place := func(at: Vector3, turn := 0.0, size := 1.0) -> void:
		var basis := Basis(Vector3.UP, turn).scaled(Vector3.ONE * size)
		s.xform = Transform3D(basis, at)
		l.xform = s.xform

	# Far side: houses and the warung behind a fence, with bunting in front.
	var x := -w - 0.5
	var i := 0
	while x <= w + 1.0:
		if i == 1:
			place.call(Vector3(x, 0, -h - 2.5))
			Props.warung(s, l)
			_sign("WARUNG BU SITI", Vector3(x, 2.74, -h - 2.5 + 0.4))
		else:
			place.call(Vector3(x, 0, -h - 3.1 - (i % 2) * 0.3))
			Props.house(s, l, i)
		x += 5.4
		i += 1
	var warung_x := -w - 0.5 + 5.4
	place.call(Vector3(-w - 1.0, 0, -h - 1.35))
	Props.fence(s, warung_x - 1.9 + w + 1.0)
	place.call(Vector3(warung_x + 1.9, 0, -h - 1.35))
	Props.fence(s, w + 1.0 - warung_x - 1.9)
	x = -w
	while x < w - 1.0:
		place.call(Vector3(x, 0, -h - 1.1))
		Props.bunting(s, l, minf(6.5, w - x))
		x += 6.5
	place.call(Vector3(minf(x, w), 0, -h - 1.1))
	Props.bunting(s, l, 0.01)

	# Left and right of the field.
	for spot in [Vector3(-w - 3.0, 0, -h * 0.55), Vector3(-w - 3.6, 0, h * 0.15), Vector3(-w - 2.8, 0, h * 0.8),
			Vector3(w + 3.6, 0, -h * 0.6), Vector3(w + 3.2, 0, h * 0.75)]:
		place.call(spot, rng.randf() * TAU, rng.randf_range(0.9, 1.15))
		Props.banana(s, l, rng.randi())
	place.call(Vector3(w + 1.7, 0, 0.4), -PI / 2)
	Props.goal(s, l)
	place.call(Vector3(-w - 1.3, 0, -h * 0.35), 0.9, 1.15)
	Props.bicycle(s)
	place.call(Vector3(w + 1.8, 0, -h + 0.4))
	Props.flag(s, l)

	# Obstacles: these must match the simulation's positions and sizes.
	for o in cfg.obstacles:
		place.call(Vector3(o.x, 0, o.z))
		match o.kind:
			"pohon":
				Props.mango_tree(s, l)
			"bangku":
				Props.bench(s)
			_:
				Props.drum(s)

	# Grass and stones around the edge, thicker on the far side.
	for n in 420:
		var p := Vector3(rng.randf_range(-w - 7.0, w + 7.0), 0, rng.randf_range(-h - 4.0, h + 5.0))
		if absf(p.x) < w + 1.0 and absf(p.z) < h + 1.3:
			continue
		place.call(p, rng.randf() * TAU, rng.randf_range(0.8, 1.5))
		Props.grass(l, rng)
		if n % 7 == 0:
			place.call(p + Vector3(0.3, 0, 0.2), rng.randf() * TAU)
			Props.rock(s, rng.randf_range(0.08, 0.2))

	s.node(self)
	l.node(self, 0.0)
	_grove(w, h, rng)


func _ground(w: float, h: float, line_x: float, ring: float) -> void:
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.mesh.size = Vector2(110, 90)
	var mat := ShaderMaterial.new()
	mat.shader = GROUND
	mat.set_shader_parameter("half_size", Vector2(w, h))
	mat.set_shader_parameter("line_x", line_x)
	mat.set_shader_parameter("ring", ring)
	plane.material_override = mat
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)


func _sign(value: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = value
	label.position = at
	label.font_size = 64
	label.outline_size = 10
	label.pixel_size = 0.0045
	label.modulate = Color("fff1c4")
	add_child(label)


## Bamboo behind the houses and at the far corners, two clump shapes repeated.
func _grove(w: float, h: float, rng: RandomNumberGenerator) -> void:
	var spots := [[], []]
	for row in 1:  # more rows would be hidden behind the houses
		var x := -w - 12.0
		while x <= w + 12.0:
			var at := Vector3(x + rng.randf_range(-0.6, 0.6), 0, -h - 8.0 - row * 2.2 + rng.randf_range(-0.6, 0.6))
			spots[rng.randi() % 2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(
				Vector3.ONE * rng.randf_range(0.85, 1.2)), at))
			x += 2.3
	for side in [-1.0, 1.0]:
		var z := -h - 6.0
		while z <= h:
			var at := Vector3(side * (w + 4.6 + rng.randf_range(-0.5, 1.8)), 0, z)
			spots[rng.randi() % 2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at))
			z += 3.0
	for kind in 2:
		var s := MeshKit.new()
		var l := MeshKit.new()
		Props.bamboo(s, l, 21 + kind, 10, 4)
		for part in [[s, 0.0], [l, 0.0]]:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = part[0].mesh()
			many.instance_count = spots[kind].size()
			for i in spots[kind].size():
				many.set_instance_transform(i, spots[kind][i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.material_override = MeshKit.material(part[1])
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # backdrop only
			add_child(node)
