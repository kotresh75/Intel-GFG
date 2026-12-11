extends Node3D
class_name CityBuilder

const ARENA_HALF := 95.0

var ring_points: Array[Vector3] = []


func build_city() -> void:
	_create_arena_floor()
	_create_fortress_platforms_and_ramps()
	_create_tactical_pillars()
	_create_jump_pads()
	_create_arena_walls()


func _add_box(pos: Vector3, size: Vector3, mat: Material, with_collision: bool = true, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	mesh_inst.rotation_degrees = rot_deg
	add_child(mesh_inst)

	if with_collision:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation_degrees = rot_deg
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		add_child(body)
	return mesh_inst


func _create_arena_floor() -> void:
	var stone_floor := TextureUtils.make_quake_brick_material(Color(0.70, 0.66, 0.58), Color(0.46, 0.43, 0.38))
	_add_box(Vector3(0.0, -0.5, 0.0), Vector3(ARENA_HALF * 2.1, 1.0, ARENA_HALF * 2.1), stone_floor, true)

	# Central Doom/Quake steel battle octagon/platform with hazard rim
	var steel_mat := TextureUtils.make_doom_panel_material(Color(0.36, 0.40, 0.45), Color(0.18, 0.20, 0.24), Color(0.75, 0.78, 0.82))
	var hazard_mat := TextureUtils.make_hazard_stripe_material()
	_add_box(Vector3(0.0, 0.03, 0.0), Vector3(27.0, 0.06, 27.0), hazard_mat, false)
	_add_box(Vector3(0.0, 0.05, 0.0), Vector3(25.0, 0.10, 25.0), steel_mat, true)
	ring_points.append(Vector3(0.0, 2.0, 0.0))


func _create_fortress_platforms_and_ramps() -> void:
	var stone_mat := TextureUtils.make_quake_brick_material(Color(0.76, 0.71, 0.62), Color(0.50, 0.46, 0.40))
	var trim_mat := TextureUtils.make_doom_panel_material(Color(0.30, 0.35, 0.40), Color(0.16, 0.18, 0.22), Color(0.72, 0.75, 0.78))

	# 4 elevated corner fortresses with walkable ramps
	var corners: Array[Vector3] = [
		Vector3(-42.0, 0.0, -42.0),
		Vector3(42.0, 0.0, -42.0),
		Vector3(-42.0, 0.0, 42.0),
		Vector3(42.0, 0.0, 42.0),
	]
	for c in corners:
		# Upper platform (height 4.5m)
		_add_box(c + Vector3(0.0, 2.25, 0.0), Vector3(22.0, 4.5, 22.0), stone_mat, true)
		_add_box(c + Vector3(0.0, 4.55, 0.0), Vector3(22.4, 0.25, 22.4), trim_mat, false)
		ring_points.append(c + Vector3(0.0, 6.2, 0.0))

		# Ramp facing inward toward center
		var inward_dir := (-c).normalized()
		var ramp_pos := c + inward_dir * 16.5 + Vector3(0.0, 2.1, 0.0)
		var yaw_deg := rad_to_deg(atan2(inward_dir.x, inward_dir.z))
		_add_box(ramp_pos, Vector3(6.5, 0.6, 14.0), trim_mat, true, Vector3(19.0, yaw_deg, 0.0))

	# Two high sniper/parkour bridges
	_add_box(Vector3(0.0, 4.2, -42.0), Vector3(62.0, 0.7, 7.0), trim_mat, true)
	_add_box(Vector3(0.0, 4.2, 42.0), Vector3(62.0, 0.7, 7.0), trim_mat, true)
	ring_points.append(Vector3(0.0, 6.2, -42.0))
	ring_points.append(Vector3(0.0, 6.2, 42.0))


func _create_tactical_pillars() -> void:
	var pillar_mat := TextureUtils.make_quake_brick_material(Color(0.74, 0.70, 0.62), Color(0.48, 0.44, 0.38))
	var cap_mat := TextureUtils.make_doom_panel_material(Color(0.32, 0.36, 0.42), Color(0.16, 0.18, 0.22), Color(0.75, 0.78, 0.82))
	var positions := [
		Vector3(-20.0, 4.0, 0.0), Vector3(20.0, 4.0, 0.0),
		Vector3(0.0, 4.0, -20.0), Vector3(0.0, 4.0, 20.0),
		Vector3(-64.0, 5.0, 0.0), Vector3(64.0, 5.0, 0.0),
		Vector3(0.0, 5.0, -64.0), Vector3(0.0, 5.0, 64.0),
	]
	for p in positions:
		_add_box(p, Vector3(4.5, p.y * 2.0, 4.5), pillar_mat, true)
		_add_box(Vector3(p.x, p.y * 2.0 + 0.2, p.z), Vector3(4.9, 0.4, 4.9), cap_mat, false)
		ring_points.append(Vector3(p.x + 6.0, 2.0, p.z + 6.0))

	# 2 Quake Slipgate Archways framing the north/south battle lanes
	for az in [-30.0, 30.0]:
		_add_box(Vector3(-6.0, 3.5, az), Vector3(1.8, 7.0, 1.8), cap_mat, true)
		_add_box(Vector3(6.0, 3.5, az), Vector3(1.8, 7.0, 1.8), cap_mat, true)
		_add_box(Vector3(0.0, 7.2, az), Vector3(14.0, 1.6, 2.0), cap_mat, true)

	# Real 3D supply crates for tactical cover
	var crate_scene: PackedScene = load("res://assets/models/crate.glb")
	if crate_scene:
		var crate_spots: Array[Vector3] = [
			Vector3(-9.0, 0.0, -9.0), Vector3(9.0, 0.0, -9.0),
			Vector3(-9.0, 0.0, 9.0), Vector3(9.0, 0.0, 9.0),
			Vector3(-42.0, 4.5, -36.0), Vector3(42.0, 4.5, 36.0),
		]
		for cp in crate_spots:
			var c_inst := crate_scene.instantiate()
			c_inst.position = cp + Vector3(0.0, 0.9, 0.0)
			c_inst.scale = Vector3.ONE * 1.4
			add_child(c_inst)
			var body := StaticBody3D.new()
			body.position = cp + Vector3(0.0, 0.9, 0.0)
			var col := CollisionShape3D.new()
			var shp := BoxShape3D.new()
			shp.size = Vector3(1.8, 1.8, 1.8)
			col.shape = shp
			body.add_child(col)
			add_child(body)


func _create_jump_pads() -> void:
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.16, 0.84, 0.52)
	pad_mat.emission_enabled = true
	pad_mat.emission = Color(0.16, 0.84, 0.52)
	pad_mat.emission_energy_multiplier = 2.0

	var pad_positions := [
		Vector3(-24.0, 0.15, -24.0),
		Vector3(24.0, 0.15, -24.0),
		Vector3(-24.0, 0.15, 24.0),
		Vector3(24.0, 0.15, 24.0),
	]
	for pp in pad_positions:
		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 2.2
		cyl.bottom_radius = 2.5
		cyl.height = 0.3
		mesh.mesh = cyl
		mesh.material_override = pad_mat
		mesh.position = pp
		add_child(mesh)

		var area := Area3D.new()
		area.position = pp + Vector3(0.0, 0.6, 0.0)
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 2.3
		col.shape = sph
		area.add_child(col)
		area.body_entered.connect(func(body: Node) -> void:
			if body is CharacterBody3D:
				body.velocity.y = 18.5
		)
		add_child(area)


func _create_arena_walls() -> void:
	var wall_mat := TextureUtils.make_doom_panel_material(Color(0.54, 0.56, 0.60), Color(0.24, 0.26, 0.30), Color(0.78, 0.80, 0.84))
	var half := ARENA_HALF
	_add_box(Vector3(0.0, 6.0, -half), Vector3(half * 2.0, 12.0, 2.5), wall_mat, true)
	_add_box(Vector3(0.0, 6.0, half), Vector3(half * 2.0, 12.0, 2.5), wall_mat, true)
	_add_box(Vector3(-half, 6.0, 0.0), Vector3(2.5, 12.0, half * 2.0), wall_mat, true)
	_add_box(Vector3(half, 6.0, 0.0), Vector3(2.5, 12.0, half * 2.0), wall_mat, true)
