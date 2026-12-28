extends RefCounted
## Onlookers that stay put. Each is dressed and posed as a Kid, then taken as a
## still mesh, thinned to a quarter and merged with the others that share a
## material: a whole crowd costs a handful of draw calls instead of thirty-odd
## for each child. They have no outline, which at this distance does not show.

const SHADER := preload("res://shaders/crowd.gdshader")
const KEEP := 0.25  # of the triangles; they are only ever seen from far off
static var _built := {}  # the spots -> [mesh], as a rematch wants the same ones
static var _thinned := {}  # mesh -> the indices of each of its parts, the same for any pose


## `spots` are [position, facing, what they do]; `field` must be in the tree.
static func build(field: Node3D, spots: Array) -> Node3D:
	var key := str(spots)
	if not _built.has(key):
		_built[key] = _bake(field, spots)
	var crowd := Node3D.new()
	for mesh: ArrayMesh in _built[key]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.add_to_group("extra")  # the lightest graphics go without them
		crowd.add_child(node)
	return crowd


static func _bake(field: Node3D, spots: Array) -> Array:
	var groups := {}  # what the material is made of -> its arrays
	for i in spots.size():
		var kid := Kid.new()
		field.add_child(kid)
		kid.setup(i % 2, (i * 3 + 1) % Kid.LOOKS.size(), "stulo", i)
		kid.position = spots[i][0]
		kid.rotation.y = -spots[i][1]
		var clip: String = "sit" if spots[i][2] == "study" else spots[i][2]
		kid.player.play(clip)
		kid.player.seek(kid.player.get_animation(clip).length * (0.1 + 0.13 * (i % 6)), true)
		# The skeleton would take the pose up later in the frame: it is wanted now.
		kid.skeleton.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
		for mesh: MeshInstance3D in kid.find_children("*", "MeshInstance3D", true, false):
			if mesh.skin:  # not the stars of a knock-out
				_take(groups, field, mesh)
		kid.free()
	var meshes := []
	for group: Dictionary in groups.values():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for part in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
			arrays[part] = group[part]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, group.material)
		meshes.append(mesh)
	return meshes


## Adds a child's mesh, as posed, to the groups its parts belong to: those that
## look the same but for their tint.
static func _take(groups: Dictionary, field: Node3D, mesh: MeshInstance3D) -> void:
	var posed := mesh.bake_mesh_from_current_skeleton_pose()
	var place := field.global_transform.affine_inverse() * mesh.global_transform
	var turn := Transform3D(place.basis.orthonormalized())
	var arrays := posed.surface_get_arrays(0)
	var points: PackedVector3Array = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var normals: PackedVector3Array = turn * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var material: ShaderMaterial = mesh.material_override
	var parts := _thin(mesh.mesh)
	for part in parts.size():
		var tint: Color = material.get_shader_parameter("tints")[part]
		if tint.a == 0.0:
			continue
		var look: Vector4 = material.get_shader_parameter("looks")[part]
		var picture: int = material.get_shader_parameter("pictures")[part]
		var overlay = material.get_shader_parameter("overlay") if picture == Kid.OVERLAY else null
		var texture = material.get_shader_parameter("picture_%d" % picture) if picture in [1, 2, 3] else null
		var made_of := [texture, overlay, look]
		if not groups.has(made_of):
			var copy := ShaderMaterial.new()
			copy.shader = SHADER
			if texture:
				copy.set_shader_parameter("albedo_tex", texture)
			if overlay:
				copy.set_shader_parameter("overlay", overlay)
			copy.set_shader_parameter("softness", look.x)
			copy.set_shader_parameter("fill", look.y)
			copy.set_shader_parameter("cast_shadows", look.z)
			copy.set_shader_parameter("alpha_cut", look.w)
			groups[made_of] = {"material": copy, Mesh.ARRAY_VERTEX: PackedVector3Array(),
				Mesh.ARRAY_NORMAL: PackedVector3Array(), Mesh.ARRAY_TEX_UV: PackedVector2Array(),
				Mesh.ARRAY_COLOR: PackedColorArray(), Mesh.ARRAY_INDEX: PackedInt32Array()}
		var group: Dictionary = groups[made_of]
		var moved := {}  # vertex here -> vertex in the group; the unused ones stay
		for index in parts[part]:
			var at: int = moved.get(index, -1)
			if at < 0:
				at = group[Mesh.ARRAY_VERTEX].size()
				moved[index] = at
				group[Mesh.ARRAY_VERTEX].append(points[index])
				group[Mesh.ARRAY_NORMAL].append(normals[index])
				group[Mesh.ARRAY_TEX_UV].append(uvs[index])
				group[Mesh.ARRAY_COLOR].append(tint)
			group[Mesh.ARRAY_INDEX].append(at)


## The triangles to keep of each part of a child's mesh.
static func _thin(source: Mesh) -> Array:
	if not _thinned.has(source):
		var arrays := source.surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var all: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var out := []
		for part in source.get_meta("parts").size():
			out.append(PackedInt32Array())
		for t in range(0, all.size(), 3):
			var own: PackedInt32Array = out[colors[all[t]].r8]
			for k in 3:
				own.append(all[t + k])
			out[colors[all[t]].r8] = own
		for part in out.size():
			var whole: PackedInt32Array = out[part]
			arrays[Mesh.ARRAY_INDEX] = whole
			var importer := ImporterMesh.new()
			importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
			importer.generate_lods(60.0, 25.0, [])
			for level in importer.get_surface_lod_count(0):
				out[part] = importer.get_surface_lod_indices(0, level)
				if out[part].size() <= whole.size() * KEEP:
					break
		_thinned[source] = out
	return _thinned[source]
