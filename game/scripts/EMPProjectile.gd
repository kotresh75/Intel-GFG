extends Area3D
class_name EMPProjectile

var velocity: Vector3 = Vector3.ZERO
var damage: float = 35.0
var lifetime: float = 1.6
var is_enemy: bool = false
var is_rocket: bool = false


func _ready() -> void:
	if is_rocket:
		var g_scene: PackedScene = load("res://assets/models/grenade.glb")
		if g_scene:
			var g_inst := g_scene.instantiate()
			g_inst.scale = Vector3.ONE * 1.6
			add_child(g_inst)
	else:
		var mesh := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.26 if is_enemy else 0.20
		sphere.height = sphere.radius * 2.0
		mesh.mesh = sphere

		var mat := StandardMaterial3D.new()
		var col := Color(1.0, 0.22, 0.35) if is_enemy else Color(0.15, 0.95, 1.0)
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 3.4
		mesh.material_override = mat
		add_child(mesh)

	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.45 if is_rocket else 0.35
	shape.shape = s
	add_child(shape)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _explode_rocket() -> void:
	SoundFX.play(get_tree().current_scene, "explosion", -5.0)
	var origin := global_position
	for u in get_tree().get_nodes_in_group("squad_unit"):
		if is_instance_valid(u) and u.has_method("take_damage"):
			var d := origin.distance_to(u.global_position)
			if d <= 8.0:
				var falloff := clampf(1.0 - (d / 8.0) * 0.6, 0.35, 1.0)
				u.take_damage(damage * falloff)

	# Quake-style rocket jump knockback if player is near blast
	for p in get_tree().get_nodes_in_group("player"):
		if p is CharacterBody3D:
			var d_p := origin.distance_to(p.global_position)
			if d_p <= 6.5:
				var push_dir: Vector3 = (p.global_position + Vector3(0.0, 1.0, 0.0) - origin).normalized()
				var strength := (1.0 - d_p / 6.5) * 16.0
				p.velocity += push_dir * strength
				p.velocity.y = maxf(p.velocity.y, 12.5)

	# Visual explosion sphere
	var blast := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 2.4
	sph.height = 4.8
	blast.mesh = sph
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.55, 0.15, 0.65)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.5, 0.1)
	bmat.emission_energy_multiplier = 3.0
	blast.material_override = bmat
	get_tree().current_scene.add_child(blast)
	blast.global_position = origin
	var tw := blast.create_tween()
	tw.tween_property(blast, "scale", Vector3.ONE * 2.2, 0.18)
	tw.parallel().tween_property(bmat, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(blast.queue_free)


func _on_body_entered(body: Node) -> void:
	if is_enemy:
		if body.has_method("take_damage") and (body.is_in_group("player") or body.is_in_group("vehicle")):
			body.take_damage(damage)
			queue_free()
		elif body is StaticBody3D:
			queue_free()
	elif is_rocket:
		if body.is_in_group("squad_unit") or body is StaticBody3D:
			_explode_rocket()
			queue_free()
	else:
		if body.is_in_group("squad_unit") and body.has_method("take_damage"):
			body.take_damage(damage)
			queue_free()
		elif body is StaticBody3D:
			queue_free()
