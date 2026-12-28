extends RefCounted
## Builds one vertex-coloured mesh out of smooth shapes, so that many props can
## be drawn together. Vertex alpha says how much a point sways in the wind.

const PROP := preload("res://shaders/prop.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

var xform := Transform3D.IDENTITY  # where the next shapes are placed
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


func _vert(p: Vector3, normal: Vector3, color: Color, sway: float) -> int:
	_v.append(xform * p)
	_n.append((xform.basis * normal).normalized())
	_c.append(Color(color.r, color.g, color.b, sway))
	return _v.size() - 1


func _tri(a: int, b: int, c: int) -> void:
	# Godot treats clockwise triangles as the front; follow the normals.
	if (_v[c] - _v[a]).cross(_v[b] - _v[a]).dot(_n[a] + _n[b] + _n[c]) < 0.0:
		_i.append_array([a, c, b])
	else:
		_i.append_array([a, b, c])


## Joins rows of equally many points. colors and sway have one entry per row.
func grid(points: Array, normals: Array, colors: Array, closed := true, sway: Array = []) -> void:
	var start := _v.size()
	var n: int = points[0].size()
	for r in points.size():
		for k in n:
			_vert(points[r][k], normals[r][k], colors[r], sway[r] if sway else 0.0)
	for r in points.size() - 1:
		for k in n if closed else n - 1:
			var a := start + r * n + k
			var b := start + r * n + (k + 1) % n
			_tri(a, b, b + n)
			_tri(a, b + n, a + n)


## A box with rounded edges.
func box(center: Vector3, size: Vector3, color: Color, radius := 0.03, basis := Basis.IDENTITY) -> void:
	var h := size / 2.0
	if radius <= 0.0:  # sharp corners: a sixth of the triangles
		for axis in 3:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			for side in [-1.0, 1.0]:
				var corners := []
				for pair in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var p := Vector3.ZERO
					p[axis] = side * h[axis]
					p[u] = pair.x * h[u]
					p[v] = pair.y * h[v]
					corners.append(center + basis * p)
				var normal := Vector3.ZERO
				normal[axis] = side
				quad(corners[0], corners[1], corners[2], corners[3], basis * normal, color)
		return
	var r := minf(radius, minf(h.x, minf(h.y, h.z)) * 0.98)
	var inner := h - Vector3.ONE * r
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side in [-1.0, 1.0]:
			var points := []
			var normals := []
			for tv in [-h[v], -inner[v], inner[v], h[v]]:
				var row := PackedVector3Array()
				var row_n := PackedVector3Array()
				for tu in [-h[u], -inner[u], inner[u], h[u]]:
					var p := Vector3.ZERO
					p[axis] = side * h[axis]
					p[u] = tu
					p[v] = tv
					var core := p.clamp(-inner, inner)
					var normal := (p - core).normalized()
					row.append(center + basis * (core + normal * r))
					row_n.append(basis * normal)
				points.append(row)
				normals.append(row_n)
			grid(points, normals, [color, color, color, color], false)


## A round rod along a path, with its own thickness at each point.
func tube(path: Array, radii: Array, color: Color, sides := 8, sway: Array = [], caps := true) -> void:
	var points := []
	var normals := []
	var colors := []
	var across := Vector3.ZERO
	for i in path.size():
		var along: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if i == 0:
			across = along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.FORWARD).normalized()
		else:
			across = (across - along * across.dot(along)).normalized()
		var other := along.cross(across)
		var row := PackedVector3Array()
		var row_n := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			var out := across * cos(a) + other * sin(a)
			row.append(path[i] + out * radii[i])
			row_n.append(out)
		points.append(row)
		normals.append(row_n)
		colors.append(color)
	grid(points, normals, colors, true, sway)
	if not caps:
		return
	for end in [0, path.size() - 1]:
		var out: Vector3 = (path[end] - path[1 if end == 0 else end - 1]).normalized()
		var weight: float = sway[end] if sway else 0.0
		var middle := _vert(path[end], out, color, weight)
		var first := _v.size()
		for k in sides:
			_vert(points[end][k], out, color, weight)
		for k in sides:
			_tri(middle, first + k, first + (k + 1) % sides)


## A straight rod.
func rod(a: Vector3, b: Vector3, radius: float, color: Color, sides := 8) -> void:
	tube([a, b], [radius, radius], color, sides)


## A ball or egg shape; "lump" makes its surface uneven.
func blob(center: Vector3, radii: Vector3, color: Color, lump := 0.0, seg := 14, rings := 9,
		basis := Basis.IDENTITY, sway := 0.0) -> void:
	var points := []
	var normals := []
	var colors := []
	var sways := []
	for j in rings + 1:
		var t := PI * j / rings
		var row := PackedVector3Array()
		var row_n := PackedVector3Array()
		for k in seg:
			var a := TAU * k / seg
			var d := Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))
			var bump := 1.0 + lump * sin(d.x * 7.0 + center.x) * sin(d.y * 6.0 + center.y) * sin(d.z * 8.0 + center.z)
			row.append(center + basis * (d * radii * bump))
			row_n.append(basis * (d / radii).normalized())
		points.append(row)
		normals.append(row_n)
		colors.append(color)
		sways.append(sway)
	grid(points, normals, colors, true, sways)


func torus(center: Vector3, basis: Basis, radius: float, thick: float, color: Color, seg := 28, sides := 8) -> void:
	var points := []
	var normals := []
	var colors := []
	for j in seg + 1:
		var a := TAU * j / seg
		var out := Vector3(cos(a), sin(a), 0.0)
		var row := PackedVector3Array()
		var row_n := PackedVector3Array()
		for k in sides:
			var b := TAU * k / sides
			var normal := out * cos(b) + Vector3(0, 0, sin(b))
			row.append(center + basis * (out * radius + normal * thick))
			row_n.append(basis * normal)
		points.append(row)
		normals.append(row_n)
		colors.append(color)
	grid(points, normals, colors)


## Turns a profile of [radius, height, colour] around the vertical axis.
func lathe(center: Vector3, profile: Array, sides := 20) -> void:
	var points := []
	var normals := []
	var colors := []
	for i in profile.size():
		var before: Array = profile[maxi(i - 1, 0)]
		var after: Array = profile[mini(i + 1, profile.size() - 1)]
		var slope := Vector2(after[1] - before[1], before[0] - after[0]).normalized()
		var row := PackedVector3Array()
		var row_n := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			row.append(center + Vector3(cos(a) * profile[i][0], profile[i][1], sin(a) * profile[i][0]))
			row_n.append(Vector3(cos(a) * slope.x, slope.y, sin(a) * slope.x).normalized())
		points.append(row)
		normals.append(row_n)
		colors.append(profile[i][2])
	grid(points, normals, colors)


## A leaf blade that starts at "base", grows along "along" and droops.
func leaf(base: Vector3, along: Vector3, up: Vector3, length: float, width: float, color: Color,
		droop := 0.2, sway := 0.3, cup := 0.25, rows := 6) -> void:
	along = along.normalized()
	var side := along.cross(up).normalized()
	var normal := side.cross(along).normalized()
	var points := []
	var normals := []
	var colors := []
	var sways := []
	for i in rows:
		var t := i / float(rows - 1)
		var half := width / 2.0 * sin(PI * clampf(t * 0.9 + 0.06, 0.0, 1.0))
		var mid := base + along * length * t - Vector3.UP * droop * length * t * t
		var lift := normal * half * cup
		points.append(PackedVector3Array([mid - side * half + lift, mid, mid + side * half + lift]))
		normals.append(PackedVector3Array([(normal + side * cup).normalized(), normal, (normal - side * cup).normalized()]))
		colors.append(color.darkened(0.12 * (1.0 - t)))
		sways.append(sway * t)
	grid(points, normals, colors, false, sways)


## A flat four-sided face.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	grid([PackedVector3Array([a, b]), PackedVector3Array([d, c])],
		[PackedVector3Array([normal, normal]), PackedVector3Array([normal, normal])], [color, color], false)


## A flat face with any number of corners, bulging nowhere inwards.
func face(corners: Array, normal: Vector3, color: Color, sway := 0.0) -> void:
	var first := _v.size()
	for p: Vector3 in corners:
		_vert(p, normal, color, sway)
	for i in range(1, corners.size() - 1):
		_tri(first, first + i, first + i + 1)


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_INDEX] = _i
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


static func material(outline := 0.012) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PROP
	if outline > 0.0:
		var line := ShaderMaterial.new()
		line.shader = OUTLINE
		line.set_shader_parameter("width", outline)
		mat.next_pass = line
	return mat


## Adds what has been built to the scene as one mesh.
func node(parent: Node, outline := 0.012) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	if _v.is_empty():
		parent.add_child(out)
		return out
	out.mesh = mesh()
	out.material_override = material(outline)
	parent.add_child(out)
	return out
