class_name SuspensionSpring
extends  RefCounted

# Structure to create a spring
var a: StructuralPoint
var b: StructuralPoint
var rest_length: float
var stiffness: float 
var damping: float
var min_length: float
var max_length: float

func _init(a: StructuralPoint, b: StructuralPoint, spring_stiffness: float = 0.8, spring_damping: float = 0.1) -> void:
	self.a = a
	self.b = b
	self.rest_length = a.position.distance_to(b.position)
	self.stiffness = spring_stiffness
	self.damping = spring_damping
	self.min_length = rest_length * 0.65
	self.max_length = rest_length * 1.25

func apply(delta: float) -> void:
	var d := b.position - a.position
	var length := d.length()
	if length < 0.0001:
		return
	var dir := d / length
	var rel_vel := ((b.position - b.previous_position) - (a.position - a.previous_position)) / delta
	#f=-kx - damping
	var force := stiffness * (length - rest_length) + damping * rel_vel.dot(dir)
	a.position += dir * force * a.inverse_mass * delta * delta
	b.position -= dir * force * b.inverse_mass * delta * delta

func solve_limits() -> void:
	var d := b.position - a.position
	var length := d.length()
	if length < 0.0001:
		return
	var target := clampf(length, min_length, max_length)
	if is_equal_approx(target, length):
		return
	
	var w := a.inverse_mass + b.inverse_mass

	if w <= 0.0:
		return
	var correction := d * ((length - target)/ length)
	a.position += correction * (a.inverse_mass/w)
	b.position += correction * (b.inverse_mass/w)