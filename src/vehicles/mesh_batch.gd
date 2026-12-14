extends RefCounted
## Assemble static car parts into a single draw per finish. All winding is resolved
## against an outward hint so that the same sections work on both sides.

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, color: Color) -> void:
	var normal := (c - a).cross(d - b).normalized()
	if normal.is_zero_approx():
		return
	var index := _vertices.size()
	if normal.dot(outward) > 0.0:
		_indices.append_array(PackedInt32Array([index, index + 2, index + 1, index, index + 3, index + 2]))
	else:
		normal = -normal
		_indices.append_array(PackedInt32Array([index, index + 1, index + 2, index, index + 2, index + 3]))
	for point: Vector3 in [a, b, c, d]:
		_vertices.append(point)
		_normals.append(normal)
		_colors.append(color)


func beam(a: Vector3, b: Vector3, width: float, depth: float, normal: Vector3, color: Color) -> void:
	var side := (b - a).cross(normal).normalized() * (width / 2.0)
	var cap := normal.normalized() * depth
	quad(a - side + cap, b - side + cap, b + side + cap, a + side + cap, normal, color)
	if depth > 0.0:
		quad(a + side, b + side, b + side + cap, a + side + cap, side, color.darkened(0.35))
		quad(a - side, b - side, b - side + cap, a - side + cap, -side, color.darkened(0.35))
		quad(a + side, a - side, a - side + cap, a + side + cap, a - b, color)
		quad(b + side, b - side, b - side + cap, b + side + cap, b - a, color)


func mesh(metallic: float = 0.0, roughness: float = 0.6, smooth: bool = false) -> ArrayMesh:
	if smooth:
		# Average normals over coincident corners of adjacent loft sections.
		var normals := {}
		for i in _vertices.size():
			var key := _vertices[i].snapped(Vector3.ONE * 0.0001)
			normals[key] = normals.get(key, Vector3.ZERO) + _normals[i]
		for i in _vertices.size():
			var key := _vertices[i].snapped(Vector3.ONE * 0.0001)
			_normals[i] = normals[key].normalized()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.metallic = metallic
	material.roughness = roughness
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.surface_set_material(0, material)
	return result
