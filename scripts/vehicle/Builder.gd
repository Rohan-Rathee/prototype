class_name Builder
extends RefCounted

const WHEEL_RADIUS := 0.45
const RING_NODES := 12
const CHASSIS_STIFFNESS := 0.9
const RING_STIFFNESS :=0.7
const SPOKE_STIFFNESS := 0.4

static func build(solver: PhysicsSolver, origin: Vector3) -> Dictionary:
	
	var rear_hub := solver.add_point(origin + Vector3(-1.4, 0.0, 0.0), 3.0)
	var front_hub := solver.add_point(origin + Vector3(1.4, 0.0, 0.0), 3.0)
	var rear_top := solver.add_point(origin + Vector3(-0.9, 0.9, 0.0), 2.0)
	var front_top := solver.add_point(origin + Vector3(0.9, 0.9, 0.0), 2.0)
	
	solver.add_beam(rear_hub, front_hub, CHASSIS_STIFFNESS)
	solver.add_beam(front_hub, front_top, CHASSIS_STIFFNESS)
	solver.add_beam(front_top, rear_top, CHASSIS_STIFFNESS)
	solver.add_beam(rear_top, rear_hub, CHASSIS_STIFFNESS)
	solver.add_beam(rear_hub, front_top, CHASSIS_STIFFNESS)
	solver.add_beam(front_hub, rear_top, CHASSIS_STIFFNESS)

	var rear_ring := _build_wheel(solver, rear_hub)
	var front_ring := _build_wheel(solver, front_hub)
	
	return {
		"rear_hub": rear_hub,
		"front_hub": front_hub,
		"rear_ring": rear_ring,
		"front_ring": front_ring,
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
		solver.add_beam(node, next, RING_STIFFNESS)
		solver.add_beam(hub, node, SPOKE_STIFFNESS)

	return ring