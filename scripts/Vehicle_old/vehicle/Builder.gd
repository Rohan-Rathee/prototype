class_name Builder
extends RefCounted

const WHEEL_RADIUS := 0.45
const WHEEL_NODES := 16
const WHEEL_MASS := 0.35
const WHEEL_COMPLIANCE := 0.00035
const WHEEL_HALF_WIDTH := 0.12
const HALF_TRACK := 0.78
const HALF_WHEELBASE := 1.35

static func build(solver: PhysicsSolver, origin: Vector3) -> Dictionary:
	var chassis: Array[StructuralPoint] = []
	for y in [0.0, 0.72]:
		for x in [-0.85, 0.85]:
			for z in [-0.58, 0.58]:
				chassis.append(solver.add_point(origin + Vector3(x, y, z), 3.0))

	for base in [0, 4]:
		solver.add_beam(chassis[base], chassis[base + 1])
		solver.add_beam(chassis[base], chassis[base + 2])
		solver.add_beam(chassis[base + 1], chassis[base + 3])
		solver.add_beam(chassis[base + 2], chassis[base + 3])

	for i in 4:
		solver.add_beam(chassis[i], chassis[i + 4])

	for pair in [[0, 3], [1, 2], [4, 7], [5, 6], [0, 5], [1, 4], [2, 7], [3, 6], [0, 6], [2, 4], [1, 7], [3, 5]]:
		solver.add_beam(chassis[pair[0]], chassis[pair[1]])

	solver.add_beam(chassis[0], chassis[7])
	solver.add_beam(chassis[1], chassis[6]) 

	var hubs: Dictionary = {}
	var rings: Dictionary = {}
	var wheel_names := ["rear_left", "rear_right", "front_left", "front_right"]
	var wheel_positions := [
		Vector3(-HALF_WHEELBASE, -0.12, -HALF_TRACK),
		Vector3(-HALF_WHEELBASE, -0.12, HALF_TRACK),
		Vector3(HALF_WHEELBASE, -0.12, -HALF_TRACK),
		Vector3(HALF_WHEELBASE, -0.12, HALF_TRACK)
	]
	
	var sus_mount_points: Array[StructuralPoint] = [chassis[4], chassis[5], chassis[6], chassis[7]]
	var beam_mount_points: Array[StructuralPoint] = [chassis[0], chassis[1], chassis[2], chassis[3]]

	for i in wheel_names.size():
		var wheel_name: String = wheel_names[i]
		var hub := solver.add_point(origin + wheel_positions[i], 1.1)
		hubs[wheel_name + "_hub"] = hub
		solver.add_spring(sus_mount_points[i], hub)
		solver.add_beam(beam_mount_points[i], hub)
		rings[wheel_name + "_ring"] = _build_wheel(solver, hub)

	solver.add_beam(hubs["rear_left_hub"], hubs["rear_right_hub"])
	solver.add_beam(hubs["front_left_hub"], hubs["front_right_hub"])
	solver.add_beam(hubs["rear_left_hub"], beam_mount_points[1])
	solver.add_beam(hubs["front_left_hub"], beam_mount_points[3])
	solver.add_beam(hubs["rear_right_hub"], beam_mount_points[0])
	solver.add_beam(hubs["front_right_hub"], beam_mount_points[2])

	return {
		"body": chassis[0],
		"chassis": chassis,
		"hubs": hubs,
		"rings": rings,
		"wheel_names": wheel_names
	}

static func _build_wheel(solver: PhysicsSolver, hub: StructuralPoint) -> Array[StructuralPoint]:
	var left: Array[StructuralPoint] = []
	var right: Array[StructuralPoint] = []
	for i in WHEEL_NODES:
		var angle := TAU * float(i) / WHEEL_NODES
		var rim := Vector3(cos(angle), sin(angle), 0.0) * WHEEL_RADIUS
		left.append(solver.add_point(hub.position + rim + Vector3(0.0, 0.0, -WHEEL_HALF_WIDTH), WHEEL_MASS))
		right.append(solver.add_point(hub.position + rim + Vector3(0.0, 0.0, WHEEL_HALF_WIDTH), WHEEL_MASS))

	for i in WHEEL_NODES:
		var next := (i + 1) % WHEEL_NODES
		var brace := (i + 2) % WHEEL_NODES

		for side in [left, right]:
			var edge := solver.add_beam(side[i], side[next], WHEEL_COMPLIANCE)
			edge.tag = "tyre_edge"
			var wall := solver.add_beam(side[i], side[brace], WHEEL_COMPLIANCE)
			wall.tag = "tyre_wall"

		var spoke_l := solver.add_beam(hub, left[i], WHEEL_COMPLIANCE)
		spoke_l.tag = "tyre_spoke"
		var spoke_r := solver.add_beam(hub, right[i], WHEEL_COMPLIANCE)
		spoke_r.tag = "tyre_spoke"

		var rung := solver.add_beam(left[i], right[i])
		rung.tag = "rim_brace"
		var cross := solver.add_beam(left[i], right[next])
		cross.tag = "rim_brace"

	var ring: Array[StructuralPoint] = []
	ring.append_array(left)
	ring.append_array(right)
	return ring
