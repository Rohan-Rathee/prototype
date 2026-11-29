class_name JointModel
extends RefCounted

enum JointType { HINGE , BALL}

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

func instantiate(parents: Node, bodies: Dictionary) -> Joint3D:
	if not bodies.has(body_a_id) or not bodies.has(body_b_id):
		push_error("Joint '%s' references a missing rigid body." % id)
		return null

	var body_a: RigidBody3D = bodies[body_a_id]
	var body_b: RigidBody3D = bodies[body_b_id]
	if body_a == body_b:
		push_warning("Joint '%s' connects two components already merged into the same rigid body; skipping it." % id)
		return null
	var joint: Joint3D

	match joint_type:
		JointType.HINGE:
			joint = HingeJoint3D.new()
		JointType.BALL:
			joint = PinJoint3D.new()
	
	joint.name = String(id)
	parents.add_child(joint)
	joint.global_position = anchor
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
	
func _basis_with_y_axis(direction: Vector3) -> Basis:
	var y_axis := direction.normalized()
	if y_axis.length_squared() < 0.0001:
		y_axis = Vector3.UP
	var reference := Vector3.UP if absf(y_axis.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x_axis := reference.cross(y_axis).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)