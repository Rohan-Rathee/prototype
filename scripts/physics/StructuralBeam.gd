class_name StructuralBeam
extends RefCounted

var point_a: StructuralPoint
var point_b: StructuralPoint

var rest_length: float
var compliance: float = 0.0
var breaking_strength: float = INF
var lambda: float = 0.0
var current_stress: float = 0.0
var broken: bool = false
var tag: String = ""

func _init(a: StructuralPoint, b: StructuralPoint, beam_compliance: float = 0.0) -> void:
	point_a = a
	point_b = b
	rest_length = a.position.distance_to(b.position)
	compliance = beam_compliance

func solve(delta: float) -> void:
	if broken:
		return
	var d := point_b.position - point_a.position
	var dist := d.length()
	if dist < 0.0001:
		return
	var w := point_a.inverse_mass + point_b.inverse_mass
	if w <= 0.0:
		return

	var c := dist - rest_length
	current_stress = absf(c) / maxf(rest_length, 0.001)
	if current_stress > breaking_strength:
		broken = true
		return

	var alpha := compliance / (delta * delta)
	var dlambda := (-c - alpha * lambda) / (w + alpha)
	lambda += dlambda

	var n := d / dist

	point_a.position -= n * (dlambda * point_a.inverse_mass)
	point_b.position += n * (dlambda * point_b.inverse_mass)
