
class_name StructuralBeam
extends RefCounted

var point_a: StructuralPoint
var point_b: StructuralPoint

var rest_length: float
var stiffness: float = 0.8
var breaking_strength: float = 10

var current_stress: float = 0.0
var broken: bool = false
var tag: String = ""

func _init(a: StructuralPoint, b: StructuralPoint, beam_stiffness: float = 0.8) -> void:
	point_a = a
	point_b = b
	rest_length = a.position.distance_to(b.position)
	stiffness = clampf(beam_stiffness, 0.0, 1.0)

func solve() -> void:
	if broken:
		return

	var delta := point_b.position - point_a.position
	var distance := delta.length()

	if distance < 0.0001:
		return

	var error := distance - rest_length
	current_stress = absf(error) / maxf(rest_length, 0.001)

	if current_stress > breaking_strength:
		broken = true
		return

	var total_inverse_mass := point_a.inverse_mass + point_b.inverse_mass

	if total_inverse_mass <= 0.0:
		return

	var correction := delta * (error / distance * stiffness)

	point_a.position += correction * (point_a.inverse_mass / total_inverse_mass)
	point_b.position -= correction * (point_b.inverse_mass / total_inverse_mass)
	