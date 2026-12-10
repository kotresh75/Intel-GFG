extends Area3D
class_name EMPProjectile

var velocity: Vector3 = Vector3.ZERO
var damage: float = 35.0
var lifetime: float = 1.6
var is_enemy: bool = false


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22 if not is_enemy else 0.26
	sphere.height = sphere.radius * 2.0
	mesh.mesh = sphere

	var mat := StandardMaterial3D.new()
	var col := Color(0.15, 0.95, 1.0) if not is_enemy else Color(1.0, 0.22, 0.35)
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.2
	mesh.material_override = mat
	add_child(mesh)

	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.35
	shape.shape = s
	add_child(shape)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if is_enemy:
		if body.has_method("take_damage") and (body.is_in_group("player") or body.is_in_group("vehicle")):
			body.take_damage(damage)
			queue_free()
		elif body is StaticBody3D:
			queue_free()
	else:
		if body.is_in_group("squad_unit") and body.has_method("take_damage"):
			body.take_damage(damage)
			queue_free()
		elif body is StaticBody3D:
			queue_free()
