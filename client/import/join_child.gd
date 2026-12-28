@tool
extends EditorScenePostImport
## Joins the child model's many parts into a few meshes as it is imported, so
## that a dressed child takes three draws instead of eight or more: the body, an
## outfit and the hair. No point is moved or dropped. Each point remembers which
## part it came from in the red of its colour, and `toon.gdshader` looks up that
## part's colours. Shadows come from separate, much simpler meshes.
##
## After changing this file, reimport the model:
##   rm client/.godot/imported/anak.glb-* && godot --headless --path client --import

const BODY := ["Human", "Head", "Neck"]
const OUTFITS := {
	"Home": ["Shirt", "Print", "Shorts"],
	"HomeVeil": ["ShirtLong", "Slacks"],
	"Beach": ["Singlet", "Shorts"],
	"SchoolBoy": ["ShirtTucked", "Shorts", "Trim_boy", "Cap"],
	"SchoolGirl": ["ShirtTucked", "ShortsUnder", "Skirt", "Trim_girl", "Cap"],
	"SchoolVeil": ["ShirtLong", "ShortsUnder", "Skirt", "Trim_girl"],
	"Campus": ["Jacket", "Slacks"],
	"Guest": ["ShirtTucked", "Slacks"],
	"GuestVeil": ["ShirtLong", "Slacks"],
}
## Too small for a shadow worth drawing.
const SHADELESS := ["Print", "Neck", "Trim_boy", "Trim_girl"]
## How far a shadow's shape may stray from the child's, in metres: less than a
## dot of the sharpest shadow map.
const SHADOW_ERROR := 0.012
## A thinned skirt folds differently over a seated child's knees.
const SHADED_WHOLE := ["Skirt"]

var _pieces := {}  # name -> [{part, arrays, lods}], one for each surface


func _post_import(scene: Node) -> Object:
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var hairs := []
	var skin: Skin
	for node: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", false, false):
		var name := str(node.name)
		_pieces[name] = _read(node)
		if name.begins_with("Hair_"):
			hairs.append(name)
		skin = node.skin  # all of them have the same
		skeleton.remove_child(node)
		node.free()
	_add(scene, skeleton, skin, "Body", _join(BODY))
	for outfit: String in OUTFITS:
		_add(scene, skeleton, skin, outfit, _join(OUTFITS[outfit]))
		if not outfit.begins_with("Guest"):  # they are merged into a crowd, which casts its own
			_add(scene, skeleton, skin, "Shade_" + outfit, _shade(BODY + OUTFITS[outfit]))
	for hair: String in hairs:
		_add(scene, skeleton, skin, hair, _join([hair]))
		_add(scene, skeleton, skin, "Shade_" + hair, _shade([hair]))
	return scene


func _add(scene: Node, skeleton: Skeleton3D, skin: Skin, name: String, mesh: ArrayMesh) -> void:
	var node := MeshInstance3D.new()
	node.name = name
	node.mesh = mesh
	node.skin = skin
	skeleton.add_child(node)
	node.owner = scene
	node.skeleton = NodePath("..")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if name.begins_with("Shade_") \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _read(node: MeshInstance3D) -> Array:
	var out := []
	for i in node.mesh.get_surface_count():
		var arrays := node.mesh.surface_get_arrays(i)
		var material: BaseMaterial3D = node.mesh.surface_get_material(i)
		var cut := 0.0
		if material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			cut = material.alpha_scissor_threshold
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		importer.generate_lods(60.0, 25.0, [])
		var lods := [[0.0, arrays[Mesh.ARRAY_INDEX]]]
		for level in importer.get_surface_lod_count(0):
			lods.append([importer.get_surface_lod_size(0, level), importer.get_surface_lod_indices(0, level)])
		out.append({"arrays": arrays, "lods": lods, "part": {
			"name": "cap" if node.name == "Cap" else material.resource_name,
			"texture": material.albedo_texture, "tint": material.albedo_color, "cut": cut}})
	return out


## The coarsest version of a piece that strays no further than `error`.
func _within(piece: Dictionary, error: float) -> PackedInt32Array:
	var best: PackedInt32Array = piece.lods[0][1]
	for lod in piece.lods:
		if lod[0] <= error and lod[1].size() < best.size():
			best = lod[1]
	return best


func _join(names: Array) -> ArrayMesh:
	var parts := []
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var pieces := []
	var errors := {}
	for name: String in names:
		for piece: Dictionary in _pieces[name]:
			var number := -1
			for i in parts.size():
				if parts[i].name == piece.part.name:
					number = i
			if number < 0:
				number = parts.size()
				parts.append(piece.part)
			pieces.append([points.size(), piece])
			var count: int = piece.arrays[Mesh.ARRAY_VERTEX].size()
			points.append_array(piece.arrays[Mesh.ARRAY_VERTEX])
			normals.append_array(piece.arrays[Mesh.ARRAY_NORMAL])
			var own_uvs = piece.arrays[Mesh.ARRAY_TEX_UV]
			var own_colors := PackedColorArray()
			own_colors.resize(count)
			own_colors.fill(Color(number / 255.0, 0, 0))
			if own_uvs == null:
				own_uvs = PackedVector2Array()
				own_uvs.resize(count)
			uvs.append_array(own_uvs)
			colors.append_array(own_colors)
			bones.append_array(piece.arrays[Mesh.ARRAY_BONES])
			weights.append_array(piece.arrays[Mesh.ARRAY_WEIGHTS])
			for lod in piece.lods:
				errors[lod[0]] = true
	# The joined mesh has every version that any of its pieces has.
	var all := PackedInt32Array()
	var lods := {}
	var steps := errors.keys()
	steps.sort()
	for error: float in steps:
		var indices := PackedInt32Array()
		for pair in pieces:
			for index in _within(pair[1], error):
				indices.append(index + pair[0])
		_keep_step(error, indices, all, lods)
		if error == 0.0:
			all = indices
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = all
	var mesh := ArrayMesh.new()
	# Never with compressed attributes: that tears a mesh that follows bones apart.
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	mesh.set_meta("parts", parts)
	return mesh


## Adds a coarser version to `lods` if it saves enough to be worth it.
func _keep_step(error: float, indices: PackedInt32Array, all: PackedInt32Array, lods: Dictionary) -> void:
	var last := all.size() if lods.is_empty() else (lods[lods.keys()[-1]] as PackedInt32Array).size()
	if error > 0.0 and indices.size() < last * 0.8:
		lods[error] = indices


## A rough shape of all of these, for the shadow alone, and rougher ones for when
## it is far off.
func _shade(names: Array) -> ArrayMesh:
	var points := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var steps := [0.0]
	for name: String in names:
		for piece: Dictionary in _pieces[name]:
			for lod in piece.lods:
				if lod[0] > SHADOW_ERROR and lod[0] not in steps:
					steps.append(lod[0])
	steps.sort()
	var all := PackedInt32Array()
	var lods := {}
	var moved := {}  # only the points still used, and each place on a piece once
	for step: float in steps:
		var indices := PackedInt32Array()
		for name: String in names:
			if name in SHADELESS:
				continue
			for piece: Dictionary in _pieces[name]:
				var error := maxf(step, SHADOW_ERROR)
				if step == 0.0 and name in SHADED_WHOLE:
					error = 0.0
				for index in _within(piece, error):
					var at: Vector3 = piece.arrays[Mesh.ARRAY_VERTEX][index]
					var key := [name, at]
					if not moved.has(key):
						moved[key] = points.size()
						points.append(at)
						bones.append_array(piece.arrays[Mesh.ARRAY_BONES].slice(index * 4, index * 4 + 4))
						weights.append_array(piece.arrays[Mesh.ARRAY_WEIGHTS].slice(index * 4, index * 4 + 4))
					indices.append(moved[key])
		_keep_step(step, indices, all, lods)
		if step == 0.0:
			all = indices
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = all
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	var flat := StandardMaterial3D.new()
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, flat)
	return mesh
