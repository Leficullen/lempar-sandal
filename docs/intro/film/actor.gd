extends Kid
## One of the game's children, dressed and posed for the film: finer hair light,
## bare feet for all, hands that hold, and a face that is told what to feel.

const Puppet := preload("puppet.gd")
const Face := preload("face.gd")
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
var features: Face
var gaze = null  # a place in the world the eyes are on, or nothing
var head_at := Vector3.ZERO  # where the head was in the last picture, in the world
var hand_at := {}  # and the hands
var wanted := []  # bones whose places are wanted as drawn, in
var places := {}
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
	if CAST[who][1][0] in [5, 6, 9, 1]:
		_hang_hair()
	var girl := who in ["cepol", "jilbab", "lurus", "bob", "kepang"]
	features = Face.new(girl, fposmod(CAST.keys().find(who) * 0.618, 1.0))
	features.plaster = who == "jagoan"
	add_child(features)
	_face.set_shader_parameter("overlay", features.get_texture())
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	play("idle", 0.2)
	skeleton.skeleton_updated.connect(_carry)


func play(clip: String, when: float) -> void:
	if player.current_animation != clip:
		player.play(clip, 0.0)
		player.speed_scale = 0.0
	var long := player.current_animation_length
	player.seek(fposmod(when, long) if clip in LOOPING else clampf(when, 0.0, long - 0.001), true)


## Movements one after another, each melting into the next: marks of
## [when, clip, seconds into it, how fast, seconds to melt].
func clips(t: float, marks: Array) -> void:
	var i := 0
	while i + 1 < marks.size() and t >= marks[i + 1][0]:
		i += 1
	var first := i
	while first > 0 and t < marks[first][0] + marks[first][4]:
		first -= 1
	_seek(marks[first], t)
	for j in range(first + 1, i + 1):
		var before: Array[Transform3D] = []
		for b in skeleton.get_bone_count():
			before.append(skeleton.get_bone_pose(b))
		_seek(marks[j], t)
		var u := smoothstep(0.0, 1.0, (t - marks[j][0]) / marks[j][4])
		for b in before.size():
			skeleton.set_bone_pose(b, before[b].interpolate_with(skeleton.get_bone_pose(b), u))


func _seek(mark: Array, t: float) -> void:
	play(mark[1], mark[2] + (t - mark[0]) * mark[3])


## Stars round the head of somebody who has been hit.
func stars(on: bool, t: float) -> void:
	_stars.visible = on
	_ko = t


func face(mood: String) -> void:
	features.mood = mood


## The face `dt` seconds on, seen by `camera` in a picture `across` pixels wide.
func feel_on(dt: float, camera: Camera3D, across: float) -> void:
	var skull := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")) * skeleton.get_bone_global_rest(skeleton.find_bone("head")).affine_inverse()
	if gaze != null:
		var way: Vector3 = (skull.basis.orthonormalized().inverse() * ((gaze as Vector3) - skull * HEAD)).normalized()
		features.look = Vector2(clampf(atan2(way.x, maxf(way.z, 0.05)) / 0.6, -1.0, 1.0), clampf(way.y / 0.45, -1.0, 1.0))
	else:
		features.look = Vector2.ZERO
	var far := maxf(camera.global_position.distance_to(skull * HEAD), 0.05)
	features.fit(0.24 * scale.x / far / (2.0 * tan(deg_to_rad(camera.fov) / 2.0)) * across)
	features.step(dt)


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
	head_at = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")) * Vector3(0, 0.07, 0)
	for side in ["l", "r"]:
		hand_at[side] = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + side)).origin
	for bone in wanted:
		places[bone] = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	if _stars.visible:
		_circle_stars()
		_stars.global_position.y -= 0.14
	for one in _bounds:
		if one.on and is_instance_valid(one.thing) and one.thing.is_inside_tree():
			var bone := skeleton.global_transform * skeleton.get_bone_global_pose(one.bone)
			var at: Transform3D = Transform3D(bone.basis.orthonormalized(), bone.origin) * one.offset
			one.thing.global_transform = at if one.from == null else (one.from as Transform3D).interpolate_with(at, one.share)


func shoulder(side: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + side)).origin


## A place in the world, as a pose would write it.
func here(at: Vector3) -> Vector3:
	return skeleton.global_transform.affine_inverse() * at


## Puts long hair on a bone of its own, for puppet.gd to swing.
func _hang_hair() -> void:
	var bone := skeleton.add_bone("hair")
	var head := skeleton.find_bone("head")
	skeleton.set_bone_parent(bone, head)
	var place := Transform3D(Basis(), Puppet.NAPE)
	skeleton.set_bone_rest(bone, skeleton.get_bone_global_rest(head).affine_inverse() * place)
	skeleton.reset_bone_pose(bone)
	puppet.hair = bone
	for mesh: MeshInstance3D in find_children("*Hair_*", "MeshInstance3D", true, false):
		var skin: Skin = mesh.skin.duplicate()
		var bind := skin.get_bind_count()
		skin.add_bind(bone, place.affine_inverse())
		mesh.skin = skin
		mesh.mesh = _remake(mesh.mesh, "hangs", func(arrays: Array) -> void:
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			for i in points.size():
				var loose := smoothstep(1.13, 1.02, points[i].y)
				bones[i * 4 + 3] = bind
				for k in 3:
					weights[i * 4 + k] *= 1.0 - loose
				weights[i * 4 + 3] = loose
			arrays[Mesh.ARRAY_BONES] = bones
			arrays[Mesh.ARRAY_WEIGHTS] = weights)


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
		if mesh.has_meta("parts"):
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
