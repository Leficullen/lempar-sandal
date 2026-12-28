extends "res://scripts/field.gd"
## Kampung nelayan: the field on the sand of a fishing village, the sea behind
## it. The sizes and obstacles are the kampung's; only what they look like
## differs.

const SEA := preload("res://shaders/sea.gdshader")
const Beach := preload("res://scripts/art/beach_props.gd")
const SHORE := 3.5  # how far behind the field the water rests
const DEEP := 46.0  # metres of sea drawn, so that some is left when it runs up
const PAINTS := [Color("d5352c"), Color("2f6fd1"), Color("e0a92c"), Color("2f8f62")]

var _afloat: Array[Node3D] = []
var _clock := 0.0
var _sea: MeshInstance3D
var _rest := 0.0  # where the water's edge is between waves


func _ground(w: float, h: float, line_x: float, ring: float) -> void:
	var mat := _ground_material(w, h, line_x, ring)
	for pair in [["earth_dark", "bd9a63"], ["earth_light", "d6bb87"], ["grass_dark", "b7965f"],
			["grass_light", "c2a26b"], ["chalk", "fdfbf2"]]:  # the sand above the tide has no grass
		mat.set_shader_parameter(pair[0], Color(pair[1]))
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(130, DEEP)
	sea.mesh = plane
	var water := ShaderMaterial.new()
	water.shader = SEA
	sea.material_override = water
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	_sea = sea
	_rest = -h - SHORE
	set_water(_rest)


## The waves are the simulation's: whoever is behind `z` walks slowly.
func set_water(z: float) -> void:
	# Near its edge the sea is no more than drawn sand, and the sheet ends there.
	_sea.position = Vector3(0, 0.02, z + 2.0 - DEEP / 2.0)
	var material: ShaderMaterial = _sea.material_override
	material.set_shader_parameter("shore", z)
	# Out on the field the edge keeps still enough to tell who stands in it.
	material.set_shader_parameter("sway", lerpf(1.0, 0.4, clampf((z - _rest) / 4.0, 0.0, 1.0)))


## The far side: boats on the water and two pulled up, and the sea's edge.
func _street(w: float, h: float) -> void:
	_afloat.clear()
	var i := 0
	for spot in [Vector3(-w * 0.62, 0, -h - 6.4), Vector3(w * 0.12, 0, -h - 8.6), Vector3(w * 0.74, 0, -h - 6.0)]:
		var boat := Node3D.new()
		boat.position = spot
		boat.rotation.y = -0.2 + i * 0.22
		add_child(boat)
		var s := MeshKit.new()
		var l := MeshKit.new()
		Beach.jukung(s, l, PAINTS[i])
		for node in [s.node(boat), l.node(boat, 0.0)]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # on water
		_afloat.append(boat)
		i += 1
	_place(func(s, l): Beach.jukung(s, l, PAINTS[3]), Vector3(-w * 0.2, -0.12, -h - 2.3), 0.16)
	_place(func(s, l): Beach.jukung(s, l, PAINTS[1]), Vector3(w + 2.2, -0.12, -h - 2.5), -0.45)


## Boats rise, fall and roll with the swell.
func _process(delta: float) -> void:
	_clock += delta
	for i in _afloat.size():
		var boat := _afloat[i]
		boat.position.y = sin(_clock * 1.1 + i * 2.1) * 0.07 - 0.1
		boat.rotation.x = sin(_clock * 0.8 + i * 1.3) * 0.06


func _sides(w: float, h: float) -> void:
	_place(func(s, _l): Beach.stilt_house(s, Color("7fb3a8"), Color("a2503a")), Vector3(-w - 4.0, 0, -h * 0.45), PI / 2)
	_place(func(s, _l): Beach.stilt_house(s, Color("d9b07a"), Color("8a6a46")), Vector3(w + 4.4, 0, -h * 0.2), -PI / 2)
	_place(func(s, _l): Beach.fish_rack(s), Vector3(-w - 2.5, 0, h * 0.42), PI / 2 + 0.08)
	_place(func(s, _l): Beach.fish_rack(s), Vector3(w * 0.42, 0, -h - 1.15), 0.05, 0.9)
	_place(func(s, l): Beach.drying_net(s, l, 3.4), Vector3(w + 2.3, 0, h * 0.4), -PI / 2)
	_place(func(s, l): Beach.drying_net(s, l, 2.8), Vector3(-w * 0.72, 0, -h - 1.25), -0.06)


## Coconut palms round the field, and what the tide leaves on the sand.
func _plants(w: float, h: float, rng: RandomNumberGenerator) -> void:
	var i := 0
	for spot in [[-w - 2.6, -h - 1.2, 4.6, -1.0], [-w - 7.0, -h * 0.9, 5.4, 0.9], [w + 2.9, -h * 0.7, 4.8, 1.1],
			[w + 7.0, h * 0.15, 5.2, -0.8], [-w - 5.6, h * 0.75, 4.2, 1.0], [w + 5.0, h * 1.05, 4.0, -1.1],
			[w * 0.72, -h - 1.9, 3.9, 0.9]]:
		_place(func(s, l): Beach.palm(s, l, spot[2], spot[3], i), Vector3(spot[0], 0, spot[1]), rng.randf() * 0.6 - 0.3)
		i += 1

	# Shells, starfish, driftwood and dune grass: too low for their shadows to matter.
	for area in [Rect2(-w - 7.0, -h - 2.6, w * 2 + 14.0, 1.3), Rect2(-w - 7.0, -h - 1.3, 6.0, h * 2 + 6.3),
			Rect2(w + 1.0, -h - 1.3, 6.0, h * 2 + 6.3), Rect2(-w - 1.0, h + 1.3, w * 2 + 2.0, 3.7)]:
		var s := MeshKit.new()
		var l := MeshKit.new()
		var tufts := MeshKit.new()
		for n in int(area.get_area() * 0.16):
			var at := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.4))
			s.xform = Transform3D(basis, at)
			tufts.xform = s.xform
			if n % 17 == 0:
				Beach.driftwood(s)
			elif n % 7 == 0:
				Beach.starfish(s)
			elif n % 3 == 0:
				Props.grass(tufts, rng)
			else:
				Beach.shell(s, [Color("f4ecdc"), Color("e3a58c"), Color("cdbfa8")][n % 3])
		var blades := tufts.node(self, 0.0)
		blades.add_to_group("extra")  # the lightest graphics go without grass
		for node in [s.node(self, 0.0), blades]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _grove(_w: float, _h: float, _rng: RandomNumberGenerator) -> void:
	pass  # open sky and sea instead of bamboo


func _obstacle(o: Dictionary) -> void:
	match o.kind:
		"pohon":  # a palm, its foot walled with coral as wide as the game's circle
			_place(func(s, l):
				Beach.palm(s, l, 3.7, 0.65, 40)
				Beach.coral_ring(s, o.r), Vector3(o.x, 0, o.z))
		"drum":
			_place(func(s, _l): Beach.fish_crates(s), Vector3(o.x, 0, o.z))
		"pisang":
			_place(func(s, l): Beach.pandan(s, l), Vector3(o.x, 0, o.z))
		"batu":
			_place(func(s, _l):
				Props.rock(s, 0.6, Beach.CORAL.darkened(0.2))
				s.xform = s.xform.translated_local(Vector3(0.4, 0, 0.28))
				Props.rock(s, 0.32, Beach.CORAL.darkened(0.08))
				s.xform = s.xform.translated_local(Vector3(-0.86, 0, 0.06))
				Props.rock(s, 0.2, Beach.CORAL.darkened(0.28)), Vector3(o.x, 0, o.z))
		_:
			super(o)
