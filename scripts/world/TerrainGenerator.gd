class_name TerrainGenerator
extends Node3D

@export var size: Vector2 = Vector2(100.0, 100.0)
@export var thickness: float = 1.0
@export var ground_color: Color = Color(0.28, 0.34, 0.23)

func _ready() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.position.y = -thickness * 0.5
	add_child(ground)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, thickness, size.y)
	collision.shape = shape
	ground.add_child(collision)

	var visual := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.position.y = 0.0

	var material := StandardMaterial3D.new()
	material.albedo_color = ground_color
	material.roughness = 1.0
	visual.material_override = material
	add_child(visual)
