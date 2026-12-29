extends Kid
## One of the game's children, dressed and posed for the film: finer hair light,
## bare feet for all, hands that hold, and a face that is told what to feel.

const Puppet := preload("puppet.gd")
## Hair, skin, shorts and sandal, as in looks.gd, then how big.
const CAST := {
	"jagoan": [0, [0, 1, 1, 0], 1.0], "cepol": [0, [4, 0, 1, 0], 0.97], "jilbab": [0, [7, 2, 4, 0], 0.97],
	"lurus": [0, [9, 1, 3, 0], 0.96], "klimis": [0, [8, 1, 2, 0], 1.0],
	"ketua": [1, [1, 3, 4, 1], 1.12], "cepak": [1, [11, 4, 0, 1], 1.04], "bob": [1, [5, 0, 4, 1], 1.0],
	"kepang": [1, [6, 1, 1, 1], 0.99], "jambul": [1, [2, 3, 2, 1], 1.05],
}
const HEAD := Vector3(0, 1.20, 0.03)  # the middle of the head, for its light

static var _cut := {}  # meshes already worked on

var puppet := Puppet.new()
var _bounds: Array[Dictionary] = []


func cast(who: String, at: Vector3, yaw: float) -> void:
	setup(CAST[who][0], 0, "kampung", -1, CAST[who][1])
	scale *= CAST[who][2]
	position = at
	rotation = Vector3(0, deg_to_rad(yaw), 0)
	set_process(false)
	skeleton.add_child(puppet)
	skeleton.move_child(puppet, head_look.get_index())
	for mesh: MeshInstance3D in find_children("Hair_*", "MeshInstance3D", true, false):
		if who == "jagoan":
			_own_hair(mesh)
		elif who != "jilbab":
			mesh.mesh = _rounded(mesh.mesh)
	for mesh: MeshInstance3D in find_children("Home", "MeshInstance3D", true, false):
		mesh.mesh = _tucked(mesh.mesh)
	if who == "jilbab":
		for mesh: MeshInstance3D in find_children("HomeVeil", "MeshInstance3D", true, false):
			mesh.mesh = _barefoot(mesh.mesh)
	play("idle", 0.2)
	skeleton.skeleton_updated.connect(_carry)


func play(clip: String, when: float) -> void:
	if player.current_animation != clip:
		player.play(clip, 0.0)
		player.speed_scale = 0.0
	player.seek(fposmod(when, player.current_animation_length), true)


func face(mood: String) -> void:
	_face.set_shader_parameter("overlay", _faces[mood])


## `thing` goes wherever a hand goes, laid against the palm by `offset`. With
## `from`, it is drawn into the hand from there as `share` grows to 1.
func hold(thing: Node3D, side: String, offset: Transform3D, from = null) -> Dictionary:
	return tie(thing, "hand_" + side, Transform3D(Basis(), Vector3(0, 0.07, 0)) * offset, from)


## The same with any bone.
func tie(thing: Node3D, bone: String, offset: Transform3D, from = null) -> Dictionary:
	var bound := {"thing": thing, "bone": skeleton.find_bone(bone), "offset": offset, "from": from, "share": 1.0, "on": true}
	_bounds.append(bound)
	return bound


func _carry() -> void:
	if not is_inside_tree():
		return
	for one in _bounds:
		if one.on and is_instance_valid(one.thing) and one.thing.is_inside_tree():
			var bone := skeleton.global_transform * skeleton.get_bone_global_pose(one.bone)
			var at: Transform3D = Transform3D(bone.basis.orthonormalized(), bone.origin) * one.offset
			one.thing.global_transform = at if one.from == null else (one.from as Transform3D).interpolate_with(at, one.share)


## A place in the world, as a pose would write it.
func here(at: Vector3) -> Vector3:
	return skeleton.global_transform.affine_inverse() * at


## Hair takes the light as one round head, with its locks showing through, and
## not as so many separate pipes.
static func _rounded(mesh: ArrayMesh, amount := 0.62) -> ArrayMesh:
	return _remake(mesh, "round", func(arrays: Array) -> void:
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in points.size():
			normals[i] = normals[i].lerp((points[i] - HEAD).normalized(), amount).normalized()
		arrays[Mesh.ARRAY_NORMAL] = normals)


## A shirt a little shorter, or its hem comes through the knees of a deep squat.
static func _tucked(mesh: ArrayMesh) -> ArrayMesh:
	return _remake(mesh, "tucked", func(arrays: Array) -> void:
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in points.size():
			if roundi(colors[i].r * 255.0) == 0 and points[i].y < 0.74:
				points[i].y = remap(points[i].y, 0.589, 0.74, 0.668, 0.74)
		arrays[Mesh.ARRAY_VERTEX] = points)


## Without the shoes: the last colour of the strip (see kid.gd's CAMPUS).
static func _barefoot(mesh: ArrayMesh) -> ArrayMesh:
	return _remake(mesh, "bare", func(arrays: Array) -> void:
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var out := PackedInt32Array()
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for t in range(0, index.size(), 3):
			var v := index[t]
			if roundi(colors[v].r * 255.0) == 1 and uvs[v].x > 0.8:
				continue
			out.append_array([v, index[t + 1], index[t + 2]])
		arrays[Mesh.ARRAY_INDEX] = out)


static func _remake(mesh: ArrayMesh, how: String, change: Callable) -> ArrayMesh:
	var key := [mesh, how]
	if not _cut.has(key):
		var arrays := mesh.surface_get_arrays(0)
		change.call(arrays)
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.set_meta("parts", mesh.get_meta("parts"))
		_cut[key] = out
	return _cut[key]


## The cut made for the film by hair.py, in place of the game's.
func _own_hair(old: MeshInstance3D) -> void:
	var made := GLTFDocument.new()
	var state := GLTFState.new()
	made.append_from_file((get_script() as Script).resource_path.get_base_dir().path_join("jagoan_hair.glb"), state)
	var scene := made.generate_scene(state)
	var from: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var arrays := from.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var head := skeleton.find_bone("head")
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for b in old.skin.get_bind_count():  # the skin counts its own way
		if old.skin.get_bind_bone(b) == head or old.skin.get_bind_name(b) == &"head":
			head = b
			break
	for i in points.size():
		normals[i] = normals[i].lerp((points[i] - HEAD).normalized(), 0.55).normalized()
		bones.append_array([head, 0, 0, 0])
		weights.append_array([1.0, 0.0, 0.0, 0.0])
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(Color(0, 0, 0))
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.set_meta("parts", old.mesh.get_meta("parts"))
	old.mesh = mesh
	scene.free()
