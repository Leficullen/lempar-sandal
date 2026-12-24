class_name Field
extends Node3D
## Placeholder neighbourhood play area, sized from the simulation config.

const CHALK := Color("f3ead6")


func build(cfg: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	var w: float = cfg.fieldHalfW
	var h: float = cfg.fieldHalfH
	_flat(Shapes.box(self, Vector3(90, 0.2, 70), Vector3(0, -0.12, 0), Color("7f9a52")))
	_flat(Shapes.box(self, Vector3(w * 2 + 1, 0.2, h * 2 + 1), Vector3(0, -0.1, 0), Color("c89a66")))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 140:  # pebbles and worn patches
		var p := Vector3(rng.randf_range(-w, w), 0.0, rng.randf_range(-h, h))
		var patch := Shapes.cylinder(self, 1.0, 1.0, 0.004, p, Color("bd8d5a") if i % 2 else Color("d2a873"))
		patch.scale = Vector3.ONE * rng.randf_range(0.05, 0.45)
		patch.scale.y = 1.0
		_flat(patch)
	for z in [-h, h]:
		_line(Vector3(w * 2, 0.02, 0.09), Vector3(0, 0.01, z))
	for x in [-w, w]:
		_line(Vector3(0.09, 0.02, h * 2), Vector3(x, 0.01, 0))
	_line(Vector3(0.18, 0.02, h * 1.4), Vector3(cfg.lineX, 0.012, 0))
	Shapes.text(self, "GARIS LEMPAR", Vector3(cfg.lineX - 0.5, 0.03, h * 0.7 - 1.2), CHALK, 56).rotation = Vector3(-PI / 2, PI / 2, 0)
	Shapes.ring(self, cfg.buildReach, 0.07, Vector3(0, 0.02, 0), CHALK)
	for o in cfg.obstacles:
		_obstacle(o)
	_houses(w, h)
	_greenery(w, h, rng)
	_fence(w, h)
	_flag(Vector3(w + 1.6, 0, -h + 1))
	_bunting(w, h)


## Ground is level, so its shadow would only stripe itself.
func _flat(mesh: MeshInstance3D) -> void:
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _line(size: Vector3, pos: Vector3) -> void:
	Shapes.box(self, size, pos, CHALK)


func _obstacle(o: Dictionary) -> void:
	var p := Vector3(o.x, 0, o.z)
	var r: float = o.r
	match o.kind:
		"pohon":
			Shapes.cylinder(self, r * 0.55, r * 0.8, 1.8, p + Vector3(0, 0.9, 0), Color("6b4a30"))
			for off in [Vector3(0, 2.5, 0), Vector3(0.6, 2.2, 0.2), Vector3(-0.5, 2.3, -0.3)]:
				Shapes.ball(self, 0.75, p + off, Color("4f7d36"))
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


func _greenery(w: float, h: float, rng: RandomNumberGenerator) -> void:
	for side in [-1.0, 1.0]:
		var z := -h
		while z <= h:
			var p := Vector3(side * (w + 2.8 + rng.randf_range(0, 1.2)), 0, z + rng.randf_range(-0.5, 0.5))
			Shapes.cylinder(self, 0.14, 0.18, 1.6, p + Vector3(0, 0.8, 0), Color("7c8a45"))
			for k in 5:  # banana leaves
				var leaf := Shapes.ball(self, 0.5, p, Color("5f9440") if k % 2 else Color("77ab4a"))
				var a := k * TAU / 5.0 + rng.randf()
				leaf.position = p + Vector3(cos(a) * 0.55, 1.75, sin(a) * 0.55)
				leaf.scale = Vector3(1.5, 0.16, 0.55)
				leaf.rotation = Vector3(0, -a, -0.35)
			z += 3.1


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
