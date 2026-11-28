class_name StructuralPoint
extends  RefCounted

# Structure to create a joint
var position: Vector3
var previous_position: Vector3
var velocity: Vector3 = Vector3.ZERO

# of each join
var mass: float = 1.0
var radius: float = 0.08
var fixed: bool = false

var inverse_mass: float:
	get:
		return 0.0 if fixed or mass <= 0.0 else 1.0 / mass
		
func _init(start_position: Vector3, point_mass: float = 1.0, is_fixed: bool = false) -> void:
	position = start_position
	previous_position = start_position
	mass = point_mass
	fixed = is_fixed
