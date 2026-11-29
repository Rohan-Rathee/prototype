class_name PhysicsWorld
extends Node3D

@export var spawn_position: Vector3 = Vector3(0.0, 1.8, 0.0)

var vehicle: Dictionary = {} 
#the actual vehile part and position list that makes the vehile

var controller: VehicleController #wasd
var camera: Camera3D
var hud: Label
var chassis: RigidBody3D
var wheels: Array[RigidBody3D] = []

func _ready() -> void:
	_setup_environment()
	var terrain := TerrainGenerator.new()
	add_child(terrain)

	var blueprint := _create_test_vehicle()
	vehicle = VehicleBuilder.build(self, blueprint)
	chassis = vehicle["bodies"][&"chassis"]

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

func _create_test_vehicle() -> VehicleBlueprint: #plugs in to blueprint to build the vehicle
	var blueprint = VehicleBlueprint.new()
	

	var chassis_model := RigidBodyModel.new(&"chassis", 520.0, Transform3D(Basis.IDENTITY, spawn_position))
	chassis_model.add_box(Vector3(0.0, 0.0, 0.0), Vector3(2.8, 0.35, 1.45), Color(0.22, 0.27, 0.34))
	chassis_model.add_box(Vector3(0.0, 0.38, 0.0), Vector3(1.25, 0.55, 1.25), Color(0.32, 0.38, 0.46))
	blueprint.add_body(chassis_model)

	var wheel_specs := [
		[&"wheel_fl", Vector3(1.05, -0.32, -0.88)],
		[&"wheel_fr", Vector3(1.05, -0.32, 0.88)],
		[&"wheel_rl", Vector3(-1.05, -0.32, -0.88)],
		[&"wheel_rr", Vector3(-1.05, -0.32, 0.88)]
	]

	for spec in wheel_specs:
		var wheel_id: StringName = spec[0]
		var local_position: Vector3 = spec[1]
		var wheel_origin:= Transform3D(Basis.IDENTITY, spawn_position + local_position + Vector3(0.0, -0.18, 0.0))
		var wheel_model := RigidBodyModel.new(wheel_id, 18.0, wheel_origin)

		var cylinder_offset: Transform3D = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
		wheel_model.add_cylinder(cylinder_offset, 0.43, 0.24, Color(0.055, 0.06, 0.065))
		blueprint.add_body(wheel_model)

		var anchor := spawn_position + local_position
		var suspension := SuspensionModel.new(StringName("suspension_" + String(wheel_id)), &"chassis", wheel_id, anchor)
		suspension.travel_compression = 0.25
		suspension.travel_droop = 0.18
		suspension.spring_stiffness = 18000.0
		suspension.spring_damping = 2200.0
		blueprint.add_joint(suspension)

	return blueprint

func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.position = spawn_position + Vector3(5.5, 3.8, 7.0)
	add_child(camera)
	camera.look_at(spawn_position, Vector3.UP)

func _setup_hud() -> void:
	var layer:= CanvasLayer.new()
	hud = Label.new() 
	hud.position = Vector2(16.0 , 16.0)
	hud.text = "W/S: throttle space: brake\nA/D: Steering (next iteration)"
	layer.add_child(hud)
	add_child(layer)

func _process(delta: float) -> void:
	if chassis == null or not is_instance_valid(chassis):
		return
	var target := chassis.global_position + Vector3(5.5, 3.8, 7.0)
	camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-4.0 * delta))
	camera.look_at(chassis.global_position, Vector3.UP)

	hud.text = "FPS: %d\nRigid bodies: %d   Joints: %d\nW/S: throttle   Space: brake" % [
		Engine.get_frames_per_second(),
		4 + 1,
		vehicle.get("joints", []).size()
	]
