class_name PhysicsSolver
extends Node3D

@export var gravity: Vector3 = Vector3(0.0, -9.81, 0.0)
@export_range(1, 30) var solver_iterations: int = 14
@export_range(0.0, 1.0) var damping: float = 0.995
@export var lock_z: bool = true
@export var spawn_position: Vector3 = Vector3(0.0, 1.6, 0.0)

@export_group("Drive")
@export var motor_acceleration: float = 45.0
@export var max_rim_speed: float = 20.0
@export var idle_brake: float = 0.15

@export_group("Live tuning")
@export var suspension_stiffness: float = 350.0
@export var suspension_damping: float = 25.0
@export_range(0.0, 1.0) var tyre_hardness: float = 0.6

var points: Array[StructuralPoint] = []
var beams: Array[StructuralBeam] = []
var springs: Array[SuspensionSpring] = []
var prototype: Dictionary = {}
var throttle: float = 0.0

var debug_mesh: ImmediateMesh
var debug_instance: MeshInstance3D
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

	reset_prototype()

func reset_prototype() -> void:
	points.clear()
	beams.clear()
	springs.clear()
	prototype = Builder.build(self, spawn_position)

func add_point(pos: Vector3, mass: float = 1.0, fixed: bool = false) -> StructuralPoint:
	var point := StructuralPoint.new(pos, mass, fixed)
	points.append(point)
	return point

func add_beam(a: StructuralPoint, b: StructuralPoint, stiffness: float = 0.8) -> StructuralBeam:
	var beam := StructuralBeam.new(a, b, stiffness)
	beams.append(beam)
	return beam

func add_spring(a: StructuralPoint, b: StructuralPoint) -> SuspensionSpring:
	var spring := SuspensionSpring.new(a, b, suspension_stiffness, suspension_damping)
	springs.append(spring)
	return spring

func terrain_height(x: float) -> float:
	var ramp := clampf((x - 6.0) / 6.0, 0.0, 1.0)
	return sin((x - 6.0) * 0.5) * 0.8 * ramp

func terrain_normal(x: float) -> Vector3:
	var e := 0.01
	var slope := (terrain_height(x + e) - terrain_height(x - e)) / (2.0 * e)
	return Vector3(-slope, 1.0, 0.0).normalized()

# Soft tyres grip more but are squashier; hard tyres are the opposite.
func tyre_friction() -> float:
	return lerpf(0.65, 0.3, tyre_hardness)

func _process(_delta: float) -> void:
	if prototype.is_empty():
		return
	var body: StructuralPoint = prototype["body"]
	var target := Vector3(body.position.x + 1.5, body.position.y + 1.0, 10.0)
	camera.position = camera.position.lerp(target, 0.1)
	hud.text = "Suspension stiffness (Q/A): %d\nTyre hardness (W/S): %.2f\nArrows: drive   Space: reset" % [suspension_stiffness, tyre_hardness]

func _physics_process(delta: float) -> void:
	throttle = Input.get_axis("ui_left", "ui_right")
	if Input.is_action_just_pressed("ui_accept"):
		reset_prototype()

	# Live tuning while driving
	var k := float(Input.is_physical_key_pressed(KEY_Q)) - float(Input.is_physical_key_pressed(KEY_A))
	var h := float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	suspension_stiffness = clampf(suspension_stiffness + k * 200.0 * delta, 100.0, 1200.0)
	tyre_hardness = clampf(tyre_hardness + h * 0.5 * delta, 0.0, 1.0)
	apply_tuning()

	simulate(delta)

func apply_tuning() -> void:
	for spring in springs:
		spring.stiffness = suspension_stiffness
		spring.damping = suspension_damping
	var wall_stiffness := lerpf(0.15, 0.9, tyre_hardness)
	for beam in beams:
		if beam.tag == "tyre_wall":
			beam.stiffness = wall_stiffness

func apply_drive(delta: float) -> void:
	if prototype.is_empty():
		return
	var wheels := [["rear_hub", "rear_ring"], ["front_hub", "front_ring"]]
	for wheel in wheels:
		var hub: StructuralPoint = prototype[wheel[0]]
		var ring: Array = prototype[wheel[1]]
		var hub_step: Vector3 = hub.position - hub.previous_position
		for item in ring:
			var node: StructuralPoint = item
			var r := node.position - hub.position
			var tangent := Vector3(r.y, -r.x, 0.0).normalized()
			var rel_step: Vector3 = (node.position - node.previous_position) - hub_step
			if throttle == 0.0:
				node.previous_position += rel_step * idle_brake
				continue
			var rim_speed: float = rel_step.dot(tangent) / delta
			if rim_speed * signf(throttle) < max_rim_speed:
				node.position += tangent * throttle * motor_acceleration * delta * delta

func apply_springs(delta: float) -> void:
	for spring in springs:
		spring.apply(delta)

func simulate(delta: float) -> void:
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
	apply_springs(delta)

	for iteration in range(solver_iterations):
		for beam in beams:
			beam.solve()
		for spring in springs:
			spring.solve_limits()
		for point in points:
			if point.fixed:
				continue
			var floor_y := terrain_height(point.position.x) + point.radius
			if point.position.y < floor_y:
				var n := terrain_normal(point.position.x)
				point.position += n * ((floor_y - point.position.y) * n.y)

	var friction := tyre_friction()
	for point in points:
		if point.fixed:
			continue
		var floor_y := terrain_height(point.position.x) + point.radius
		if point.position.y > floor_y + 0.02:
			continue
		var n := terrain_normal(point.position.x)
		var v := point.position - point.previous_position
		var v_tangent := v - n * v.dot(n)
		point.previous_position += v_tangent * friction

	update_debug_mesh()

func update_debug_mesh() -> void:
	if beams.is_empty():
		return
	debug_mesh.clear_surfaces()
	debug_mesh.surface_begin(Mesh.PRIMITIVE_LINES)

	var cx := 0.0
	if not prototype.is_empty():
		cx = (prototype["body"] as StructuralPoint).position.x
	var step := 0.5
	var x := floorf((cx - 20.0) / step) * step
	while x < cx + 30.0:
		_line(Vector3(x, terrain_height(x), 0.0), Vector3(x + step, terrain_height(x + step), 0.0), Color(0.6, 0.6, 0.6))
		x += step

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