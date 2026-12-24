class_name Shapes
## Small helpers for building placeholder geometry in code.

static var _mats := {}


static func mat(color: Color, rough := 0.9) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), rough]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		_mats[key] = m
	return _mats[key]


static func _add(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat(color)
	node.position = pos
	parent.add_child(node)
	return node


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _add(parent, m, pos, color)


static func ball(parent: Node3D, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 16
	m.rings = 8
	return _add(parent, m, pos, color)


static func capsule(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 4
	return _add(parent, m, pos, color)


static func cylinder(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 14
	return _add(parent, m, pos, color)


static func ring(parent: Node3D, radius: float, width: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = radius - width
	m.outer_radius = radius
	var node := _add(parent, m, pos, color)
	node.scale.y = 0.1
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func text(parent: Node3D, value: String, pos: Vector3, color: Color, size := 64) -> Label3D:
	var l := Label3D.new()
	l.text = value
	l.position = pos
	l.modulate = color
	l.font_size = size
	l.outline_size = size / 5
	l.pixel_size = 0.008
	parent.add_child(l)
	return l


static func sandal(parent: Node3D, color: Color) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	box(root, Vector3(0.46, 0.07, 0.2), Vector3.ZERO, color)
	var strap := Color(0.12, 0.1, 0.1)
	box(root, Vector3(0.04, 0.05, 0.21), Vector3(0.08, 0.06, 0), strap)
	box(root, Vector3(0.14, 0.04, 0.04), Vector3(0.14, 0.06, 0), strap)
	return root
