class_name BeamMonitor
extends Node

signal beam_broke(joint_name: String)

const STRESS_TINT_GAIN := 1.5

var joints: Array[Joint3D] = []
var broken_count: int = 0
var worst_stress: float = 0.0

func setup(vehicle_joints: Array) -> void:
	joints.clear()
	for item in vehicle_joints:
		var joint := item as Joint3D
		if joint == null or not joint.has_meta(&"break_distance"):
			continue
		if is_finite(float(joint.get_meta(&"break_distance"))):
			joints.append(joint)

func _physics_process(_delta: float) -> void:
	worst_stress = 0.0
	var body_stress: Dictionary = {}

	for joint in joints.duplicate():
		if not is_instance_valid(joint):
			joints.erase(joint)
			continue

		var body_a := joint.get_meta(&"body_a") as RigidBody3D
		var body_b := joint.get_meta(&"body_b") as RigidBody3D
		if not is_instance_valid(body_a) or not is_instance_valid(body_b):
			joints.erase(joint)
			continue

		var local_a: Vector3 = joint.get_meta(&"local_a")
		var local_b: Vector3 = joint.get_meta(&"local_b")
		var point_a := body_a.to_global(local_a)
		var point_b := body_b.to_global(local_b)
		var limit := maxf(float(joint.get_meta(&"break_distance")), 0.0001)
		var damage := point_a.distance_to(point_b) / limit

		worst_stress = maxf(worst_stress, damage)
		body_stress[body_a] = maxf(body_stress.get(body_a, 0.0), damage)
		body_stress[body_b] = maxf(body_stress.get(body_b, 0.0), damage)

		if damage >= 1.0:
			broken_count += 1
			beam_broke.emit(joint.name)
			joints.erase(joint)
			joint.queue_free()

	_tint_bodies(body_stress)

func _tint_bodies(body_stress: Dictionary) -> void:
	for body in body_stress:
		if not is_instance_valid(body) or not body.has_meta(&"part_meshes"):
			continue

		var amount := clampf(float(body_stress[body]) * STRESS_TINT_GAIN, 0.0, 1.0)
		for mesh in body.get_meta(&"part_meshes"):
			var mesh_instance := mesh as MeshInstance3D
			if mesh_instance == null:
				continue
			var material := mesh_instance.material_override as StandardMaterial3D
			if material != null:
				var base_color: Color = mesh_instance.get_meta(&"base_color")
				material.albedo_color = base_color.lerp(Color.RED, amount)
