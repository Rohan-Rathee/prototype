
class_name PhysicsSolver
extends Node3D

@export_group("Physics")
@export var gravity: Vector3 = Vector3(0.0, -9.81, 0.0)
@export_range(1, 40) var solver_iterations: int = 8
@export_range(0.0, 1.0) var damping: float = 0.995
@export var spawn_position: Vector3 = Vector3(0.0, 1.6, 0.0)

@export_group("Drive")
@export var motor_acceleration: float = 38.0
@export var max_rim_speed: float = 18.0
@export_range(0.0, 1.0) var idle_brake: float = 0.12

@export_group("Live tuning")
@export var suspension_stiffness: float = 350.0
@export var suspension_damping_ratio: float = 1.4
@export_range(0.0, 1.0) var tyre_hardness: float = 0.6

@export_group("3D Terrain")
@export var terrain_seed: int = 42
@export var terrain_spacing: float = 1.0
@export var terrain_amplitude: float = 0.22
@export var terrain_x_min: float = -100.0
@export var terrain_z_min: float = -40.0
@export_range(20, 500) var terrain_x_count: int = 240
@export_range(20, 200) var terrain_z_count: int = 100

@export_group("Debug")
@export var show_debug: bool = true

var terrain_heights: PackedFloat32Array = PackedFloat32Array()
var points: Array[StructuralPoint] = []
var beams: Array[StructuralBeam] = []
var springs: Array[SuspensionSpring] = []
var prototype: Dictionary = {}
var throttle: float = 0.0
var debug_tick: int = 0

var debug_mesh: ImmediateMesh
var debug_instance: MeshInstance3D
var terrain_instance: MeshInstance3D
var hud: Label

@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	Engine.physics_ticks_per_second = 120

	debug_mesh = ImmediateMesh.new()
	debug_instance = MeshInstance3D.new()
	debug_instance.mesh = debug_mesh
	add_child(debug_instance)

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	debug_instance.material_override = material

	var layer := CanvasLayer.new()
	hud = Label.new()
	hud.position = Vector2(16, 12)
	layer.add_child(hud)
	add_child(layer)

	generate_terrain()
	create_terrain_visual()
	reset_prototype()


func create_terrain_visual() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var row_size := terrain_x_count + 1

	vertices.resize(row_size * (terrain_z_count + 1))
	normals.resize(vertices.size())

	for z in range(terrain_z_count + 1):
		for x in range(terrain_x_count + 1):
			var world_x := terrain_x_min + float(x) * terrain_spacing
			var world_z := terrain_z_min + float(z) * terrain_spacing
			var index := _terrain_index(x, z)

			vertices[index] = Vector3(world_x, terrain_height(world_x, world_z), world_z)
			normals[index] = terrain_normal(world_x, world_z)

	indices.resize(terrain_x_count * terrain_z_count * 6)
	var index_cursor := 0

	for z in terrain_z_count:
		for x in terrain_x_count:
			var a := _terrain_index(x, z)
			var b := _terrain_index(x + 1, z)
			var c := _terrain_index(x, z + 1)
			var d := _terrain_index(x + 1, z + 1)

			indices[index_cursor] = a
			indices[index_cursor + 1] = c
			indices[index_cursor + 2] = b
			indices[index_cursor + 3] = b
			indices[index_cursor + 4] = c
			indices[index_cursor + 5] = d

			index_cursor += 6

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices

	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	
	var terrain_material := StandardMaterial3D.new()
	terrain_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	terrain_material.albedo_color = Color(0.38, 0.43, 0.29)
	terrain_material.roughness = 1.0
	terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	terrain_mesh.surface_set_material(0, terrain_material)

	terrain_instance = MeshInstance3D.new()
	terrain_instance.name = "TerrainVisual"
	terrain_instance.mesh = terrain_mesh
	terrain_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain_instance)

	var sun := DirectionalLight3D.new()
	sun.name = "TerrainSun"
	sun.rotation_degrees = Vector3(20.0, 0.0, 0.0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)



func reset_prototype() -> void:
	points.clear()
	beams.clear()
	springs.clear()
	prototype = Builder.build(self, spawn_position)


func add_point(pos: Vector3, mass: float = 1.0, fixed: bool = false) -> StructuralPoint:
	var point := StructuralPoint.new(pos, mass, fixed)
	points.append(point)
	return point


func add_beam(a: StructuralPoint, b: StructuralPoint, compliance: float = 0.0) -> StructuralBeam:
	var beam := StructuralBeam.new(a, b, compliance)
	beams.append(beam)
	return beam


func add_spring(a: StructuralPoint, b: StructuralPoint) -> SuspensionSpring:
	var spring := SuspensionSpring.new(a, b, suspension_stiffness, suspension_damping_ratio)
	springs.append(spring)
	return spring


func generate_terrain() -> void:
	terrain_heights.resize((terrain_x_count + 1) * (terrain_z_count + 1))

	var rng := RandomNumberGenerator.new()
	rng.seed = terrain_seed

	for i in terrain_heights.size():
		terrain_heights[i] = rng.randf_range(-terrain_amplitude, terrain_amplitude)


func _terrain_index(x_index: int, z_index: int) -> int:
	return z_index * (terrain_x_count + 1) + x_index


func terrain_height(x: float, z: float) -> float:
	var gx := (x - terrain_x_min) / terrain_spacing
	var gz := (z - terrain_z_min) / terrain_spacing

	if gx < 0.0 or gz < 0.0 or gx >= terrain_x_count or gz >= terrain_z_count:
		return 0.0

	var ix := floori(gx)
	var iz := floori(gz)
	var fx := smoothstep(0.0, 1.0, gx - ix)
	var fz := smoothstep(0.0, 1.0, gz - iz)

	var h00 := terrain_heights[_terrain_index(ix, iz)]
	var h10 := terrain_heights[_terrain_index(ix + 1, iz)]
	var h01 := terrain_heights[_terrain_index(ix, iz + 1)]
	var h11 := terrain_heights[_terrain_index(ix + 1, iz + 1)]

	return lerpf(lerpf(h00, h10, fx), lerpf(h01, h11, fx), fz)


func terrain_normal(x: float, z: float) -> Vector3:
	var e := maxf(terrain_spacing * 0.1, 0.01)
	var dx := (terrain_height(x + e, z) - terrain_height(x - e, z)) / (2.0 * e)
	var dz := (terrain_height(x, z + e) - terrain_height(x, z - e)) / (2.0 * e)

	return Vector3(-dx, 1.0, -dz).normalized()


func tyre_stiffness() -> float:
	return 250.0 * pow(32.0, tyre_hardness)


func tyre_friction() -> float:
	return lerpf(0.65, 0.3, tyre_hardness)


func _process(_delta: float) -> void:
	if prototype.is_empty():
		return

	var body: StructuralPoint = prototype["body"]
	var target := body.position + Vector3(-5.5, 3.2, 7.0)

	camera.position = camera.position.lerp(target, 0.08)
	camera.look_at(body.position + Vector3(0.0, 0.2, 0.0), Vector3.UP)

	var fps := Engine.get_frames_per_second()
	var physics_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0

	hud.text = "FPS: %d   Physics: %.2f ms\nPoints: %d   Beams: %d\nSuspension stiffness (Q/A): %d\nTyre hardness (W/S): %.2f\nArrows: drive   Space: reset" % [
		fps,
		physics_ms,
		points.size(),
		beams.size(),
		roundi(suspension_stiffness),
		tyre_hardness
	]


func _physics_process(delta: float) -> void:
	throttle = Input.get_axis("ui_left", "ui_right")

	if Input.is_action_just_pressed("ui_accept"):
		reset_prototype()

	var stiffness_input := float(Input.is_physical_key_pressed(KEY_Q)) - float(Input.is_physical_key_pressed(KEY_A))
	suspension_stiffness *= pow(10.0, stiffness_input * 1.5 * delta)
	suspension_stiffness = clampf(suspension_stiffness, 100.0, 10000.0)

	var hardness_input := float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	tyre_hardness = clampf(tyre_hardness + hardness_input * 0.5 * delta, 0.0, 1.0)

	apply_tuning()
	simulate(delta)


func apply_tuning() -> void:
	var tyre_compliance := 1.0 / tyre_stiffness()

	for spring in springs:
		spring.stiffness = suspension_stiffness
		spring.damping = suspension_damping_ratio

	for beam in beams:
		if beam.tag.begins_with("tyre"):
			beam.compliance = tyre_compliance


func apply_drive(delta: float) -> void:
	if prototype.is_empty() or delta <= 0.0:
		return

	var rings: Dictionary = prototype["rings"]

	for wheel_name in prototype["wheel_names"]:
		var hub: StructuralPoint = prototype["hubs"][wheel_name + "_hub"]
		var ring: Array = rings[wheel_name + "_ring"]
		var hub_step := hub.position - hub.previous_position

		for item in ring:
			var node: StructuralPoint = item
			var radius_vector := node.position - hub.position
			var tangent := Vector3(radius_vector.y, -radius_vector.x, 0.0).normalized()
			var relative_step := (node.position - node.previous_position) - hub_step

			if is_zero_approx(throttle):
				node.previous_position += relative_step * idle_brake
				continue

			var rim_speed := relative_step.dot(tangent) / delta

			if rim_speed * signf(throttle) < max_rim_speed:
				node.position += tangent * throttle * motor_acceleration * delta * delta


func apply_ground_collision(point: StructuralPoint) -> void:
	var floor_y := terrain_height(point.position.x, point.position.z) + point.radius

	if point.position.y >= floor_y:
		return

	var normal := terrain_normal(point.position.x, point.position.z)
	var penetration := floor_y - point.position.y

	point.position += normal * (penetration / maxf(normal.y, 0.1))


func apply_ground_friction(point: StructuralPoint, amount: float) -> void:
	var floor_y := terrain_height(point.position.x, point.position.z) + point.radius

	if point.position.y > floor_y + 0.025:
		return

	var normal := terrain_normal(point.position.x, point.position.z)
	var velocity_step := point.position - point.previous_position
	var tangent_step := velocity_step - normal * velocity_step.dot(normal)

	point.previous_position += tangent_step * amount


func simulate(delta: float) -> void:
	if delta <= 0.0:
		return

	for point in points:
		if point.fixed:
			continue

		var velocity_step := (point.position - point.previous_position) * damping
		point.previous_position = point.position
		point.position += velocity_step + gravity * delta * delta

	apply_drive(delta)

	for spring in springs:
		spring.apply(delta)

	for beam in beams:
		beam.lambda = 0.0

	for _iteration in solver_iterations:
		for beam in beams:
			beam.solve(delta)

		for spring in springs:
			spring.solve_limits()

		for point in points:
			if not point.fixed:
				apply_ground_collision(point)

	var friction := tyre_friction()

	for point in points:
		if not point.fixed:
			apply_ground_friction(point, friction)
			point.velocity = (point.position - point.previous_position) / delta

	debug_tick += 1

	if show_debug and debug_tick % 4 == 0:
		update_debug_mesh()


func update_debug_mesh() -> void:
	if beams.is_empty():
		return

	debug_mesh.clear_surfaces()
	debug_mesh.surface_begin(Mesh.PRIMITIVE_LINES)

	for beam in beams:
		if beam.broken:
			continue

		var stress := clampf(beam.current_stress * 10.0, 0.0, 1.0)
		_line(beam.point_a.position, beam.point_b.position, Color.GREEN.lerp(Color.RED, stress))

	for spring in springs:
		_line(spring.a.position, spring.b.position, Color.CYAN)

	debug_mesh.surface_end()


func _line(from: Vector3, to: Vector3, color: Color) -> void:
	debug_mesh.surface_set_color(color)
	debug_mesh.surface_add_vertex(from)
	debug_mesh.surface_set_color(color)
	debug_mesh.surface_add_vertex(to)
