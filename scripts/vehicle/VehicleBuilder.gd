class_name VehicleBuilder
extends RefCounted

static func build(parent: Node3D, blueprint: VehicleBlueprint) -> Dictionary:
	blueprint.resolve_nodes()
	var parent_of: Dictionary = {}
	var model_by_id: Dictionary = {}
	
	# to access the tree of models
	for model in blueprint.bodies:
		parent_of[model.id] = model.id
		model_by_id[model.id] = model

	# the components merging on basis of fixed connections mentioned the the blueprint file
	for link in blueprint.fixed_connections:
		var a: StringName = link["a"]
		var b: StringName = link["b"]
		if parent_of.has(a) and parent_of.has(b):
			_union(parent_of, a, b)
	
	# tree's root denotation to only have total mass of the group as a whole
	var groups: Dictionary = {}
	for model in blueprint.bodies:
		var root_id: StringName = _find(parent_of, model.id)
		if not groups.has(root_id):
			groups[root_id] = []
		groups[root_id].append(model)


	# iter throguht the trees one tree at a time and sum up their mass
	var bodies: Dictionary = {}
	for root_id in groups:
		var group: Array = groups[root_id]
		var root_model: RigidBodyModel = model_by_id[root_id]
		var merged_parts: Array[Dictionary] = []
		var total_mass := 0.0

		for model in group:
			total_mass += model.mass
			var relative: Transform3D = root_model.origin.affine_inverse() * model.origin
			for part in model.parts:
				var copy: Dictionary = part.duplicate()
				copy["offset"] = relative * part["offset"]
				merged_parts.append(copy)
				
		var world_transform := root_model.origin
		var body := root_model.instantiate(parent, String(root_id), world_transform, merged_parts)
		body.mass = maxf(total_mass, 0.01)
		bodies[root_id] = body

	# connect the component to the tree's rigid body
	for model in blueprint.bodies:
		var root_id: StringName = _find(parent_of, model.id)
		bodies[model.id] = bodies[root_id]

	var created_joints: Array[Joint3D] = []
	for joint_model in blueprint.joints:
		var joint := joint_model.instantiate(parent, bodies)
		if joint != null:
			created_joints.append(joint)

	return {"bodies": bodies, "joints": created_joints, "beams": blueprint.beams}
	
#finds the tree root(current becomes parent of itself)
static func _find(parent_of: Dictionary, item: StringName) -> StringName:
	var current: StringName = item
	while parent_of[current] != current:
		current = parent_of[current]
	return current

#classic union of treens
static func _union(parent_of: Dictionary, a: StringName, b: StringName) -> void:
	var root_a := _find(parent_of, a)
	var root_b := _find(parent_of, b)
	if root_a != root_b:
		parent_of[root_b] = root_a
