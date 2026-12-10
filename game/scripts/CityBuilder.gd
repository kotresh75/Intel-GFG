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
	var stone_floor := TextureUtils.make_noise_material(
		Color(0.68, 0.66, 0.60),
		Color(0.80, 0.78, 0.72),
		0.16,
		0.1,
		0.86
	)
	_add_box(Vector3(0.0, -0.5, 0.0), Vector3(ARENA_HALF * 2.1, 1.0, ARENA_HALF * 2.1), stone_floor, true)

	# Central Quake-style sunken/marked battle ring
	var steel_mat := TextureUtils.make_noise_material(Color(0.38, 0.42, 0.46), Color(0.50, 0.54, 0.58), 0.25, 0.14, 0.55, 0.25)
	_add_box(Vector3(0.0, 0.04, 0.0), Vector3(26.0, 0.08, 26.0), steel_mat, true)
	ring_points.append(Vector3(0.0, 2.0, 0.0))


func _create_fortress_platforms_and_ramps() -> void:
	var stone_mat := TextureUtils.make_noise_material(Color(0.74, 0.70, 0.62), Color(0.86, 0.82, 0.74), 0.2, 0.1, 0.78)
	var trim_mat := TextureUtils.make_noise_material(Color(0.28, 0.34, 0.38), Color(0.38, 0.44, 0.48), 0.3, 0.14, 0.5, 0.3)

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
	var pillar_mat := TextureUtils.make_facade_material(Color(0.76, 0.74, 0.68), Color(0.24, 0.30, 0.34))
	var positions := [
		Vector3(-20.0, 4.0, 0.0), Vector3(20.0, 4.0, 0.0),
		Vector3(0.0, 4.0, -20.0), Vector3(0.0, 4.0, 20.0),
		Vector3(-64.0, 5.0, 0.0), Vector3(64.0, 5.0, 0.0),
		Vector3(0.0, 5.0, -64.0), Vector3(0.0, 5.0, 64.0),
	]
	for p in positions:
		_add_box(p, Vector3(4.5, p.y * 2.0, 4.5), pillar_mat, true)
		ring_points.append(Vector3(p.x + 6.0, 2.0, p.z + 6.0))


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
	var wall_mat := TextureUtils.make_facade_material(Color(0.56, 0.58, 0.60), Color(0.28, 0.34, 0.38))
	var half := ARENA_HALF
	_add_box(Vector3(0.0, 6.0, -half), Vector3(half * 2.0, 12.0, 2.5), wall_mat, true)
	_add_box(Vector3(0.0, 6.0, half), Vector3(half * 2.0, 12.0, 2.5), wall_mat, true)
	_add_box(Vector3(-half, 6.0, 0.0), Vector3(2.5, 12.0, half * 2.0), wall_mat, true)
	_add_box(Vector3(half, 6.0, 0.0), Vector3(2.5, 12.0, half * 2.0), wall_mat, true)
