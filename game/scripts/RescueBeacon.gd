extends Area3D
class_name RescueBeacon

signal citizen_rescued(beacon: RescueBeacon)

var rescue_progress := 0.0
const RESCUE_TIME := 2.2
var player_inside := false
var pillar: MeshInstance3D
var citizen_mesh: MeshInstance3D


func _ready() -> void:
	add_to_group("rescue_beacon")
	_build_visuals()
	_build_collision()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _build_visuals() -> void:
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.albedo_color = Color(0.2, 1.0, 0.55, 0.35)
	beacon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beacon_mat.emission_enabled = true
	beacon_mat.emission = Color(0.2, 1.0, 0.55)
	beacon_mat.emission_energy_multiplier = 2.0

	pillar = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.8
	cyl.bottom_radius = 2.8
	cyl.height = 14.0
	pillar.mesh = cyl
	pillar.material_override = beacon_mat
	pillar.position = Vector3(0.0, 7.0, 0.0)
	add_child(pillar)

	# Citizen hologram
	citizen_mesh = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 1.6
	citizen_mesh.mesh = cap
	var cit_mat := StandardMaterial3D.new()
	cit_mat.albedo_color = Color(1.0, 0.9, 0.25)
	cit_mat.emission_enabled = true
	cit_mat.emission = Color(1.0, 0.9, 0.25)
	cit_mat.emission_energy_multiplier = 2.4
	citizen_mesh.material_override = cit_mat
	citizen_mesh.position = Vector3(0.0, 1.2, 0.0)
	add_child(citizen_mesh)


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 3.5
	cyl.height = 4.0
	col.shape = cyl
	col.position = Vector3(0.0, 2.0, 0.0)
	add_child(col)


func _process(delta: float) -> void:
	citizen_mesh.rotation.y += delta * 2.2
	if player_inside:
		rescue_progress += delta
		pillar.scale = Vector3.ONE * (1.0 + sin(rescue_progress * 10.0) * 0.08)
		if rescue_progress >= RESCUE_TIME:
			rescue_progress = 0.0
			citizen_rescued.emit(self)
	else:
		rescue_progress = max(0.0, rescue_progress - delta * 0.5)
		pillar.scale = Vector3.ONE


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") or body.is_in_group("vehicle"):
		player_inside = true


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player") or body.is_in_group("vehicle"):
		player_inside = false
