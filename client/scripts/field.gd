class_name Field
extends Node3D
## Placeholder neighbourhood play area, sized from the simulation config.

const GROUND := preload("res://shaders/ground.gdshader")
const MeshKit := preload("res://scripts/art/meshkit.gd")
const Props := preload("res://scripts/art/props.gd")

var _built := ""  # what the field was last built from


func build(cfg: Dictionary) -> void:
	# A rematch has the same field, so there is nothing to build again.
	var key := str([cfg.fieldHalfW, cfg.fieldHalfH, cfg.lineX, cfg.buildReach, cfg.obstacles])
	if key == _built:
		return
	_built = key
	for child in get_children():
		child.queue_free()
	var w: float = cfg.fieldHalfW
	var h: float = cfg.fieldHalfH
	_ground(w, h, cfg.lineX, cfg.buildReach)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for o in cfg.obstacles:
		_obstacle(o)
	_houses(w, h)
	_plants(w, h, rng)
	_grove(w, h, rng)
	_fence(w, h)
	_flag(Vector3(w + 1.6, 0, -h + 1))
	_bunting(w, h)


## The whole ground, chalk lines included, is one quad drawn by a shader.
func _ground(w: float, h: float, line_x: float, ring: float) -> void:
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(110, 90)
	plane.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = GROUND
	mat.set_shader_parameter("half_size", Vector2(w, h))
	mat.set_shader_parameter("line_x", line_x)
	mat.set_shader_parameter("ring", ring)
	plane.material_override = mat
	# Ground is level, so its shadow would only stripe itself.
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)


func _obstacle(o: Dictionary) -> void:
	var p := Vector3(o.x, 0, o.z)
	var r: float = o.r
	match o.kind:
		"pohon":
			var tree_solid := MeshKit.new()
			var tree_leaves := MeshKit.new()
			tree_solid.xform = Transform3D(Basis.IDENTITY, p)
			tree_leaves.xform = tree_solid.xform
			Props.mango_tree(tree_solid, tree_leaves)
			tree_solid.node(self)
			tree_leaves.node(self, 0.0)
		"bangku":
			Shapes.box(self, Vector3(r * 2, 0.14, r * 1.2), p + Vector3(0, 0.45, 0), Color("9b6b3f"))
			for x in [-0.8, 0.8]:
				Shapes.box(self, Vector3(0.12, 0.45, r), p + Vector3(x * r, 0.22, 0), Color("7a5130"))
		_:
			Shapes.cylinder(self, r, r, 1.0, p + Vector3(0, 0.5, 0), Color("3b7f8c"))
			Shapes.ring(self, r + 0.03, 0.06, p + Vector3(0, 0.7, 0), Color("e2b23c"))


func _houses(w: float, h: float) -> void:
	var walls := [Color("e9d8a6"), Color("9fc9b5"), Color("e7a58a"), Color("b7c8e0")]
	var roofs := [Color("a84b32"), Color("8f3f2d"), Color("b4603a")]
	var i := 0
	var x := -w
	while x <= w:
		var base := Vector3(x, 0, -h - 4.0 - (i % 2) * 0.6)
		Shapes.box(self, Vector3(4.2, 2.3, 2.6), base + Vector3(0, 1.15, 0), walls[i % walls.size()])
		var roof := PrismMesh.new()
		roof.size = Vector3(3.4, 1.3, 4.8)
		var node := MeshInstance3D.new()
		node.mesh = roof
		node.material_override = Shapes.mat(roofs[i % roofs.size()])
		node.position = base + Vector3(0, 2.95, 0)
		node.rotation.y = PI / 2
		add_child(node)
		Shapes.box(self, Vector3(0.8, 1.5, 0.08), base + Vector3(-0.7, 0.75, 1.32), Color("5c3b28"))
		Shapes.box(self, Vector3(1.1, 0.8, 0.08), base + Vector3(0.8, 1.3, 1.32), Color("5b7f8f"))
		Shapes.box(self, Vector3(0.07, 0.8, 0.1), base + Vector3(0.8, 1.3, 1.33), Color("f0e6d0"))
		if i == 1:  # signboard on posts, clear of the roof overhang
			var at := Vector3(x, 1.25, -h - 1.6)
			for post in [-1.4, 1.4]:
				Shapes.box(self, Vector3(0.12, 1.3, 0.1), at + Vector3(post, -0.6, 0), Color("5c3b28"))
			Shapes.box(self, Vector3(3.2, 0.65, 0.1), at, Color("1f6f54"))
			Shapes.text(self, "WARUNG BU SITI", at + Vector3(0, 0, 0.08), Color("fff1c4"), 48)
		x += 5.2
		i += 1


## Banana plants beside the field, and grass and stones around it. Each side is
## its own mesh, so that what the camera cannot see is not drawn.
func _plants(w: float, h: float, rng: RandomNumberGenerator) -> void:
	for side in [-1.0, 1.0]:
		var s := MeshKit.new()
		var l := MeshKit.new()
		var spots := [Vector2(3.0, -0.55), Vector2(3.6, 0.15), Vector2(2.8, 0.8)] if side < 0.0 \
			else [Vector2(3.6, -0.6), Vector2(3.2, 0.75)]
		for spot in spots:
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.15))
			s.xform = Transform3D(basis, Vector3(side * (w + spot.x), 0, h * spot.y))
			l.xform = s.xform
			Props.banana(s, l, rng.randi())
		s.node(self)
		l.node(self, 0.0)

	# Grass and stones: too low for their shadows to matter.
	for area in [Rect2(-w - 7.0, -h - 4.0, w * 2 + 14.0, 2.7), Rect2(-w - 7.0, -h - 1.3, 6.0, h * 2 + 6.3),
			Rect2(w + 1.0, -h - 1.3, 6.0, h * 2 + 6.3), Rect2(-w - 1.0, h + 1.3, w * 2 + 2.0, 3.7)]:
		var s := MeshKit.new()
		var l := MeshKit.new()
		for n in int(area.get_area() * 0.3):
			var at := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5))
			s.xform = Transform3D(basis, at)
			l.xform = s.xform
			Props.grass(l, rng)
			if n % 7 == 0:
				s.xform = Transform3D(basis, at + Vector3(0.3, 0, 0.2))
				Props.rock(s, rng.randf_range(0.08, 0.2))
		for node in [s.node(self, 0.0), l.node(self, 0.0)]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Bamboo behind the houses and along the sides: two clump shapes, repeated.
func _grove(w: float, h: float, rng: RandomNumberGenerator) -> void:
	var spots := [[], []]
	var x := -w - 12.0
	while x <= w + 12.0:
		var at := Vector3(x + rng.randf_range(-0.6, 0.6), 0, -h - 8.0 + rng.randf_range(-0.6, 0.6))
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
		Props.bamboo(s, l, 21 + kind, 10, 3, 5)
		for kit in [s, l]:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = kit.mesh()
			many.instance_count = spots[kind].size()
			for i in spots[kind].size():
				many.set_instance_transform(i, spots[kind][i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.material_override = MeshKit.material(0.0)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # backdrop only
			add_child(node)


func _fence(w: float, h: float) -> void:
	var x := -w - 1.0
	while x <= w + 1.0:
		Shapes.box(self, Vector3(0.14, 0.85, 0.08), Vector3(x, 0.42, -h - 1.9), Color("e8e0cc"))
		x += 0.55
	Shapes.box(self, Vector3(w * 2 + 2, 0.08, 0.06), Vector3(0, 0.62, -h - 1.9), Color("cfc4ab"))


func _flag(p: Vector3) -> void:
	Shapes.cylinder(self, 0.05, 0.07, 4.0, p + Vector3(0, 2, 0), Color("cfd3d6"))
	Shapes.box(self, Vector3(1.1, 0.36, 0.04), p + Vector3(0.58, 3.78, 0), Color("cf2b25"))
	Shapes.box(self, Vector3(1.1, 0.36, 0.04), p + Vector3(0.58, 3.42, 0), Color("f7f5ef"))


func _bunting(w: float, h: float) -> void:
	var x := -w
	var i := 0
	while x <= w:
		var sag := 0.35 * absf(sin(x * 0.45))
		var flag := Shapes.box(self, Vector3(0.3, 0.34, 0.03), Vector3(x, 2.5 - sag, -h - 1.8), Color("cf2b25") if i % 2 else Color("f7f5ef"))
		flag.rotation.z = PI / 4
		x += 0.7
		i += 1
