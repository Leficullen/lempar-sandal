class_name StuloField
extends Field
## Stulo Pacil, the student lounge of Fasilkom UI. The size and obstacles are
## the kampung's, as the simulation's config says; only what they look like
## changes: a wooden floor, tiered seats down both sides, louvred walls with
## planters behind them, and students looking on from outside the lines.

const Stulo := preload("res://scripts/art/stulo_props.gd")
const FLOOR := preload("res://shaders/stulo_ground.gdshader")
const Crowd := preload("res://scripts/art/crowd.gd")
## From a photo of the faculty's own banner: see docs/assets.md.
const BANNER := preload("res://models/stulo_banner.png")


func _ground(w: float, h: float, line_x: float, ring: float) -> void:
	var mat := _ground_material(w, h, line_x, ring)
	mat.shader = FLOOR
	mat.set_shader_parameter("sun_strength", 0.3)


## The far wall: louvred glass between white pillars, a planted bed and a ledge
## to sit on, with the faculty's banner in the middle.
func _street(w: float, h: float) -> void:
	var left := -w - 4.6
	var width := w * 2 + 9.2
	var wall := -h - 3.6
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_place(func(s, l): Stulo.window_wall(s, l, width, 2.9, rng), Vector3(left, 0, wall), 0.0, 1.0, false)
	_place(func(s, _l): Stulo.ledge(s, width), Vector3(left, 0, -h - 1.65))
	_study_tables(w, h)
	_place(func(s, l): Stulo.bed(s, l, width, 1.2, rng), Vector3(left, 0, -h - 2.75), 0.0, 1.0, false)
	var x := left
	while x <= left + width + 0.1:
		if absf(x) > 3.6:
			_place(func(s, _l): Stulo.pillar(s, 3.5), Vector3(x, 0, wall + 0.35))
		x += width / 5.0
	_place(func(s, _l): Stulo.roof_edge(s, width), Vector3(left, 3.55, wall + 0.35), 0.0, 1.0, false)
	for at in [-w * 0.55, w * 0.55]:
		_place(func(s, _l): Stulo.fan(s), Vector3(at, 3.5, wall + 1.1), 0.0, 1.0, false)
	_banner(Vector3(0, 2.3, wall + 0.6))
	_place(func(s, _l): Stulo.screen(s), Vector3(left + width * 0.2, 2.35, wall + 0.75), 0.0, 1.0, false)


## The faculty's banner, hung in the middle of the far wall.
func _banner(at: Vector3) -> void:
	var size := Vector2(5.8, 2.4)
	_place(func(s, _l): s.box(Vector3.ZERO, Vector3(size.x + 0.1, size.y + 0.1, 0.06), Color("caa012"), 0.02), at, 0.0, 1.0, false)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = BANNER
	mat.albedo_color = Color(0.93, 0.93, 0.93)
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	face.mesh = quad
	face.material_override = mat
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.position = at + Vector3(0, 0, 0.045)
	add_child(face)


## Tiered seats down both sides, louvres and a yellow column behind each.
func _sides(w: float, h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var start := -h - 0.6
	var length := h * 1.6
	for side in [-1.0, 1.0]:
		var turn: float = 0.0 if side > 0 else PI
		var steps_from := Vector3(side * (w + 1.55), 0, start if side > 0 else start + length)
		_place(func(s, _l): Stulo.steps(s, length), steps_from, turn)
		var wall: float = side * (w + 5.2)
		var span: float = h * 2.0 + 3.0
		_place(func(s, l): Stulo.window_wall(s, l, span, 2.7, rng),
			Vector3(wall, 0, -h - 2.6 if side > 0 else -h - 2.6 + span), -side * PI / 2, 1.0, false)
		_place(func(s, l): Stulo.bed(s, l, length, 0.4, rng),
			Vector3(wall - side * 0.45, 1.14, start if side > 0 else start + length), -side * PI / 2, 1.0, false)
		_place(func(s, _l): s.box(Vector3(0, 1.8, 0), Vector3(0.8, 3.6, 0.8), Color("f4cc12"), 0.05),
			Vector3(side * (w + 4.9), 0, -h - 0.9))
		_place(func(s, _l):
			s.box(Vector3(0, 1.3, 0), Vector3(0.14, 2.6, 0.14), Stulo.WALL, 0.02)
			s.xform = s.xform.translated_local(Vector3(0, 2.3, 0.12))
			Stulo.screen(s), Vector3(side * (w + 4.3), 0, start + length * 0.86), -side * PI / 2)
		for spot in [Vector2(2.05, 0.13), Vector2(3.0, 0.3), Vector2(2.0, 0.75), Vector2(3.95, 0.68)]:
			var tier := int(spot.x - 1.55) + 1
			_place(func(s, _l): s.box(Vector3(0, 0.07, 0), Vector3(0.46, 0.14, 0.46), Color("2f62b8") if tier % 2 else Color("d9d2c2"), 0.06),
				Vector3(side * (w + spot.x), 0.38 * tier + 0.02, start + length * spot.y), 0.3)
	# Odds and ends at the back and in the near corners.
	_place(func(s, _l): Stulo.backdrop(s), Vector3(-w * 0.66, 0, -h - 1.45), 0.12)
	_place(func(s, _l): Stulo.stand_fan(s), Vector3(-w - 0.5, 0, h * 0.82), PI / 2 - 0.3)
	_place(func(s, _l): Stulo.speaker(s), Vector3(w * 0.72, 0, -h - 1.0), 0.0)
	_place(func(s, _l): Stulo.cafe_set(s), Vector3(-w - 2.4, 0, h * 0.82), 0.5)
	_place(func(s, _l): Stulo.cafe_set(s), Vector3(w + 2.6, 0, h * 0.82), -0.4)
	add_child(Crowd.build(self, crowd(w, h)))


## Where the lounge's other students are: [position, facing, what they do].
## Every one is outside the lines.
func crowd(w: float, h: float) -> Array:
	var start := -h - 0.6
	var length := h * 1.6
	var list := []
	# Sitting about on the tiers, watching.
	for spot in [[-1.0, 1, 0.16, "sit"], [-1.0, 1, 0.55, "clap"], [-1.0, 2, 0.36, "sit"], [-1.0, 2, 0.43, "sit"],
			[1.0, 1, 0.46, "sit"], [1.0, 1, 0.9, "sit"], [1.0, 2, 0.22, "sit"]]:
		var side: float = spot[0]
		var tier: int = spot[1]
		list.append([Vector3(side * (w + 1.55 + (tier - 1) + 0.55), 0.38 * tier + 0.04, start + length * spot[2]),
			PI if side > 0 else 0.0, spot[3]])
	# Studying on the floor round low tables, at the back.
	for x in [-w * 0.3, w * 0.62]:
		list.append([Vector3(x - 0.75, 0, -h - 0.75), 0.25, "study"])
		list.append([Vector3(x + 0.75, 0, -h - 0.75), PI - 0.25, "study"])
	# Standing by to watch.
	list.append([Vector3(w * 0.2, 0, -h - 0.7), PI / 2 + 0.2, "cheer"])
	list.append([Vector3(w * 0.3, 0, -h - 0.85), PI / 2, "idle"])
	list.append([Vector3(-w * 0.82, 0, -h - 0.7), PI / 2 - 0.4, "clap"])
	return list


## The low tables the studying ones sit round.
func _study_tables(w: float, h: float) -> void:
	for x in [-w * 0.3, w * 0.62]:
		_place(func(s, _l):
			Stulo.round_top(s, Vector3.ZERO, 0.4, 0.34, Color("d9bd92"))
			var base: Transform3D = s.xform
			for turn in [-PI / 2, PI / 2]:
				s.xform = base * Transform3D(Basis(Vector3.UP, turn), Vector3(sin(turn) * 0.18, 0.34, 0))
				Stulo.laptop(s)
			s.xform = base, Vector3(x, 0, -h - 0.75))


func _obstacle(o: Dictionary) -> void:
	var make := func(s, l) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(o.x * 10 + o.z)
		match o.kind:
			"pohon":  # a round planted island
				Stulo.island(s, l, rng)
			"bangku":
				Stulo.cafe_set(s)
			"drum":
				Stulo.nest_tables(s)
			"pisang":
				Stulo.pot_plant(s, l, rng)
			_:
				Stulo.low_table(s)
	_place(make, Vector3(o.x, 0, o.z))


## A low planted edge on the near side, so that nothing hides the game.
func _plants(w: float, h: float, rng: RandomNumberGenerator) -> void:
	_place(func(s, l):
		var x := -w - 3.0
		while x < w + 3.0:
			Stulo.blades(l, Vector3(x + rng.randf_range(-0.2, 0.2), 0, h + 2.75), 0.32, rng)
			if rng.randi() % 3 == 0:
				s.blob(Vector3(x + 0.3, 0.04, h + 2.5), Vector3(0.11, 0.06, 0.1), Stulo.PEBBLE, 0.1, 8, 6)
			x += 0.75, Vector3.ZERO, 0.0, 1.0, false)


## Treetops and a red roof seen over and through the far wall.
func _grove(w: float, h: float, rng: RandomNumberGenerator) -> void:
	var s := MeshKit.new()
	var l := MeshKit.new()
	Props.far_tree(s, l)
	var spots := []
	var x := -w - 10.0
	while x <= w + 10.0:
		spots.append(Vector3(x + rng.randf_range(-0.8, 0.8), 0.3, -h - 5.8 - rng.randf()))
		x += 2.8
	for side in [-1.0, 1.0]:
		var z := -h - 3.0
		while z <= h + 2.0:
			spots.append(Vector3(side * (w + 7.2 + rng.randf()), 0.2, z))
			z += 2.7
	for kit in [s, l]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = kit.mesh()
		many.instance_count = spots.size()
		for i in spots.size():
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(
				Vector3.ONE * rng.randf_range(1.0, 1.4)), spots[i]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = MeshKit.material(0.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
