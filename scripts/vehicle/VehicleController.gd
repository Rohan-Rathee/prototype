class_name VehicleController
extends Node

@export var drive_torque: float = 950.0
@export var brake_torque: float = 500.0
@export var max_steering_angle: float = 0.35

var driven_wheels: Array[RigidBody3D] = []
var steerable_wheels: Array[RigidBody3D] = []

func _physics_process(_delta: float) -> void:
	var throttle := Input.get_axis("move_backward", "move_forward")
	var steering := Input.get_axis("steer_right", "steer_left")
	var braking := Input.is_action_pressed("brake")

	for wheel in driven_wheels:
		var axle_axis := wheel.global_basis.z.normalized()
		if absf(throttle) > 0.01:
			wheel.apply_torque(axle_axis * throttle * drive_torque)
		if braking:
			var spin := wheel.angular_velocity.dot(axle_axis)
			wheel.apply_torque(-axle_axis * spin * brake_torque)

	for wheel in steerable_wheels:
        #placeholder for eventual steering
		pass
