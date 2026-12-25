extends RefCounted
## Onlookers that stay put. Each is dressed and posed as a Kid, then taken as a
## still mesh, thinned to a quarter and merged with the others that share a
## material: a whole crowd costs a handful of draw calls instead of thirty-odd
## for each child. They have no outline, which at this distance does not show.

const SHADER := preload("res://shaders/crowd.gdshader")
const KEEP := 0.25  # of the triangles; they are only ever seen from far off
const PASSED_ON := ["albedo_tex", "overlay", "alpha_cut", "softness", "fill", "cast_shadows"]

static var _built := {}  # the spots -> [mesh], as a rematch wants the same ones
static var _thinned := {}  # [mesh, surface] -> its indices, the same for any pose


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


## Adds a child's mesh, as posed, to the group of its material.
static func _take(groups: Dictionary, field: Node3D, mesh: MeshInstance3D) -> void:
	var posed := mesh.bake_mesh_from_current_skeleton_pose()
	var place := field.global_transform.affine_inverse() * mesh.global_transform
	var turn := Transform3D(place.basis.orthonormalized())
	for surface in posed.get_surface_count():
		var material: ShaderMaterial = mesh.get_surface_override_material(surface)
		var made_of := PASSED_ON.map(func(name: String): return material.get_shader_parameter(name))
		if not groups.has(made_of):
			var copy := ShaderMaterial.new()
			copy.shader = SHADER
			for n in PASSED_ON.size():
				if made_of[n] != null:
					copy.set_shader_parameter(PASSED_ON[n], made_of[n])
			groups[made_of] = {"material": copy, Mesh.ARRAY_VERTEX: PackedVector3Array(),
				Mesh.ARRAY_NORMAL: PackedVector3Array(), Mesh.ARRAY_TEX_UV: PackedVector2Array(),
				Mesh.ARRAY_COLOR: PackedColorArray(), Mesh.ARRAY_INDEX: PackedInt32Array()}
		var group: Dictionary = groups[made_of]
		var arrays := posed.surface_get_arrays(surface)
		var points: PackedVector3Array = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var normals: PackedVector3Array = turn * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		var uvs = arrays[Mesh.ARRAY_TEX_UV]  # ears and the like have none
		var tint: Color = material.get_shader_parameter("tint")
		var moved := {}  # vertex here -> vertex in the group; the unused ones stay
		for index in _thin(mesh.mesh, surface):
			var at: int = moved.get(index, -1)
			if at < 0:
				at = group[Mesh.ARRAY_VERTEX].size()
				moved[index] = at
				group[Mesh.ARRAY_VERTEX].append(points[index])
				group[Mesh.ARRAY_NORMAL].append(normals[index])
				group[Mesh.ARRAY_TEX_UV].append(uvs[index] if uvs != null else Vector2.ZERO)
				group[Mesh.ARRAY_COLOR].append(tint)
			group[Mesh.ARRAY_INDEX].append(at)


static func _thin(source: Mesh, surface: int) -> PackedInt32Array:
	var key := [source, surface]
	if not _thinned.has(key):
		var arrays := source.surface_get_arrays(surface)
		var all: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		importer.generate_lods(60.0, 25.0, [])
		var chosen := all
		for level in importer.get_surface_lod_count(0):
			chosen = importer.get_surface_lod_indices(0, level)
			if chosen.size() <= all.size() * KEEP:
				break
		_thinned[key] = chosen
	return _thinned[key]
