class_name Builder
extends RefCounted

const WHEEL_RADIUS := 0.45
const RING_NODES := 12
const TYRE_COMPLIANCE := 0.0005 

static func build(solver: PhysicsSolver, origin: Vector3) -> Dictionary:
	# Chassis frame: a braced rectangle
	var rb := solver.add_point(origin + Vector3(-0.9, 0.0, 0.0), 4.0)
	var fb := solver.add_point(origin + Vector3(0.9, 0.0, 0.0), 4.0)
	var rt := solver.add_point(origin + Vector3(-0.7, 0.8, 0.0), 3.0)
	var ft := solver.add_point(origin + Vector3(0.7, 0.8, 0.0), 3.0)

	var rear_hub := solver.add_point(origin + Vector3(-1.4, -0.1, 0.0), 1.0)
	var front_hub := solver.add_point(origin + Vector3(1.4, -0.1, 0.0), 1.0)

	solver.add_beam(rb, fb)
	solver.add_beam(fb, ft)
	solver.add_beam(ft, rt)
	solver.add_beam(rt, rb)
	solver.add_beam(rb, ft)
	solver.add_beam(fb, rt)

	solver.add_beam(rb, rear_hub)
	solver.add_beam(fb, front_hub)
	solver.add_spring(rt, rear_hub)
	solver.add_spring(ft, front_hub)

	return {
		"body": rb,
		"rear_hub": rear_hub,
		"front_hub": front_hub,
		"rear_ring": _build_wheel(solver, rear_hub),
		"front_ring": _build_wheel(solver, front_hub),
	}

static func _build_wheel(solver: PhysicsSolver, hub: StructuralPoint) -> Array[StructuralPoint]:
	var ring: Array[StructuralPoint] = []
	for i in RING_NODES:
		var angle := TAU * float(i) / RING_NODES
		var offset := Vector3(cos(angle), sin(angle), 0.0) * WHEEL_RADIUS
		ring.append(solver.add_point(hub.position + offset, 0.4))

	for i in RING_NODES:
		var node := ring[i]
		var next := ring[(i + 1) % RING_NODES]
		var skip := ring[(i + 2) % RING_NODES]

		var wall := solver.add_beam(node, next, TYRE_COMPLIANCE)
		wall.tag = "tyre_wall"
		var brace := solver.add_beam(node, skip, TYRE_COMPLIANCE)   # stops ovalizing and inverting
		brace.tag = "tyre_wall"
		var spoke := solver.add_beam(hub, node, TYRE_COMPLIANCE)
		spoke.tag = "tyre_spoke"
	return ring
