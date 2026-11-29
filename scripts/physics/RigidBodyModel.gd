class_name RigidBodyModel
extends RefCounted

var id: StringName
var mass: float = 10.0
var origin: Transform3D = Transform3D.IDENTITY
var parts: Array[Dictionary] = []
var min_inertia: float = 0.0   # >0 stops very light bodies going soft in joints

func _init(p_id: StringName = &"", p_mass: float = 10.0, p_origin: Transform3D = Transform3D.IDENTITY) -> void:
	id = p_id
	mass = p_mass
	origin = p_origin

func add_box(offset: Vector3, size: Vector3, color: Color = Color(0.35, 0.38, 0.42)) -> void:
	parts.append({
		"shape_type": "box",
		"offset": Transform3D(Basis.IDENTITY, offset),
		"size": size,
		"color": color
	})

func add_cylinder(offset: Transform3D, radius: float, height: float, color: Color = Color(0.12, 0.12, 0.13)) -> void:
	parts.append({
		"shape_type": "cylinder",
		"offset": offset,
		"radius": radius,
		"height": height,
		"color": color
	})

func instantiate(parent: Node, body_name: String, world_transform: Transform3D, _merged_parts: Array[Dictionary] = []) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = body_name
	body.mass = maxf(mass, 0.01)
	body.transform = world_transform
	body.can_sleep = false
	if min_inertia > 0.0:
		body.inertia = Vector3.ONE * min_inertia
	body.collision_layer = 2
	body.collision_mask = 1
	parent.add_child(body)

	var part_meshes: Array[MeshInstance3D] = []

	for part in parts:
		var part_transform: Transform3D = part["offset"]

		var collision := CollisionShape3D.new()
		collision.transform = part_transform

		var mesh_instance := MeshInstance3D.new()
		mesh_instance.transform = part_transform

		var material := StandardMaterial3D.new()
		material.albedo_color = part["color"]
		material.roughness = 0.92

		if part["shape_type"] == "box":
			var box := BoxShape3D.new()
			box.size = part["size"]
			collision.shape = box

			var mesh := BoxMesh.new()
			mesh.size = part["size"]
			mesh_instance.mesh = mesh

		elif part["shape_type"] == "cylinder":
			var cylinder := CylinderShape3D.new()
			cylinder.radius = part["radius"]
			cylinder.height = part["height"]
			collision.shape = cylinder

			var mesh := CylinderMesh.new()
			mesh.top_radius = part["radius"]
			mesh.bottom_radius = part["radius"]
			mesh.height = part["height"]
			mesh_instance.mesh = mesh

		mesh_instance.material_override = material
		mesh_instance.set_meta(&"base_color", part["color"])
		part_meshes.append(mesh_instance)

		body.add_child(collision)
		body.add_child(mesh_instance)

	body.set_meta(&"part_meshes", part_meshes)
	return body