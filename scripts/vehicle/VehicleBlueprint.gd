class_name VehicleBlueprint
extends RefCounted
#Vehicle standard template with all stuff and parts of a vehicle
# planning to make components with a fixed connection to become one component
var bodies: Array[RigidBodyModel] = []
var fixed_connections: Array[Dictionary] = []
var joints: Array[JointModel] = []

func add_body(body: RigidBodyModel) -> void:
	bodies.append(body)

func connect_fixed(body_a_id: StringName, body_b_id: StringName) -> void:
	fixed_connections.append({"a": body_a_id, "b": body_b_id})

func add_joint(joint: JointModel) -> void:
	joints.append(joint)

func find_body(body_id: StringName) -> RigidBodyModel:
	for body in bodies:
		if body.id == body_id:
			return body
	return null
