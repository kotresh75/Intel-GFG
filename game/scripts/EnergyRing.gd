extends Area3D
class_name EnergyRing

signal energy_collected(ring: EnergyRing)

var torus_mesh: MeshInstance3D
var core_mesh: MeshInstance3D


func _ready() -> void:
	add_to_group("energy_ring")
	_build_visuals()
	_build_collision()
	body_entered.connect(_on_body_entered)


func _build_visuals() -> void:
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.98, 0.78, 0.2)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.98, 0.78, 0.2)
	ring_mat.emission_energy_multiplier = 1.4

	torus_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.7
	torus.outer_radius = 2.2
	torus_mesh.mesh = torus
	torus_mesh.material_override = ring_mat
	torus_mesh.rotation.x = PI * 0.5
	add_child(torus_mesh)

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.18, 0.82, 0.52, 0.45)
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.18, 0.82, 0.52)
	core_mat.emission_energy_multiplier = 1.2

	core_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.65
	sphere.height = 1.3
	core_mesh.mesh = sphere
	core_mesh.material_override = core_mat
	add_child(core_mesh)


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.6
	col.shape = sphere
	add_child(col)


func _process(delta: float) -> void:
	torus_mesh.rotation.z += delta * 1.4
	core_mesh.position.y = sin(Time.get_ticks_msec() * 0.004) * 0.25


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") or body.is_in_group("vehicle"):
		energy_collected.emit(self)
