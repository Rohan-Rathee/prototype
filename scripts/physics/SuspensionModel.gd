class_name SuspensionModel
extends JointModel

var travel_compression: float = 1.0
var travel_droop: float = 1.0
var spring_stiffness: float = 18000.0
var spring_damping: float = 1800.0
var axisa: Vector3 = Vector3.DOWN

func _init(p_id: StringName, p_upper_id: StringName, p_lower_id: StringName, p_anchor: Vector3, p_axis: Vector3 = Vector3.DOWN) -> void:
	super(p_id, p_upper_id, p_lower_id, p_anchor, JointType.FIXED)
	axis = p_axis.normalized()

func instantiate(parent: Node, bodies: Dictionary) -> Joint3D:
	if not bodies.has(body_a_id) or not bodies.has(body_b_id):
		push_error("Suspension '%s' references a missing rigid body." % id)
		return null

	var upper := bodies[body_a_id] as RigidBody3D
	var lower := bodies[body_b_id] as RigidBody3D
	if upper == null or lower == null or upper == lower:
		push_error("Suspension '%s' has invalid bodies." % id)
		return null

	var joint := Generic6DOFJoint3D.new()
	joint.name = String(id)
	parent.add_child(joint)

	joint.global_position = anchor
	joint.global_basis = _basis_with_y_axis(axis)
	joint.node_a = joint.get_path_to(upper)
	joint.node_b = joint.get_path_to(lower)
	joint.exclude_nodes_from_collision = true


	_lock_linear_axis(joint, "x") # x translation
	_lock_linear_axis(joint, "z") # z translation

	#y translation and limits
	joint.set("linear_limit_y/enabled", true)
	joint.set("linear_limit_y/lower_distance", -travel_compression)
	joint.set("linear_limit_y/upper_distance", travel_droop)

	for axis_name in ["x", "y", "z"]:
		joint.set("angular_limit_%s/enabled" % axis_name, true)
		joint.set("angular_limit_%s/lower_angle" % axis_name, 0.0)
		joint.set("angular_limit_%s/upper_angle" % axis_name, 0.0)

	# y spring properties
	joint.set("linear_spring_y/enabled", true)
	joint.set("linear_spring_y/stiffness", spring_stiffness)
	joint.set("linear_spring_y/damping", spring_damping)
	joint.set("linear_spring_y/equilibrium_point", 0.0)

	joint.set_meta(&"body_a", upper)
	joint.set_meta(&"body_b", lower)
	joint.set_meta(&"local_a", upper.to_local(anchor))
	joint.set_meta(&"local_b", lower.to_local(anchor))

	return joint

func _lock_linear_axis(joint: Generic6DOFJoint3D, axis_name: String) -> void:
	joint.set("linear_limit_%s/enabled" % axis_name, true)
	joint.set("linear_limit_%s/lower_distance" % axis_name, 0.0)
	joint.set("linear_limit_%s/upper_distance" % axis_name, 0.0)

func _basis_with_y_axis(direction: Vector3) -> Basis:
	var y_axis := direction.normalized()
	if y_axis.length_squared() < 0.0001:
		y_axis = Vector3.DOWN

	var reference := Vector3.UP if absf(y_axis.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x_axis := reference.cross(y_axis).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()

	return Basis(x_axis, y_axis, z_axis)