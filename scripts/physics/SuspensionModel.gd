class_name SuspensionModel
extends JointModel

var travel_compression: float = 0.28
var travel_droop: float = 0.18
var spring_stiffness: float = 18000.0
var spring_damping: float = 1800.0
var lock_spin: bool = false   # true when a separate hinge carries the wheel

func _init(p_id: StringName, p_chassis_id: StringName, p_wheel_id: StringName, p_anchor: Vector3) -> void:
	super(p_id, p_chassis_id, p_wheel_id, p_anchor, JointType.HINGE)

func instantiate(parent: Node, bodies: Dictionary) -> Joint3D:
	if not bodies.has(body_a_id) or not bodies.has(body_b_id):
		push_error("Suspension '%s' references a missing rigid body." % id)
		return null

	var frame: RigidBody3D = bodies[body_a_id]
	var wheel: RigidBody3D = bodies[body_b_id]

	if frame == wheel:
		push_error("Suspension '%s' connects a body to itself." % id)
		return null

	var joint := Generic6DOFJoint3D.new()
	joint.name = String(id)
	parent.add_child(joint)
	joint.global_position = anchor
	joint.global_basis = Basis.IDENTITY
	joint.node_a = joint.get_path_to(frame)
	joint.node_b = joint.get_path_to(wheel)
	joint.exclude_nodes_from_collision = true

	_lock_linear_axis(joint, "x") # x translation
	_lock_linear_axis(joint, "z") # z translation

	#y translation and limits
	joint.set("linear_limit_y/enabled", true)
	joint.set("linear_limit_y/lower_distance", -travel_compression)
	joint.set("linear_limit_y/upper_distance", travel_droop)

	_lock_angular_axis(joint, "x") #rotation
	_lock_angular_axis(joint, "y")
	if lock_spin:
		_lock_angular_axis(joint, "z")
	else:
		joint.set("angular_limit_z/enabled", false)

	# y spring properties
	joint.set("linear_spring_y/enabled", true)
	joint.set("linear_spring_y/stiffness", spring_stiffness)
	joint.set("linear_spring_y/damping", spring_damping)
	joint.set("linear_spring_y/equilibrium_point", 0.0)

	return joint

func _lock_linear_axis(joint: Generic6DOFJoint3D, axis_name: String) -> void:
	joint.set("linear_limit_%s/enabled" % axis_name, true)
	joint.set("linear_limit_%s/lower_distance" % axis_name, 0.0)
	joint.set("linear_limit_%s/upper_distance" % axis_name, 0.0)

func _lock_angular_axis(joint: Generic6DOFJoint3D, axis_name: String) -> void:
	joint.set("angular_limit_%s/enabled" % axis_name, true)
	joint.set("angular_limit_%s/lower_angle" % axis_name, 0.0)
	joint.set("angular_limit_%s/upper_angle" % axis_name, 0.0)