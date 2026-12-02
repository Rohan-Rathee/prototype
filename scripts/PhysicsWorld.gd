class_name PhysicsWorld
extends Node3D

@export var spawn_position: Vector3 = Vector3(0.0, 1.3, 0.0)

var vehicle: Dictionary = {} 
#the actual vehile part and position list that makes the vehile

var controller: VehicleController #wasd
var camera: Camera3D
var hud: Label
var chassis: RigidBody3D
var wheels: Array[RigidBody3D] = []
var beam_monitor: BeamMonitor
var suspension_debug_lines: Array[Dictionary] = []
var suspension_debug_material: StandardMaterial3D

func _ready() -> void:
	_setup_environment()
	var terrain := TerrainGenerator.new()
	add_child(terrain)

	var blueprint := _create_test_vehicle()
	vehicle = VehicleBuilder.build(self, blueprint)
	_setup_suspension_debug()

	chassis = vehicle["bodies"][BuggyChassis.FOLLOW_BEAM]
	beam_monitor = BeamMonitor.new()
	beam_monitor.name = "BeamMonitor"
	add_child(beam_monitor)
	beam_monitor.setup(vehicle["joints"])

	controller = VehicleController.new()
	controller.name = "VehicleController"
	add_child(controller)

	for wheel_id in [&"wheel_fl", &"wheel_fr", &"wheel_rl", &"wheel_rr"]:
		var wheel: RigidBody3D = vehicle["bodies"][wheel_id]
		wheels.append(wheel)
		controller.driven_wheel.append(wheel)

	controller.steerable_wheels.append(vehicle["bodies"][&"wheel_fl"])
	controller.steerable_wheels.append(vehicle["bodies"][&"wheel_fr"])#dummy fr now

	_setup_camera()
	_setup_hud()

func _setup_environment() -> void: #lights to help make out the terrain
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.22, 0.46, 0.85)
	sky_material.sky_horizon_color = Color(0.66, 0.80, 0.94)
	sky_material.ground_horizon_color = Color(0.66, 0.80, 0.94)
	sky_material.ground_bottom_color = Color(0.28, 0.32, 0.34)

	var sky := Sky.new()
	sky.sky_material = sky_material
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world_environment.environment = environment
	add_child(world_environment)


func _create_test_vehicle() -> VehicleBlueprint:
	var blueprint := VehicleBlueprint.new()
	BuggyChassis.build(blueprint, spawn_position)

	for mount in BuggyChassis.WHEEL_MOUNTS:
		_add_wheel(
			blueprint,
			mount[0],
			mount[1],
			mount[2],
			mount[3],
			mount[4],
			mount[5]
		)

	for mount in BuggyChassis.SHOCK_MOUNTS:
		_add_suspension(
			blueprint,
			mount[0],
			mount[1],
			mount[2],
			mount[3],
			mount[4],
			mount[5]
		)

	return blueprint


func _add_wheel(blueprint: VehicleBlueprint,wheel_id: StringName,lower_tip: StringName,upper_tip: StringName,inner_a: StringName,inner_b: StringName,frame_beam: StringName) -> void:
	
	var lower_position: Vector3 = blueprint.nodes[lower_tip]
	var upper_position: Vector3 = blueprint.nodes[upper_tip]

	var upright_position := (lower_position + upper_position) * 0.5
	var side := signf(lower_position.z - spawn_position.z)
	
	var wheel_position := lower_position + Vector3(0.0, 0.0, side * 0.26)


	var upright_id := StringName("upright_" + String(wheel_id))
	var upright_material := BeamMaterial.new(
		&"upright", 7800.0, 0.045, 1.5, Color(0.35, 0.37, 0.4)
	)

	blueprint.add_beam(upright_id, lower_tip, upper_tip, upright_material, true)

	var wheel_model := RigidBodyModel.new(
	wheel_id, 15.0, Transform3D(Basis.IDENTITY, wheel_position) )
	wheel_model.min_inertia = 1.0 

	var cylinder_offset := Transform3D(
		Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP),
		Vector3.ZERO
	)
	wheel_model.add_cylinder(cylinder_offset, 0.43, 0.24, Color(0.055, 0.06, 0.065))
	blueprint.add_body(wheel_model)

	var hinge := JointModel.new(
		StringName("hinge_" + String(wheel_id)),
		upright_id,
		wheel_id,
		wheel_position,
		JointModel.JointType.HINGE
	)
	hinge.axis = Vector3.BACK
	blueprint.add_joint(hinge)

	var link_chassis_id := StringName("toe_inner_" + String(wheel_id))
	var link_upright_id := StringName("toe_outer_" + String(wheel_id))
	var link_id := StringName("toe_link_" + String(wheel_id))

	var chassis_position: Vector3 = (
		blueprint.nodes[inner_a] + blueprint.nodes[inner_b]
	) * 0.5

	blueprint.add_node(link_chassis_id, chassis_position)
	blueprint.attach(link_chassis_id, frame_beam, true)
	var link_position := upright_position + Vector3(0.30, 0.0, 0.0)

	blueprint.add_node(link_upright_id, link_position)
	blueprint.attach(link_upright_id, upright_id, true)

	var link_material := BeamMaterial.new(
		&"toe_link", 7850.0, 0.025, 1.5, Color(0.2, 0.75, 0.85)
	)

	blueprint.add_beam(
		link_id,
		link_chassis_id,
		link_upright_id,
		link_material,
		true
	)

func _add_suspension(blueprint: VehicleBlueprint,wheel_id: StringName,top_node: StringName,top_body_id: StringName,lower_beam_id: StringName,lower_inner_node: StringName,lower_tip: StringName) -> void:
	var top_position: Vector3 = blueprint.nodes[top_node]
	var inner_position: Vector3 = blueprint.nodes[lower_inner_node]
	var tip_position: Vector3 = blueprint.nodes[lower_tip]

	var bottom_position := inner_position.lerp(tip_position, 0.72)

	var shock_axis := (bottom_position - top_position).normalized()
	var shock_midpoint := (top_position + bottom_position) * 0.5

	var upper_id := StringName("shock_upper_" + String(wheel_id))
	var lower_id := StringName("shock_lower_" + String(wheel_id))

	_add_shock_segment(
		blueprint,
		upper_id,
		top_position,
		shock_midpoint,
		0.055,
		Color(0.55, 0.58, 0.62)
	)

	_add_shock_segment(
		blueprint,
		lower_id,
		shock_midpoint,
		bottom_position,
		0.025,
		Color(0.2, 0.75, 0.85)
	)

	var top_joint := JointModel.new(
		StringName("shock_top_" + String(wheel_id)),
		top_body_id,
		upper_id,
		top_position,
		JointModel.JointType.BALL
	)
	blueprint.add_joint(top_joint)

	var bottom_joint := JointModel.new(
		StringName("shock_bottom_" + String(wheel_id)),
		lower_beam_id,
		lower_id,
		bottom_position,
		JointModel.JointType.BALL
	)
	blueprint.add_joint(bottom_joint)

	var suspension := SuspensionModel.new(
		StringName("suspension_" + String(wheel_id)),
		upper_id,
		lower_id,
		shock_midpoint,
		shock_axis
	)

	suspension.travel_compression = 0.25
	suspension.travel_droop = 0.18
	suspension.spring_stiffness = 10000.0
	suspension.spring_damping = 2200.0

	blueprint.add_joint(suspension)



func _add_shock_segment(blueprint: VehicleBlueprint,body_id: StringName,start: Vector3,finish: Vector3,radius: float,color: Color) -> void:
	var direction := (finish - start).normalized()
	var length := start.distance_to(finish)
	var midpoint := (start + finish) * 0.5

	# Cylinder's local Y axis follows the shock direction.
	var basis := Basis.looking_at(direction, Vector3.UP).rotated(Vector3.RIGHT, PI / 2.0)

	var model := RigidBodyModel.new(
		body_id,
		1.0,
		Transform3D(basis, midpoint)
	)
	model.add_cylinder(Transform3D.IDENTITY, radius, length, color)
	blueprint.add_body(model)


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.position = spawn_position + Vector3(10, 3, -6)
	add_child(camera)
	camera.look_at(spawn_position, Vector3.UP)

func _setup_hud() -> void:
	var layer:= CanvasLayer.new()
	hud = Label.new() 
	hud.position = Vector2(16.0 , 16.0)
	hud.text = "W/S: throttle space: brake\nA/D: Steering (next iteration)"
	layer.add_child(hud)
	add_child(layer)


func _physics_process(delta: float) -> void:
	_update_suspension_debug()
	if chassis == null or not is_instance_valid(chassis):
		return

	var target_position := chassis.global_position \
		+ chassis.global_basis * Vector3(-6.0 , 0.0, -1.0)

	camera.global_position = camera.global_position.lerp(
		target_position,
		1.0 - exp(-20.0 * delta)
	)

	var look_target := chassis.global_position \
	+ chassis.global_basis * Vector3(0.0 , 0.0, 0.0)

	camera.look_at(look_target, Vector3.UP)

	var unique_bodies: Dictionary = {}
	for body in vehicle["bodies"].values():
		unique_bodies[body] = true

	hud.text = "FPS: %d\nRigid bodies: %d   Joints: %d\nBeams: %d   Broken: %d   Worst stress: %d%%\nW/S: throttle   Space: brake" % [
		Engine.get_frames_per_second(),
		unique_bodies.size(),
		vehicle.get("joints", []).size(),
		vehicle["beams"].size(),
		beam_monitor.broken_count,
		roundi(beam_monitor.worst_stress * 100.0)
	]

func _setup_suspension_debug() -> void:
	suspension_debug_material = StandardMaterial3D.new()
	suspension_debug_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	suspension_debug_material.albedo_color = Color.YELLOW
	suspension_debug_material.no_depth_test = true

	for joint in vehicle["joints"]:
		if not joint.name.begins_with("suspension_"):
			continue

		var body_a := joint.get_node(joint.node_a) as RigidBody3D
		var body_b := joint.get_node(joint.node_b) as RigidBody3D

		var mesh := ImmediateMesh.new()
		var line := MeshInstance3D.new()
		line.mesh = mesh
		line.material_override = suspension_debug_material
		line.top_level = true
		add_child(line)
		line.global_transform = Transform3D.IDENTITY

		suspension_debug_lines.append({
			"mesh": mesh,
			"body_a": body_a,
			"body_b": body_b
		})


func _update_suspension_debug() -> void:
	for debug in suspension_debug_lines:
		var mesh: ImmediateMesh = debug["mesh"]
		var body_a: RigidBody3D = debug["body_a"]
		var body_b: RigidBody3D = debug["body_b"]

		if not is_instance_valid(body_a) or not is_instance_valid(body_b):
			continue

		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		mesh.surface_add_vertex(body_a.global_position)
		mesh.surface_add_vertex(body_b.global_position)
		mesh.surface_end()
	