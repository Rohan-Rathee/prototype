class_name BuggyChassis
extends RefCounted


const RAIL_Y := -0.32
const FOLLOW_BEAM := &"x_r2"          

const WHEEL_MOUNTS := [
	[&"wheel_fl", &"wishbone_bfl_tip", &"wishbone_tfl_tip", &"r1_l", &"r2_l", &"r1_r2_l"],
	[&"wheel_fr", &"wishbone_bfr_tip", &"wishbone_tfr_tip", &"r1_r", &"r2_r", &"r1_r2_r"],
	[&"wheel_rl", &"wishbone_brl_tip", &"wishbone_trl_tip", &"r3_l", &"r4_l", &"r3_r4_l"],
	[&"wheel_rr", &"wishbone_brr_tip", &"wishbone_trr_tip", &"r3_r", &"r4_r", &"r3_r4_r"],
]

const SHOCK_MOUNTS := [
	[&"wheel_fl", &"s_tfl_tip", &"r1_h1_l", &"wishbone_bfl_a", &"r1_l", &"wishbone_bfl_tip"],
	[&"wheel_fr", &"s_tfr_tip", &"r1_h1_r", &"wishbone_bfr_a", &"r1_r", &"wishbone_bfr_tip"],
	[&"wheel_rl", &"s_trl_tip", &"r4_t1_l", &"wishbone_brl_a", &"r3_l", &"wishbone_brl_tip"],
	[&"wheel_rr", &"s_trr_tip", &"r4_t1_r", &"wishbone_brr_a", &"r3_r", &"wishbone_brr_tip"],
]

static func build(bp: VehicleBlueprint, origin: Vector3) -> void:
	var frame := _mat(&"frame", 0.045, Color(0.22, 0.27, 0.34))
	var cage := _mat(&"frame", 0.045, Color(0.22, 0.27, 0.34))
	var body := _mat(&"frame", 0.045, Color(0.22, 0.27, 0.34))

	_pair(bp, origin, &"r0", 1.75, RAIL_Y, 0.62)   
	_pair(bp, origin, &"r1", 1.05, RAIL_Y, 0.62)  
	_pair(bp, origin, &"r2", 0.45, RAIL_Y, 0.62)  
	_pair(bp, origin, &"r3", -0.55, RAIL_Y, 0.62) 
	_pair(bp, origin, &"r4", -1.05, RAIL_Y, 0.62)  
	_pair(bp, origin, &"r5", -1.70, RAIL_Y, 0.62) 

	for pair in [[&"r0", &"r1"], [&"r1", &"r2"], [&"r2", &"r3"], [&"r3", &"r4"], [&"r4", &"r5"]]:
		_side(bp, pair[0], pair[1], frame)
	for n in [&"r0", &"r1", &"r2", &"r3", &"r4", &"r5"]:
		_cross(bp, n, frame)

	for pair in [[&"r1", &"r2"], [&"r2", &"r3"], [&"r3", &"r4"]]:
		_link(bp, StringName("fd_%s_%s_a" % pair), StringName("%s_l" % pair[0]), StringName("%s_r" % pair[1]), frame)
		_link(bp, StringName("fd_%s_%s_b" % pair), StringName("%s_r" % pair[0]), StringName("%s_l" % pair[1]), frame)

	_pair(bp, origin, &"h0", 1.70, 0.02, 0.50)
	_pair(bp, origin, &"h1", 1.05, 0.20, 0.55)
	_pair(bp, origin, &"h2", 0.45, 0.28, 0.58)    

	_side(bp, &"r0", &"h0", body)
	_side(bp, &"r1", &"h1", body)
	_side(bp, &"r2", &"h2", body)
	_side(bp, &"r1", &"h0", body)                
	_side(bp, &"h0", &"h1", body)
	_side(bp, &"h1", &"h2", body)
	for n in [&"h0", &"h1", &"h2"]:
		_cross(bp, n, body)

	_pair(bp, origin, &"c0", 0.05, 0.85, 0.52) 
	_pair(bp, origin, &"c1", -0.55, 0.85, 0.60)   
	_pair(bp, origin, &"m", -0.55, 0.28, 0.62)  

	_side(bp, &"h2", &"c0", cage)         
	_side(bp, &"r3", &"m", cage)      
	_side(bp, &"m", &"c1", cage)  
	_side(bp, &"h2", &"m", cage)                
	_side(bp, &"r2", &"m", cage)                
	_side(bp, &"c0", &"c1", cage)                 
	_cross(bp, &"c0", cage)
	_cross(bp, &"c1", cage)
	_cross(bp, &"m", cage)
	_link(bp, &"roof_diag_a", &"c0_l", &"c1_r", cage)
	_link(bp, &"roof_diag_b", &"c0_r", &"c1_l", cage)

	_pair(bp, origin, &"t1", -1.05, 0.22, 0.58)
	_pair(bp, origin, &"t2", -1.70, 0.12, 0.55)

	_side(bp, &"r4", &"t1", body)
	_side(bp, &"r5", &"t2", body)
	_side(bp, &"m", &"t1", body)
	_side(bp, &"t1", &"t2", body)
	_side(bp, &"c1", &"t1", cage)                 
	_cross(bp, &"t1", body)
	_cross(bp, &"t2", body)

	_add_wishbone(bp, &"wishbone_bfr", &"r1_r", &"r2_r", 0.5)
	_add_wishbone(bp, &"wishbone_bfl", &"r1_l", &"r2_l", -0.5)
	_add_wishbone(bp, &"wishbone_brr", &"r3_r", &"r4_r", 0.5)
	_add_wishbone(bp, &"wishbone_brl", &"r3_l", &"r4_l", -0.5)

	_add_wishbone(bp, &"wishbone_tfr", &"h1_r", &"h2_r", 0.5)
	_add_wishbone(bp, &"wishbone_tfl", &"h1_l", &"h2_l", -0.5)
	_add_wishbone(bp, &"wishbone_trr", &"t1_r", &"m_r", 0.5)
	_add_wishbone(bp, &"wishbone_trl", &"t1_l", &"m_l", -0.5)

	_add_suspension_support(bp, &"s_tfr", &"h1_r", &"h2_r", 0.5)
	_add_suspension_support(bp, &"s_tfl", &"h1_l", &"h2_l", 0.5)
	_add_suspension_support(bp, &"s_trr", &"t1_r", &"m_r", 0.5)
	_add_suspension_support(bp, &"s_trl", &"t1_l", &"m_l", 0.5)

	_link(bp, &"s_tf_x", &"s_tfr_tip", &"s_tfl_tip", body)
	_link(bp, &"s_tr_y", &"s_trr_tip", &"s_trl_tip", body)

	_link(bp, &"s_tf_xx", &"s_tfr_tip", &"h1_l", body)
	_link(bp, &"s_tf_xy", &"s_tfl_tip", &"h1_r", body)
	_link(bp, &"s_tf_xxx", &"s_tfr_tip", &"h2_l", body)
	_link(bp, &"s_tf_xxy", &"s_tfl_tip", &"h2_r", body)

	_link(bp, &"s_tr_xx", &"s_trr_tip", &"m_l", body)
	_link(bp, &"s_tr_xy", &"s_trl_tip", &"m_r", body)
	_link(bp, &"s_tr_xxx", &"s_trr_tip", &"t1_l", body)
	_link(bp, &"s_tr_xxy", &"s_trl_tip", &"t1_r", body)



	


static func _mat(id: StringName, radius: float, color: Color) -> BeamMaterial:
	return BeamMaterial.new(id, 7800.0, radius, 1.5, color)

static func _node(bp: VehicleBlueprint, origin: Vector3, id: StringName, x: float, y: float, z: float) -> void:
	bp.add_node(id, origin + Vector3(x, y, z))

static func _pair(bp: VehicleBlueprint, origin: Vector3, id: StringName, x: float, y: float, z: float) -> void:
	bp.add_node(StringName("%s_l" % id), origin + Vector3(x, y, -z))
	bp.add_node(StringName("%s_r" % id), origin + Vector3(x, y, z))

static func _side(bp: VehicleBlueprint, a: StringName, b: StringName, mat: BeamMaterial) -> void:
	for s in ["l", "r"]:
		bp.add_beam(StringName("%s_%s_%s" % [a, b, s]), StringName("%s_%s" % [a, s]), StringName("%s_%s" % [b, s]), mat, true)

static func _cross(bp: VehicleBlueprint, n: StringName, mat: BeamMaterial) -> void:
	bp.add_beam(StringName("x_%s" % n), StringName("%s_l" % n), StringName("%s_r" % n), mat, true)

static func _link(bp: VehicleBlueprint, id: StringName, a: StringName, b: StringName, mat: BeamMaterial) -> void:
	bp.add_beam(id, a, b, mat, true)
	
static func _add_wishbone(bp: VehicleBlueprint, id: StringName, anchor_a: StringName, anchor_b: StringName, side: float) -> void:
	var position_a: Vector3 = bp.nodes[anchor_a]
	var position_b: Vector3 = bp.nodes[anchor_b]
	var tip_position := (position_a + position_b) * 0.5 + Vector3(0.0, -0.05, side * 1.0)

	var tip_id := StringName("%s_tip" % id)
	bp.add_node(tip_id, tip_position)

	var material := BeamMaterial.new(
		id,
		7800.0,
		0.035,
		1.5,
		Color.ORANGE
	)

	bp.add_beam(StringName("%s_a" % id), anchor_a, tip_id, material, false)
	bp.add_beam(StringName("%s_b" % id), anchor_b, tip_id, material, false)

static func _add_suspension_support(bp: VehicleBlueprint, id: StringName, anchor_a: StringName, anchor_b: StringName, side: float) -> void:
	var position_a: Vector3 = bp.nodes[anchor_a]
	var position_b: Vector3 = bp.nodes[anchor_b]
	var tip_position := (position_a + position_b) * 0.5 + Vector3(0.0, side * 1.0, 0.0) 

	var tip_id := StringName("%s_tip" % id)
	bp.add_node(tip_id, tip_position)

	var material := BeamMaterial.new(
		id,
		7800.0,
		0.035,
		1.5,
		Color.ORANGE
	)

	bp.add_beam(StringName("%s_a" % id), anchor_a, tip_id, material, false)
	bp.add_beam(StringName("%s_b" % id), anchor_b, tip_id, material, false)