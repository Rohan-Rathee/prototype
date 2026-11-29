
class_name TerrainGenerator
extends Node3D

@export var size: Vector2 = Vector2(100.0, 100.0)
@export_range(10, 300) var resolution: int = 100
@export var height_scale: float = 2.0
@export var roughness: float = 1.0
@export var noise_scale: float = 0.045
@export var flat_spawn_radius: float = 5.0
@export var terrain_height: float = -1.0
@export var low_color: Color = Color(0.16, 0.22, 0.14)
@export var high_color: Color = Color(0.55, 0.43, 0.27)

func _ready() -> void:
	_generate_terrain()

func _generate_terrain() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = noise_scale
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH

	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var colors := PackedColorArray()

	for z in range(resolution + 1):
		for x in range(resolution + 1):
			var px := (float(x) / resolution - 0.5) * size.x
			var pz := (float(z) / resolution - 0.5) * size.y

			var distance := Vector2(px, pz).length()
			var blend := smoothstep(flat_spawn_radius, flat_spawn_radius + 8.0, distance)
			var height := noise.get_noise_2d(px, pz) * height_scale * roughness * blend

			vertices.append(Vector3(px, height + terrain_height, pz))

			var height_ratio := clampf((height / height_scale + 1.0) * 0.5, 0.0, 1.0)
			colors.append(low_color.lerp(high_color, height_ratio))

	for z in range(resolution):
		for x in range(resolution):
			var i := z * (resolution + 1) + x

			indices.append_array(PackedInt32Array([
				i, i + 1, i + resolution + 1,
				i + 1, i + resolution + 2, i + resolution + 1
			]))

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_COLOR] = colors

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)

	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	add_child(visual)

	var body := StaticBody3D.new()
	body.name = "Ground"
	add_child(body)

	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	collision.shape = shape
	body.add_child(collision)
