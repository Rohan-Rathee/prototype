class_name BeamMaterial
extends RefCounted

#stores a beam's physical properties

var id: StringName
var density: float         
var radius: float           
var break_distance: float   
var color: Color

func _init(p_id: StringName, p_density: float, p_radius: float, p_break_distance: float, p_color: Color) -> void:
	id = p_id
	density = p_density
	radius = p_radius
	break_distance = p_break_distance
	color = p_color

static func steel() -> BeamMaterial:
	return BeamMaterial.new(&"steel", 7850.0, 0.030, 0.15, Color(0.55, 0.58, 0.62))

static func aluminium() -> BeamMaterial:
	return BeamMaterial.new(&"aluminium", 2700.0, 0.035, 0.10, Color(0.78, 0.80, 0.83))

static func wood() -> BeamMaterial:
	return BeamMaterial.new(&"wood", 600.0, 0.050, 0.06, Color(0.62, 0.45, 0.27))