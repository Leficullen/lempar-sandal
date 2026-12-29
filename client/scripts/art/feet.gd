extends SkeletonModifier3D
## Keeps a child out of the ground. The movements, the blends between them and
## the lean of a child turning at a run can all dip a toe, a heel or a knee under
## it, so the hips are lifted by however far the lowest of them went. A child in
## the air is left alone.

const BONES := ["foot_l", "foot_r", "ball_l", "ball_r", "calf_l", "calf_r"]

## The mesh's outermost skin on each of those bones, in the bone's own space, as
## [bone, point] pairs. Every child has the same body, so it is found only once.
static var _soles := {}

var _points: Array = []
var _child: Node3D  # its origin is at ground level


func stand_on(child: Node3D, body: MeshInstance3D, skeleton: Skeleton3D) -> void:
	_child = child
	if not _soles.has(body.mesh):
		_soles[body.mesh] = _find(body, skeleton)
	_points = _soles[body.mesh]


## The vertices that stick out furthest, in each of 26 directions, on each bone.
static func _find(body: MeshInstance3D, skeleton: Skeleton3D) -> Array:
	var skin := body.skin
	var wanted := {}  # skin bind -> skeleton bone
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(i))
		if skeleton.get_bone_name(bone) in BONES:
			wanted[i] = bone
	var directions: Array[Vector3] = []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x or y or z:
					directions.append(Vector3(x, y, z).normalized())
	var best := {}  # [bind, direction] -> [reach, point]
	for surface in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := bones.size() / vertices.size()
		for v in vertices.size():
			var main := v * each
			for k in range(v * each + 1, (v + 1) * each):
				if weights[k] > weights[main]:
					main = k
			var bind := bones[main]
			if not wanted.has(bind):
				continue
			var point := skin.get_bind_pose(bind) * vertices[v]
			for d in directions.size():
				var key := Vector2i(bind, d)
				var reach := point.dot(directions[d])
				if not best.has(key) or reach > best[key][0]:
					best[key] = [reach, point]
	var found := {}  # the same vertex often wins in several directions
	for key: Vector2i in best:
		found[[wanted[key.x], best[key][1]]] = true
	return found.keys()


func _process_modification() -> void:
	var skeleton := get_skeleton()
	var world := skeleton.global_transform
	var ground := _child.global_position.y
	var lowest := ground
	var bone := -1
	var pose := Transform3D.IDENTITY
	for pair in _points:
		if pair[0] != bone:
			bone = pair[0]
			pose = world * skeleton.get_bone_global_pose(bone)
		lowest = minf(lowest, (pose * (pair[1] as Vector3)).y)
	if lowest >= ground:
		return
	var hips := skeleton.find_bone("pelvis")
	var at := skeleton.get_bone_global_pose(hips)
	at.origin += world.basis.inverse() * Vector3(0, ground - lowest, 0)
	skeleton.set_bone_global_pose(hips, at)
