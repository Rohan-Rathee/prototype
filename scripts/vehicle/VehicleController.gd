
class_name VehicleController
extends Node

@export var drive_torque: float = 950.0
@export var brake_torque: float = 1400.0
@export var wheel_radius: float = 0.43
@export var max_steering_angle: float = 0.35

var driven_wheel: Array[RigidBody3D] = []
var steerable_wheels: Array[RigidBody3D] = []

func _physics_process(delta: float) -> void:
	var throttle := Input.get_axis("move_backward", "move_forward")
	var steering := Input.get_axis("steer_right", "steer_left")
	var braking := Input.is_action_pressed("brake")

	for wheel in driven_wheel:
		if not is_instance_valid(wheel):
			continue

		var axle_axis := wheel.global_basis.z.normalized()
		var spin := wheel.angular_velocity.dot(axle_axis)

		if braking:
			_apply_brakes(wheel, axle_axis, spin, delta)
		elif absf(throttle) > 0.01:
			wheel.apply_torque(-axle_axis * throttle * drive_torque)
			
	for wheel in steerable_wheels:
	
        #placeholder for eventual steering
		pass

func _apply_brakes(wheel: RigidBody3D, axle_axis: Vector3, spin: float, delta: float) -> void:
	if absf(spin) < 0.01:
		return

	# Approximate rotational inertia of a solid cylindrical wheel.
	var inertia := 0.5 * wheel.mass * wheel_radius * wheel_radius

	var stopping_torque := absf(spin) * inertia / maxf(delta, 0.0001)
	var applied_torque := minf(brake_torque, stopping_torque)

	wheel.apply_torque(-axle_axis * signf(spin) * applied_torque)
