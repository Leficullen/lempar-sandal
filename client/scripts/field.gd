class_name Field
extends Node3D
## The kampung play area, laid out from the simulation config. Every prop is
## built in code. Each group of props is one mesh, so that what the camera cannot
## see is not drawn.

const GROUND := preload("res://shaders/ground.gdshader")
const MeshKit := preload("res://scripts/art/meshkit.gd")
const Props := preload("res://scripts/art/props.gd")
const HOUSE_SPACING := 5.4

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
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_ground(w, h, cfg.lineX, cfg.buildReach)
	_street(w, h)
	_sides(w, h)
	for o in cfg.obstacles:  # must match the simulation's positions and sizes
		_obstacle(o)
	_plants(w, h, rng)
	_grove(w, h, rng)


## Moves the water's edge to `z`, on a map that has any: see beach_field.gd.
func set_water(_z: float) -> void:
	pass


## The whole ground, chalk lines included, is one quad drawn by a shader.
func _ground(w: float, h: float, line_x: float, ring: float) -> void:
	_ground_material(w, h, line_x, ring)


## Lays the ground and returns its material, for a field to colour.
func _ground_material(w: float, h: float, line_x: float, ring: float) -> ShaderMaterial:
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
	plane.add_to_group("ground")
	add_child(plane)
	return mat


## Builds one group of props. `make` gets a kit for solid parts and one for
## leaves and cloth, both already placed.
func _place(make: Callable, at: Vector3, turn := 0.0, size := 1.0, shadows := true) -> void:
	var solid := MeshKit.new()
	var soft := MeshKit.new()
	solid.xform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	soft.xform = solid.xform
	make.call(solid, soft)
	for node in [solid.node(self), soft.node(self, 0.0)]:
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The far side: houses and the warung behind a bamboo fence, with bunting.
func _street(w: float, h: float) -> void:
	var x := -w - 0.5
	var i := 0
	var warung_x := x + HOUSE_SPACING
	while x <= w + 1.0:
		if i == 1:
			_place(func(s, l): Props.warung(s, l), Vector3(x, 0, -h - 2.5))
			_sign("WARUNG BU SITI", Vector3(x, 2.74, -h - 2.5 + 0.4))
		else:
			# Their shadows fall behind them, out of sight, so none are drawn.
			_place(func(s, l): Props.house(s, l, i), Vector3(x, 0, -h - 3.1 - (i % 2) * 0.3), 0.0, 1.0, false)
		x += HOUSE_SPACING
		i += 1
	# A fence with a way through beside the warung.
	_place(func(s, _l): Props.fence(s, warung_x - 1.9 + w + 1.0), Vector3(-w - 1.0, 0, -h - 1.35))
	_place(func(s, _l): Props.fence(s, w + 1.0 - warung_x - 1.9), Vector3(warung_x + 1.9, 0, -h - 1.35))
	x = -w
	while x < w - 1.0:
		var length := minf(6.5, w - x)
		_place(func(s, l): Props.bunting(s, l, length), Vector3(x, 0, -h - 1.1), 0.0, 1.0, false)
		x += 6.5
	_place(func(s, l): Props.bunting(s, l, 0.01), Vector3(minf(x, w), 0, -h - 1.1), 0.0, 1.0, false)


## Things left beside the field.
func _sides(w: float, h: float) -> void:
	_place(func(s, l): Props.goal(s, l), Vector3(w + 1.7, 0, 0.4), -PI / 2)
	_place(func(s, _l): Props.bicycle(s), Vector3(-w - 1.3, 0, -h * 0.35), 0.9, 1.15)
	_place(func(s, l): Props.flag(s, l), Vector3(w + 1.8, 0, -h + 0.4))


func _obstacle(o: Dictionary) -> void:
	var make := func(s, l) -> void:
		match o.kind:
			"pohon":
				Props.mango_tree(s, l)
			"bangku":
				Props.bench(s)
			"pisang":
				Props.banana(s, l, 5)
			"batu":
				Props.rock(s, 0.62)
				Props.rock(s, 0.3, Color("7d7468"))
				s.xform = s.xform.translated_local(Vector3(0.34, 0, 0.26))
				Props.rock(s, 0.34, Color("9a8f80"))
			_:
				Props.drum(s)
	_place(make, Vector3(o.x, 0, o.z))


func _sign(value: String, at: Vector3, turn := 0.0) -> void:
	var label := Label3D.new()
	label.text = value
	label.position = at
	label.rotation.y = turn
	label.font_size = 64
	label.outline_size = 10
	label.pixel_size = 0.0045
	label.modulate = Color("fff1c4")
	add_child(label)


## Banana plants beside the field, and grass and stones around it.
func _plants(w: float, h: float, rng: RandomNumberGenerator) -> void:
	for spot in [Vector2(-w - 3.0, -0.55), Vector2(-w - 3.6, 0.15), Vector2(-w - 2.8, 0.8),
			Vector2(w + 3.6, -0.6), Vector2(w + 3.2, 0.75)]:
		var kind := rng.randi()
		_place(func(s, l): Props.banana(s, l, kind), Vector3(spot.x, 0, h * spot.y),
			rng.randf() * TAU, rng.randf_range(0.9, 1.15))

	# Grass and stones: too low for their shadows to matter.
	for area in [Rect2(-w - 7.0, -h - 4.0, w * 2 + 14.0, 2.7), Rect2(-w - 7.0, -h - 1.3, 6.0, h * 2 + 6.3),
			Rect2(w + 1.0, -h - 1.3, 6.0, h * 2 + 6.3), Rect2(-w - 1.0, h + 1.3, w * 2 + 2.0, 3.7)]:
		var s := MeshKit.new()
		var l := MeshKit.new()
		for n in int(area.get_area() * 0.24):
			var at := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5))
			s.xform = Transform3D(basis, at)
			l.xform = s.xform
			Props.grass(l, rng)
			if n % 7 == 0:
				s.xform = Transform3D(basis, at + Vector3(0.3, 0, 0.2))
				Props.rock(s, rng.randf_range(0.08, 0.2))
		var blades := l.node(self, 0.0)
		blades.add_to_group("extra")  # the lightest graphics go without grass
		for node in [s.node(self, 0.0), blades]:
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
		Props.bamboo(s, l, 21 + kind, 8, 3, 4)  # far off: few sides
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
