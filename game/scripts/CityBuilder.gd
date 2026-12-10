extends Node3D
class_name CityBuilder

const WORLD_HALF := 110.0
const BLOCK_STEP := 28.0

var ring_points: Array[Vector3] = []


func build_city() -> void:
	_create_ground_and_paths()
	_create_blocks_and_trees()
	_create_perimeter_fence()


func _make_mat(albedo: Color, roughness: float = 0.75, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, with_collision: bool = true) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	parent.add_child(mesh_inst)

	if with_collision:
		var body := StaticBody3D.new()
		body.position = pos
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
	return mesh_inst


func _add_tree(pos: Vector3, trunk_mat: Material, leaf_mat: Material, scale_f: float = 1.0) -> void:
	var trunk := MeshInstance3D.new()
	var t_cyl := CylinderMesh.new()
	t_cyl.top_radius = 0.22 * scale_f
	t_cyl.bottom_radius = 0.36 * scale_f
	t_cyl.height = 2.8 * scale_f
	trunk.mesh = t_cyl
	trunk.material_override = trunk_mat
	trunk.position = pos + Vector3(0.0, 1.4 * scale_f, 0.0)
	add_child(trunk)

	for offset_y in [3.2, 4.3]:
		var canopy := MeshInstance3D.new()
		var c_sphere := SphereMesh.new()
		var rad := (1.9 if offset_y < 3.8 else 1.35) * scale_f
		c_sphere.radius = rad
		c_sphere.height = rad * 1.7
		canopy.mesh = c_sphere
		canopy.material_override = leaf_mat
		canopy.position = pos + Vector3(0.0, offset_y * scale_f, 0.0)
		add_child(canopy)


func _create_ground_and_paths() -> void:
	var grass_mat := TextureUtils.make_noise_material(
		Color(0.30, 0.60, 0.28),
		Color(0.46, 0.74, 0.36),
		0.12,
		0.09,
		0.92
	)
	_add_box(self, Vector3(0.0, -0.5, 0.0), Vector3(WORLD_HALF * 2.2, 1.0, WORLD_HALF * 2.2), grass_mat, true)

	var road_mat := TextureUtils.make_noise_material(
		Color(0.78, 0.76, 0.70),
		Color(0.89, 0.87, 0.81),
		0.25,
		0.14,
		0.84
	)
	for i in range(-3, 4):
		var offset := float(i) * BLOCK_STEP
		_add_box(self, Vector3(offset, 0.02, 0.0), Vector3(6.5, 0.04, WORLD_HALF * 1.95), road_mat, false)
		_add_box(self, Vector3(0.0, 0.02, offset), Vector3(WORLD_HALF * 1.95, 0.04, 6.5), road_mat, false)


func _create_blocks_and_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	var facade_mats := [
		TextureUtils.make_facade_material(Color(0.94, 0.92, 0.87), Color(0.54, 0.78, 0.90)),
		TextureUtils.make_facade_material(Color(0.88, 0.83, 0.74), Color(0.48, 0.74, 0.86)),
		TextureUtils.make_facade_material(Color(0.84, 0.89, 0.86), Color(0.50, 0.78, 0.84)),
	]
	var roof_mat := TextureUtils.make_noise_material(Color(0.26, 0.56, 0.34), Color(0.36, 0.68, 0.40), 0.2, 0.1, 0.8)
	var plaza_mat := TextureUtils.make_noise_material(Color(0.86, 0.84, 0.78), Color(0.94, 0.92, 0.87), 0.3, 0.12, 0.78)
	var trunk_mat := TextureUtils.make_noise_material(Color(0.38, 0.24, 0.14), Color(0.52, 0.35, 0.22), 0.4, 0.15, 0.92)
	var leaf_mat := TextureUtils.make_noise_material(Color(0.18, 0.48, 0.22), Color(0.34, 0.66, 0.28), 0.3, 0.12, 0.85)

	for gx in range(-3, 3):
		for gz in range(-3, 3):
			var cx := (float(gx) + 0.5) * BLOCK_STEP
			var cz := (float(gz) + 0.5) * BLOCK_STEP

			if abs(cx) < 20.0 and abs(cz) < 20.0:
				_add_box(self, Vector3(cx, 0.06, cz), Vector3(16.0, 0.12, 16.0), plaza_mat, true)
				ring_points.append(Vector3(cx, 1.8, cz))
				continue

			if (gx + gz) % 3 == 0:
				_add_box(self, Vector3(cx, 0.05, cz), Vector3(14.0, 0.1, 14.0), plaza_mat, true)
				ring_points.append(Vector3(cx, 2.2, cz))
				_add_tree(Vector3(cx - 7.5, 0.0, cz - 7.5), trunk_mat, leaf_mat, 1.15)
				_add_tree(Vector3(cx + 7.5, 0.0, cz + 7.5), trunk_mat, leaf_mat, 1.05)
				_add_tree(Vector3(cx - 7.5, 0.0, cz + 7.5), trunk_mat, leaf_mat, 0.95)
				continue

			var h := rng.randf_range(9.0, 24.0)
			var w := rng.randf_range(10.5, 14.0)
			var d := rng.randf_range(10.5, 14.0)
			var bldg_mat: Material = facade_mats[abs(gx + gz) % facade_mats.size()]
			_add_box(self, Vector3(cx, h * 0.5, cz), Vector3(w, h, d), bldg_mat, true)

			_add_box(self, Vector3(cx, h + 0.2, cz), Vector3(w - 0.6, 0.4, d - 0.6), roof_mat, false)
			_add_tree(Vector3(cx + w * 0.5 + 2.5, 0.0, cz), trunk_mat, leaf_mat, 0.95)
			ring_points.append(Vector3(cx, h + 2.5, cz))


func _create_perimeter_fence() -> void:
	var stone_mat := TextureUtils.make_noise_material(Color(0.70, 0.68, 0.62), Color(0.82, 0.80, 0.74), 0.25, 0.12, 0.85)
	var half := WORLD_HALF
	_add_box(self, Vector3(0.0, 2.0, -half), Vector3(half * 2.0, 4.0, 1.5), stone_mat, true)
	_add_box(self, Vector3(0.0, 2.0, half), Vector3(half * 2.0, 4.0, 1.5), stone_mat, true)
	_add_box(self, Vector3(-half, 2.0, 0.0), Vector3(1.5, 4.0, half * 2.0), stone_mat, true)
	_add_box(self, Vector3(half, 2.0, 0.0), Vector3(1.5, 4.0, half * 2.0), stone_mat, true)
