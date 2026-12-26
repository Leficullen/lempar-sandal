extends Node3D
## Rings under the children a tap would do something to, shown while you hold
## the sandal: green for a friend to pass to, red for an enemy standing still.

const MeshKit := preload("res://scripts/art/meshkit.gd")
const COLORS := {"pass": Color("8dff5a"), "hit": Color("ff5a45")}

var _meshes := {}  # kind -> the ring's mesh, shared
var _rings: Array[MeshInstance3D] = []


## `marks` are [kind, position].
func show_marks(marks: Array) -> void:
	while _rings.size() < marks.size():
		var ring := MeshInstance3D.new()
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.material_override = MeshKit.material(0.0)
		add_child(ring)
		_rings.append(ring)
	for i in _rings.size():
		_rings[i].visible = i < marks.size()
		if not _rings[i].visible:
			continue
		var kind: String = marks[i][0]
		if not _meshes.has(kind):
			var kit := MeshKit.new()
			kit.torus(Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2), 0.52, 0.055, COLORS[kind], 28, 5)
			_meshes[kind] = kit.mesh()
		_rings[i].mesh = _meshes[kind]
		_rings[i].position = marks[i][1] + Vector3.UP * 0.06
