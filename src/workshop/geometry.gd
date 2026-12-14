extends Node3D
## Static geometry is submitted in batches. A bolt or a shelf does not add
## another draw call or physics body. Only walkable bounds get collision.

enum Finish { PAINT, STEEL, CONCRETE, LIGHT, RUBBER, SHADOW }
const ORANGE := Color("#ff681c")
const DARK := Color("#202a33")
const IRON := Color("#394652")
const STEEL := Color("#94a0a9")
const WHITE := Color("#ecf1f0")
const BLACK := Color("#11151c")
const YELLOW := Color("#ffb629")
const SIDE := Vector3(0, -PI/2, 0)
const AXLE := Vector3(0, 0, PI/2)
const FORWARD := Vector3(PI/2, 0, 0)

var _groups: Dictionary = {}
var _zone := "Shell"
var _casts_shadows := true
var _surfaces: Dictionary = {}
var _shapes: Dictionary = {}
var _obstacles: StaticBody3D
static var _concrete_texture: NoiseTexture2D

func begin(collidable: bool = true) -> void:
	if collidable:
		_obstacles = StaticBody3D.new()
		_obstacles.name = "WalkableBounds"
		add_child(_obstacles)
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 16
	cylinder.rings = 0
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 6
	_shapes = {"Box": BoxMesh.new(), "Cylinder": cylinder, "Round": sphere, "Plane": PlaneMesh.new()}
	for kind: int in Finish.values():
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.62
		match kind:
			Finish.STEEL:
				material.metallic = 0.55
				material.roughness = 0.34
			Finish.CONCRETE:
				material.albedo_texture = _concrete()
				material.uv1_triplanar = true
				material.uv1_world_triplanar = true
				material.uv1_scale = Vector3.ONE * 0.44
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				material.roughness = 0.79
			Finish.LIGHT:
				material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			Finish.RUBBER:
				material.roughness = 0.94
			Finish.SHADOW:
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				material.albedo_texture = _soft_edge()
		_surfaces[kind] = material

func _concrete() -> NoiseTexture2D:
	if _concrete_texture:
		return _concrete_texture
	var texture := NoiseTexture2D.new()
	var grit := FastNoiseLite.new()
	grit.seed = 178
	grit.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	grit.frequency = 0.025
	grit.fractal_octaves = 6
	grit.fractal_gain = 0.83
	texture.noise = grit
	texture.seamless = true
	texture.color_ramp = Gradient.new()
	texture.color_ramp.colors = PackedColorArray([Color("#c8cbce"), Color.WHITE])
	_concrete_texture = texture
	return texture

func _soft_edge() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0.0, 0.5, 0.81, 1.0])
	texture.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.8), Color(1,1,1,0.2), Color(1,1,1,0)])
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5,0.5)
	texture.fill_to = Vector2(1,0.5)
	return texture

# Group by zone so the driver can cull batches hidden behind the camera.
func zone(label: String, casts_shadows: bool = true) -> void:
	_zone = label
	_casts_shadows = casts_shadows

func _place(shape: String, kind: Finish, center: Vector3, size: Vector3, color: Color, rotation_offset: Vector3) -> void:
	var key := _zone + shape + str(kind)
	if not _groups.has(key):
		_groups[key] = {"shape": shape, "kind": kind, "casts": _casts_shadows, "poses": [], "colors": []}
	var basis_offset := Basis.from_euler(rotation_offset) * Basis.from_scale(size)
	_groups[key].poses.push_back(Transform3D(basis_offset, center))
	_groups[key].colors.push_back(color)

func bake() -> void:
	for key: String in _groups:
		var group: Dictionary = _groups[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = _shapes[group.shape]
		batch.instance_count = group.poses.size()
		for i: int in batch.instance_count:
			batch.set_instance_transform(i, group.poses[i])
			batch.set_instance_color(i, group.colors[i])
		var node := MultiMeshInstance3D.new()
		node.name = key
		node.multimesh = batch
		node.material_override = _surfaces[group.kind]
		if not group.casts or group.kind in [Finish.SHADOW, Finish.LIGHT]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_groups.clear()

func box(center: Vector3, size: Vector3, color: Color, kind: Finish = Finish.PAINT, angle: Vector3 = Vector3.ZERO) -> void:
	_place("Box",kind,center,size,color,angle)

func drum(center: Vector3, radius: float, length: float, color: Color, angle: Vector3 = Vector3.ZERO, kind: Finish = Finish.STEEL) -> void:
	_place("Cylinder",kind,center,Vector3(radius*2,length*0.5,radius*2),color,angle)

func oval(center: Vector3, size: Vector3, color: Color, angle: Vector3 = Vector3.ZERO) -> void:
	_place("Round",Finish.PAINT,center,size,color,angle)

func rod(a: Vector3, b: Vector3, radius: float, color: Color, kind: Finish = Finish.STEEL) -> void:
	var delta := b - a
	var rotation_offset := Basis(Quaternion(Vector3.UP,delta.normalized())).get_euler()
	drum((a+b)*0.5, radius, delta.length(), color, rotation_offset, kind)

func shadow(x: float, z: float, width: float, depth: float, opacity: float = 0.65, y: float = 0.014) -> void:
	_place("Plane",Finish.SHADOW,Vector3(x,y,z),Vector3(width/2,1,depth/2),Color(0.015,0.02,0.04,opacity),Vector3.ZERO)

func shade(at: Vector3, width: float, length: float, opacity: float, angle: Vector3) -> void:
	_place("Plane", Finish.SHADOW, at, Vector3(width/2,1,length/2), Color(0.007,0.012,0.032,opacity), angle)

func barrier(center: Vector3, size: Vector3) -> void:
	var obstacle := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	obstacle.shape = bounds
	obstacle.position = center
	_obstacles.add_child(obstacle)

func lettering(content: String, at: Vector3, height: float, color: Color = WHITE, yaw: float = 0) -> void:
	var sign := Label3D.new()
	sign.font = preload("res://src/config/brand.gd").DISPLAY
	sign.text = content
	sign.position = at
	sign.rotation.y = yaw
	sign.font_size = 88
	sign.outline_size = 0
	sign.modulate = color
	sign.pixel_size = height / 88
	sign.double_sided = false
	sign.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(sign)
