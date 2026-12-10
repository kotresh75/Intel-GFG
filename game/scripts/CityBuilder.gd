extends Node3D
class_name CityBuilder

const CITY_HALF := 110.0
const BLOCK_STEP := 28.0

var spawn_points: Array[Vector3] = []
var beacon_points: Array[Vector3] = []


func build_city() -> void:
	_create_ground_and_roads()
	_create_blocks()
	_create_perimeter_wall()


func _make_mat(albedo: Color, emission: Color = Color.BLACK, emission_energy: float = 0.0, roughness: float = 0.7) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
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


func _create_ground_and_roads() -> void:
	var asphalt := _make_mat(Color(0.07, 0.08, 0.12), Color.BLACK, 0.0, 0.85)
	_add_box(self, Vector3(0.0, -0.5, 0.0), Vector3(CITY_HALF * 2.2, 1.0, CITY_HALF * 2.2), asphalt, true)

	var lane_mat := _make_mat(Color(0.1, 0.85, 1.0), Color(0.1, 0.85, 1.0), 1.4, 0.4)
	for i in range(-3, 4):
		var offset := float(i) * BLOCK_STEP
		_add_box(self, Vector3(offset, 0.02, 0.0), Vector3(0.25, 0.04, CITY_HALF * 1.9), lane_mat, false)
		_add_box(self, Vector3(0.0, 0.02, offset), Vector3(CITY_HALF * 1.9, 0.04, 0.25), lane_mat, false)


func _create_blocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	var bldg_mat := _make_mat(Color(0.11, 0.13, 0.2), Color.BLACK, 0.0, 0.5)
	var plaza_mat := _make_mat(Color(0.13, 0.16, 0.22), Color.BLACK, 0.0, 0.75)
	var neon_colors := [
		Color(0.0, 0.9, 1.0),
		Color(1.0, 0.25, 0.65),
		Color(0.35, 1.0, 0.55),
		Color(1.0, 0.72, 0.15),
	]

	for gx in range(-3, 3):
		for gz in range(-3, 3):
			var cx := (float(gx) + 0.5) * BLOCK_STEP
			var cz := (float(gz) + 0.5) * BLOCK_STEP

			# Keep central plaza open for player & vehicle spawn
			if abs(cx) < 20.0 and abs(cz) < 20.0:
				_add_box(self, Vector3(cx, 0.08, cz), Vector3(16.0, 0.16, 16.0), plaza_mat, true)
				beacon_points.append(Vector3(cx, 0.2, cz))
				continue

			# Leave some blocks as open parks / rescue plazas
			if (gx + gz) % 3 == 0:
				_add_box(self, Vector3(cx, 0.08, cz), Vector3(16.0, 0.16, 16.0), plaza_mat, true)
				beacon_points.append(Vector3(cx, 0.2, cz))
				spawn_points.append(Vector3(cx + 8.0, 1.0, cz + 8.0))
				continue

			var h := rng.randf_range(10.0, 28.0)
			var w := rng.randf_range(11.0, 15.0)
			var d := rng.randf_range(11.0, 15.0)
			_add_box(self, Vector3(cx, h * 0.5, cz), Vector3(w, h, d), bldg_mat, true)

			var accent: Color = neon_colors[abs(gx * 7 + gz * 13) % neon_colors.size()]
			var strip_mat := _make_mat(accent, accent, 2.2, 0.2)
			# Roof neon rim
			_add_box(self, Vector3(cx, h + 0.2, cz), Vector3(w + 0.3, 0.35, d + 0.3), strip_mat, false)
			# Mid-level neon band
			_add_box(self, Vector3(cx, h * 0.55, cz), Vector3(w + 0.25, 0.4, d + 0.25), strip_mat, false)

			# Street-level spawn points along avenues
			spawn_points.append(Vector3(cx + BLOCK_STEP * 0.5, 1.0, cz))


func _create_perimeter_wall() -> void:
	var wall_mat := _make_mat(Color(0.06, 0.18, 0.28), Color(0.0, 0.65, 1.0), 0.9, 0.3)
	var half := CITY_HALF
	_add_box(self, Vector3(0.0, 3.0, -half), Vector3(half * 2.0, 6.0, 1.5), wall_mat, true)
	_add_box(self, Vector3(0.0, 3.0, half), Vector3(half * 2.0, 6.0, 1.5), wall_mat, true)
	_add_box(self, Vector3(-half, 3.0, 0.0), Vector3(1.5, 6.0, half * 2.0), wall_mat, true)
	_add_box(self, Vector3(half, 3.0, 0.0), Vector3(1.5, 6.0, half * 2.0), wall_mat, true)
