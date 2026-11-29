class_name BeamModel
extends RigidBodyModel

#3d aspect of the beam managed here

var node_a_id: StringName
var node_b_id: StringName
var beam_material: BeamMaterial
var welded: bool
var length: float

func _init(p_id: StringName, p_node_a: StringName, p_node_b: StringName, a_position: Vector3, b_position: Vector3, p_material: BeamMaterial, p_welded: bool = false) -> void:
	var beam_length := a_position.distance_to(b_position)
	var beam_mass := p_material.density * PI * p_material.radius * p_material.radius * beam_length
	var beam_origin := Transform3D(_basis_along(b_position - a_position), (a_position + b_position) * 0.5)
	super(p_id, beam_mass, beam_origin)

	node_a_id = p_node_a
	node_b_id = p_node_b
	beam_material = p_material
	welded = p_welded
	length = beam_length
	min_inertia = 1.0

	add_cylinder(Transform3D.IDENTITY, p_material.radius, beam_length, p_material.color)

static func _basis_along(direction: Vector3) -> Basis:
	var y_axis := direction.normalized()
	if y_axis.length_squared() < 0.0001:
		y_axis = Vector3.UP
	var reference := Vector3.UP if absf(y_axis.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x_axis := reference.cross(y_axis).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)