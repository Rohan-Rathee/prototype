class_name PhysicsSolver
extends Node3D

@export var gravity: Vector3 = Vector3(0.0, -9.81, 0.0)
@export_range(1, 30) var solver_iterations: int = 12
@export_range(0.0, 1.0) var damping: float = 0.995
@export_range(0.0, 1.0) var ground_friction: float = 0.8
@export var lock_z: bool = true  # TEMP for planar structs
@export var spawn_position: Vector3 = Vector3(0.0, 1.2, 0.0)

@export_group("Drive")
@export var motor_acceleration: float = 45
@export var max_rim_speed: float = 20

var points: Array[StructuralPoint] = []
var beams: Array[StructuralBeam] = []
var prototype: Dictionary = {}
var throttle: float = 0.0

var debug_mesh: ImmediateMesh
var debug_instance: MeshInstance3D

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
											
	reset_prototype()

func reset_prototype() -> void:
	points.clear()
	beams.clear()
	prototype = Builder.build(self, spawn_position)

func add_point(pos: Vector3, mass: float = 1.0, fixed: bool = false) -> StructuralPoint:
	var point := StructuralPoint.new(pos, mass, fixed)
	points.append(point)
	return point

func add_beam(a: StructuralPoint, b: StructuralPoint, stiffness: float = 0.8) -> StructuralBeam:
	var beam := StructuralBeam.new(a, b, stiffness)
	beams.append(beam)
	return beam

func terrain_height(x: float) -> float:
	var ramp:= clampf((x  - 6.0) / 6.0, 0.0, 1.0)
	return sin((x - 6.0) * 0.8) * 2.0 * ramp

func terrain_normal(x: float) -> Vector3:
	var e := 0.01
	var h1 := terrain_height(x - e)
	var h2 := terrain_height(x + e)
	var slope := (h2 - h1) / (2.0 * e)
	return Vector3(-slope, 1.0, 0.0).normalized()

func _process(delta: float) -> void:
	if prototype.is_empty():
		return
	var hub: StructuralPoint = prototype["rear_hub"]
	var target := Vector3(hub.position.x + 1.5, hub.position.y + 1.0, 10.0)
	camera.position = camera.position.lerp(target, 0.1)

func _physics_process(delta: float) -> void:
	throttle = Input.get_axis("ui_left", "ui_right")
	if Input.is_action_just_pressed("ui_accept"):
		reset_prototype()
	simulate(delta)

func apply_drive(delta: float) -> void:
	if prototype.is_empty() or throttle == 0.0:
		return
	var wheels := [["rear_hub", "rear_ring"], ["front_hub", "front_ring"]]
	for wheel in wheels:
		var hub: StructuralPoint = prototype[wheel[0]]
		var ring: Array = prototype[wheel[1]]
		for item in ring:
			var node: StructuralPoint = item
			var r := node.position - hub.position
			var tangent := Vector3(r.y,-r.x, 0.0).normalized() #clockwise
			var hub_step: Vector3 = hub.position - hub.previous_position
			var rim_speed: float = ((node.position - node.previous_position) - hub_step).dot(tangent) / delta
			if rim_speed * signf(throttle) < max_rim_speed:
				node.position += tangent * throttle * motor_acceleration * delta * delta

func simulate(delta: float) -> void:
	# verlet integration
	for point in points:
		if point.fixed:
			continue
		
		var velocity := (point.position - point.previous_position) * damping
		point.previous_position = point.position
		point.position += velocity + gravity * delta * delta
		if lock_z:
			point.position.z = 0.0
			point.previous_position.z = 0.0

	apply_drive(delta)

	#structural constraints
	for iteration in range(solver_iterations):
		for beam in beams:
			beam.solve()

		# Ground collision
		for point in points:
			if point.fixed:
				continue
			var floor_y := terrain_height(point.position.x) + point.radius
			if point.position.y < floor_y:
				var n:= terrain_normal(point.position.x)
				point.position += n * ((floor_y - point.position.y) * n.y)

	# Friction
	for point in points:
		var floor_y := terrain_height(point.position.x) + point.radius
		if point.fixed or point.position.y > floor_y + 0.02:
			continue
		var n := terrain_normal(point.position.x)
		var velocity := (point.position - point.previous_position)
		var v_tangent := velocity - n * velocity.dot(n)
		point.previous_position += v_tangent * ground_friction

	update_debug_mesh()

func update_debug_mesh() -> void:
	if beams.is_empty(): return

	debug_mesh.clear_surfaces()
	debug_mesh.surface_begin(Mesh.PRIMITIVE_LINES)

	var step := 0.5
	var x := -10.0
	
	while x < 60.0:
		debug_mesh.surface_set_color(Color(0.6, 0.6, 0.6))
		debug_mesh.surface_add_vertex(Vector3(x, terrain_height(x), 0.0))
		debug_mesh.surface_set_color(Color(0.6, 0.6, 0.6))
		debug_mesh.surface_add_vertex(Vector3(x + step, terrain_height(x + step), 0.0))
		x+=step

	for beam in beams:
		if beam.broken:
			continue
		var stress := clampf(beam.current_stress * 10, 0.0, 1.0)
		var color := Color.GREEN.lerp(Color.RED, stress)

		debug_mesh.surface_set_color(color)
		debug_mesh.surface_add_vertex(beam.point_a.position)
		debug_mesh.surface_add_vertex(beam.point_b.position)

	debug_mesh.surface_end()
