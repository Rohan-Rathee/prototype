class_name VehicleEditOps
extends RefCounted
var parent: Node3D
var blueprint: VehicleBlueprint
var vehicle: Dictionary
var monitor: BeamMonitor
var protected_ids: Array = []   # beams that can never be deleted (the camera follows one of them)
var _counter: int = 0


func _init(p_parent: Node3D, p_blueprint: VehicleBlueprint, p_vehicle: Dictionary, p_monitor: BeamMonitor, p_protected: Array = []) -> void:
	parent = p_parent
	blueprint = p_blueprint
	vehicle = p_vehicle
	monitor = p_monitor
	protected_ids = p_protected

static func default_palette() -> Array[BeamMaterial]:
	var palette: Array[BeamMaterial] = []
	palette.append(BeamMaterial.new(&"steel", 7800.0, 0.045, 1.5, Color(0.55, 0.58, 0.62)))
	palette.append(BeamMaterial.new(&"aluminium", 2700.0, 0.045, 0.35, Color(0.78, 0.80, 0.83)))
	palette.append(BeamMaterial.new(&"wood", 600.0, 0.060, 0.15, Color(0.62, 0.45, 0.27)))
	palette.append(BeamMaterial.new(&"weak rod", 7800.0, 0.020, 0.05, Color(0.85, 0.35, 0.25)))
	return palette


func body_of(body_id: StringName) -> RigidBody3D:
	return vehicle["bodies"].get(body_id) as RigidBody3D

func node_world(node_id: StringName) -> Vector3:
	for item in blueprint.node_attachments.get(node_id, []):
		var body := body_of(item["body"])
		if not is_instance_valid(body):
			continue
		var model := blueprint.find_body(item["body"])
		if model is BeamModel:
			var beam := model as BeamModel
			var half := beam.length * 0.5
			return body.to_global(Vector3(0.0, -half if beam.node_a_id == node_id else half, 0.0))
		return body.to_global(model.origin.affine_inverse() * blueprint.nodes[node_id])
	return blueprint.nodes.get(node_id, Vector3.ZERO)

func beam_endpoints(beam_id: StringName) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var beam := blueprint.find_body(beam_id) as BeamModel
	var body := body_of(beam_id)
	if beam == null or not is_instance_valid(body):
		return result
	var half := beam.length * 0.5
	result.append(body.to_global(Vector3(0.0, -half, 0.0)))
	result.append(body.to_global(Vector3(0.0, half, 0.0)))
	return result


func set_material(beam_id: StringName, material: BeamMaterial) -> bool:
	var beam := blueprint.find_body(beam_id) as BeamModel
	var body := body_of(beam_id)
	if beam == null or not is_instance_valid(body):
		return false

	beam.beam_material = material
	beam.mass = material.density * PI * material.radius * material.radius * beam.length
	body.mass = maxf(beam.mass, 0.01)

	for part in beam.parts:
		part["radius"] = material.radius
		part["color"] = material.color

	for child in body.get_children():
		if child is CollisionShape3D:
			var shape := (child as CollisionShape3D).shape as CylinderShape3D
			if shape != null:
				shape.radius = material.radius
		elif child is MeshInstance3D:
			var mesh_instance := child as MeshInstance3D
			var cylinder := mesh_instance.mesh as CylinderMesh
			if cylinder != null:
				cylinder.top_radius = material.radius
				cylinder.bottom_radius = material.radius
			mesh_instance.set_meta(&"base_color", material.color)
			var standard := mesh_instance.material_override as StandardMaterial3D
			if standard != null:
				standard.albedo_color = material.color

	_refresh_break_distances(body)
	_prune_joints()
	monitor.setup(vehicle["joints"])
	return true

func set_welded(beam_id: StringName, welded: bool) -> bool:
	var beam := blueprint.find_body(beam_id) as BeamModel
	if beam == null or beam.welded == welded:
		return false
	blueprint.set_beam_welded(beam_id, welded)
	_rebuild_node(beam.node_a_id)
	_rebuild_node(beam.node_b_id)
	return true

func delete_beam(beam_id: StringName) -> bool:
	var beam := blueprint.find_body(beam_id) as BeamModel
	if beam == null or protected_ids.has(beam_id):
		return false

	var node_a := beam.node_a_id
	var node_b := beam.node_b_id
	var body := body_of(beam_id)

	var joints: Array = vehicle["`"]
	for i in range(joints.size() - 1, -1, -1):
		var joint := joints[i] as Joint3D
		if not is_instance_valid(joint):
			joints.remove_at(i)
		elif is_instance_valid(body) and _joint_touches(joint, body):
			joints.remove_at(i)
			joint.free()

	blueprint.remove_beam(beam_id)
	vehicle["bodies"].erase(beam_id)
	if is_instance_valid(body):
		body.free()

	_rebuild_node(node_a)
	_rebuild_node(node_b)
	return true

func add_beam(node_a: StringName, node_b: StringName, material: BeamMaterial, welded: bool) -> StringName:
	if node_a == node_b or not blueprint.nodes.has(node_a) or not blueprint.nodes.has(node_b):
		return &""
	var position_a := node_world(node_a)
	var position_b := node_world(node_b)
	if position_a.distance_to(position_b) < 0.05:
		return &""

	_counter += 1
	var beam_id := StringName("player_beam_%d" % _counter)
	while blueprint.find_body(beam_id) != null:
		_counter += 1
		beam_id = StringName("player_beam_%d" % _counter)
	var hub_a := blueprint.hub_of(node_a)
	var hub_b := blueprint.hub_of(node_b)

	var model := BeamModel.new(beam_id, node_a, node_b, position_a, position_b, material, welded)
	blueprint.add_body(model)
	blueprint.beams.append(model)
	blueprint.attach(node_a, beam_id, welded)
	blueprint.attach(node_b, beam_id, welded)

	var body := model.instantiate(parent, String(beam_id), model.origin)
	vehicle["bodies"][beam_id] = body

	var carrier := body_of(hub_a if hub_a != &"" else hub_b)
	if is_instance_valid(carrier):
		body.linear_velocity = _point_velocity(carrier, body.global_position)
		body.angular_velocity = carrier.angular_velocity

	var joint_type := JointModel.JointType.FIXED if welded else JointModel.JointType.BALL
	var models: Array[JointModel] = []
	for entry in [[node_a, hub_a, position_a], [node_b, hub_b, position_b]]:
		var node_id: StringName = entry[0]
		var hub_id: StringName = entry[1]
		if hub_id == &"":
			continue
		var joint := JointModel.new(StringName("node_%s_%s_%s" % [node_id, hub_id, beam_id]), hub_id, beam_id, entry[2], joint_type)
		joint.node_id = node_id
		joint.break_distance = minf(_break_distance_of(body_of(hub_id)), material.break_distance)
		blueprint.add_joint(joint)
		models.append(joint)

	_instantiate(models)
	_prune_joints()
	monitor.setup(vehicle["joints"])
	return beam_id

func _rebuild_node(node_id: StringName) -> void:
	var joints: Array = vehicle["joints"]
	for i in range(joints.size() - 1, -1, -1):
		var joint := joints[i] as Joint3D
		if not is_instance_valid(joint):
			joints.remove_at(i)
		elif joint.has_meta(&"node_id") and joint.get_meta(&"node_id") == node_id:
			joints.remove_at(i)
			joint.free()

	blueprint.remove_node_joint_models(node_id)
	var models := blueprint.make_node_joints(node_id, node_world(node_id))
	for model in models:
		blueprint.add_joint(model)
	_instantiate(models)
	_prune_joints()
	monitor.setup(vehicle["joints"])


func _instantiate(models: Array[JointModel]) -> void:
	for model in models:
		var joint := model.instantiate(parent, vehicle["bodies"])
		if joint != null:
			vehicle["joints"].append(joint)

func _prune_joints() -> void:
	var joints: Array = vehicle["joints"]
	for i in range(joints.size() - 1, -1, -1):
		if not is_instance_valid(joints[i]):
			joints.remove_at(i)

func _joint_touches(joint: Joint3D, body: Node) -> bool:
	return joint.get_node_or_null(joint.node_a) == body or joint.get_node_or_null(joint.node_b) == body

func _refresh_break_distances(body: RigidBody3D) -> void:
	for joint in vehicle["joints"]:
		if not is_instance_valid(joint) or not joint.has_meta(&"break_distance"):
			continue
		if not _joint_touches(joint, body):
			continue
		var body_a := joint.get_node_or_null(joint.node_a) as RigidBody3D
		var body_b := joint.get_node_or_null(joint.node_b) as RigidBody3D
		joint.set_meta(&"break_distance", minf(_break_distance_of(body_a), _break_distance_of(body_b)))


func _break_distance_of(body: RigidBody3D) -> float:
	if not is_instance_valid(body):
		return INF
	var model := blueprint.find_body(StringName(body.name))
	if model is BeamModel:
		return (model as BeamModel).beam_material.break_distance
	return INF

func _point_velocity(body: RigidBody3D, world_point: Vector3) -> Vector3:
	return body.linear_velocity + body.angular_velocity.cross(world_point - body.global_position)