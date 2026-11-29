class_name VehicleBlueprint
extends RefCounted

var bodies: Array[RigidBodyModel] = []
var fixed_connections: Array[Dictionary] = []
var joints: Array[JointModel] = []
var nodes: Dictionary = {}
var beams: Array[BeamModel] = []
var node_attachments: Dictionary = {}
var _nodes_resolved: bool = false

func add_body(body: RigidBodyModel) -> void:
	if find_body(body.id) != null:
		push_error("Duplicate body ID: %s" % body.id)
		return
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

func add_node(node_id: StringName, position: Vector3) -> void:
	if nodes.has(node_id):
		push_error("Duplicate node ID: %s" % node_id)
		return
	nodes[node_id] = position
	node_attachments[node_id] = []

func add_beam(beam_id: StringName, node_a: StringName, node_b: StringName, material: BeamMaterial, welded: bool = true) -> BeamModel:
	if not nodes.has(node_a) or not nodes.has(node_b):
		push_error("Beam '%s' uses a node that does not exist." % beam_id)
		return null
	if find_body(beam_id) != null:
		push_error("Duplicate beam ID: %s" % beam_id)
		return null

	var beam := BeamModel.new(beam_id, node_a, node_b, nodes[node_a], nodes[node_b], material, welded)
	add_body(beam)
	beams.append(beam)
	attach(node_a, beam_id, welded)
	attach(node_b, beam_id, welded)
	return beam

func attach(node_id: StringName, body_id: StringName, welded: bool = true) -> void:
	if not node_attachments.has(node_id):
		push_error("Node '%s' does not exist." % node_id)
		return
	if find_body(body_id) == null:
		push_error("Body '%s' does not exist." % body_id)
		return
	node_attachments[node_id].append({"body": body_id, "welded": welded})

func resolve_nodes() -> void:
	if _nodes_resolved:
		return
	_nodes_resolved = true

	for node_id in node_attachments:
		var items: Array = node_attachments[node_id]
		if items.size() < 2:
			continue

		var hub_id: StringName = items[0]["body"]
		for item in items:
			if item["welded"]:
				hub_id = item["body"]
				break

		for item in items:
			var body_id: StringName = item["body"]
			if body_id == hub_id:
				continue

			var joint_type := JointModel.JointType.FIXED if item["welded"] else JointModel.JointType.BALL
			var joint := JointModel.new(
				StringName("node_%s_%s_%s" % [node_id, hub_id, body_id]),
				hub_id,
				body_id,
				nodes[node_id],
				joint_type
			)
			joint.break_distance = minf(_break_distance(hub_id), _break_distance(body_id))
			add_joint(joint)

func _break_distance(body_id: StringName) -> float:
	var model := find_body(body_id)
	if model is BeamModel:
		return (model as BeamModel).beam_material.break_distance
	return INF
