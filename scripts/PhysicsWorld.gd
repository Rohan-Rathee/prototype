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
		_add_wheel(blueprint, mount[0], mount[1], mount[2])
	return blueprint

func _add_wheel(blueprint: VehicleBlueprint, wheel_id: StringName, frame_node: StringName, frame_beam: StringName) -> void:
	var mount_position: Vector3 = blueprint.nodes[frame_node]
	var side := signf(mount_position.z - spawn_position.z)
	var wheel_position := mount_position + Vector3(0.0, 0.0, side * 0.26)

	var hub_id := StringName("hub_" + String(wheel_id))
	var hub_material := BeamMaterial.new(&"hub", 7850.0, 0.035, 0.15, Color(0.45, 0.47, 0.5))
	var hub := BeamModel.new(hub_id, frame_node, &"", mount_position, wheel_position, hub_material, false)
	blueprint.add_body(hub)
	blueprint.beams.append(hub)

	var wheel_model := RigidBodyModel.new(wheel_id, 18.0, Transform3D(Basis.IDENTITY, wheel_position))
	var cylinder_offset := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
	wheel_model.add_cylinder(cylinder_offset, 0.43, 0.24, Color(0.055, 0.06, 0.065))
	blueprint.add_body(wheel_model)

	var suspension := SuspensionModel.new(StringName("suspension_" + String(wheel_id)), frame_beam, hub_id, mount_position)
	suspension.travel_compression = 0.25
	suspension.travel_droop = 0.18
	suspension.spring_stiffness = 18000.0
	suspension.spring_damping = 2200.0
	suspension.lock_spin = true
	blueprint.add_joint(suspension)

	var hinge := JointModel.new(StringName("hinge_" + String(wheel_id)), hub_id, wheel_id, wheel_position, JointModel.JointType.HINGE)
	hinge.axis = Vector3.BACK
	blueprint.add_joint(hinge)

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
		+ chassis.global_basis * Vector3(-2.0, 2.0, -4.0)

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
