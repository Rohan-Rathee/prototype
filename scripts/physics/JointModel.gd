class_name JointModel
extends RefCounted

enum JointType { HINGE, BALL, FIXED }

var id: StringName
var body_a_id: StringName
var body_b_id: StringName
var anchor: Vector3
var axis: Vector3 = Vector3.FORWARD
var joint_type: JointType = JointType.HINGE
var collision_disabled: bool = true
var break_distance: float = INF

func _init(p_id: StringName, p_body_a: StringName, p_body_b: StringName, p_anchor: Vector3, p_type: JointType = JointType.HINGE) -> void:
	id = p_id
	body_a_id = p_body_a
	body_b_id = p_body_b
	anchor = p_anchor
	joint_type = p_type

func instantiate(parent: Node, bodies: Dictionary) -> Joint3D:
	if not bodies.has(body_a_id) or not bodies.has(body_b_id):
		push_error("Joint '%s' references a missing rigid body." % id)
		return null

	var body_a := bodies[body_a_id] as RigidBody3D
	var body_b := bodies[body_b_id] as RigidBody3D
	if body_a == null or body_b == null or body_a == body_b:
		push_error("Joint '%s' has invalid or identical bodies." % id)
		return null

	var joint: Joint3D

	match joint_type:
		JointType.FIXED:
			var fixed := Generic6DOFJoint3D.new()
			_lock_all_axes(fixed)
			joint = fixed
		JointType.BALL:
			joint = PinJoint3D.new()
		JointType.HINGE:
			joint = HingeJoint3D.new()

	joint.name = String(id)
	parent.add_child(joint)
	joint.global_position = anchor

	if joint_type == JointType.HINGE:
		joint.global_basis = _basis_with_z_axis(axis)
	else:
		joint.global_basis = _basis_with_y_axis(axis)
	joint.node_a = joint.get_path_to(body_a)
	joint.node_b = joint.get_path_to(body_b)
	joint.exclude_nodes_from_collision = collision_disabled

	joint.set_meta(&"body_a", body_a)
	joint.set_meta(&"body_b", body_b)
	joint.set_meta(&"local_a", body_a.to_local(anchor))
	joint.set_meta(&"local_b", body_b.to_local(anchor))
	joint.set_meta(&"break_distance", break_distance)

	return joint

func _lock_all_axes(joint: Generic6DOFJoint3D) -> void:
	for axis_name in ["x", "y", "z"]:
		joint.set("linear_limit_%s/enabled" % axis_name, true)
		joint.set("linear_limit_%s/lower_distance" % axis_name, 0.0)
		joint.set("linear_limit_%s/upper_distance" % axis_name, 0.0)

		joint.set("angular_limit_%s/enabled" % axis_name, true)
		joint.set("angular_limit_%s/lower_angle" % axis_name, 0.0)
		joint.set("angular_limit_%s/upper_angle" % axis_name, 0.0)

func _basis_with_y_axis(direction: Vector3) -> Basis:
	var y_axis := direction.normalized()
	if y_axis.length_squared() < 0.0001:
		y_axis = Vector3.UP
	var reference := Vector3.UP if absf(y_axis.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x_axis := reference.cross(y_axis).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)

func _basis_with_z_axis(direction: Vector3) -> Basis:
	var z_axis := direction.normalized()
	if z_axis.length_squared() < 0.0001:
		z_axis = Vector3.BACK
	var reference := Vector3.UP if absf(z_axis.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x_axis := reference.cross(z_axis).normalized()
	var y_axis := z_axis.cross(x_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)