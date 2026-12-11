extends Area3D
class_name EMPProjectile

enum ProjKind { BULLET, PELLET, ROCKET, ENEMY_PLASMA }

var velocity: Vector3 = Vector3.ZERO
var damage: float = 24.0
var lifetime: float = 1.6
var is_enemy: bool = false
var is_rocket: bool = false
var kind: ProjKind = ProjKind.BULLET


func _ready() -> void:
	if is_rocket:
		kind = ProjKind.ROCKET
	elif is_enemy:
		kind = ProjKind.ENEMY_PLASMA

	if kind == ProjKind.ROCKET:
		var g_scene: PackedScene = load("res://assets/models/grenade.glb")
		if g_scene:
			var g_inst := g_scene.instantiate()
			g_inst.scale = Vector3.ONE * 1.6
			add_child(g_inst)
	elif kind == ProjKind.BULLET or kind == ProjKind.PELLET:
		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.035 if kind == ProjKind.PELLET else 0.045
		cyl.bottom_radius = cyl.top_radius
		cyl.height = 0.35 if kind == ProjKind.PELLET else 0.65
		mesh.mesh = cyl
		mesh.rotation.x = PI * 0.5

		var mat := StandardMaterial3D.new()
		var bcol := Color(1.0, 0.78, 0.22) if kind == ProjKind.BULLET else Color(1.0, 0.52, 0.18)
		mat.albedo_color = bcol
		mat.metallic = 0.6
		mat.emission_enabled = true
		mat.emission = bcol
		mat.emission_energy_multiplier = 2.8
		mesh.material_override = mat
		add_child(mesh)
	else:
		var mesh := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.24
		sphere.height = 0.48
		mesh.mesh = sphere

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.22, 0.35)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.22, 0.35)
		mat.emission_energy_multiplier = 3.2
		mesh.material_override = mat
		add_child(mesh)

	if velocity.length() > 0.1:
		look_at(global_position + velocity.normalized(), Vector3.UP)

	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.45 if kind == ProjKind.ROCKET else 0.28
	shape.shape = s
	add_child(shape)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _spawn_impact_sparks(pos: Vector3, spark_col: Color) -> void:
	var spark := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.18
	sph.height = 0.36
	spark.mesh = sph
	var smat := StandardMaterial3D.new()
	smat.albedo_color = spark_col
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = spark_col
	smat.emission_energy_multiplier = 3.2
	spark.material_override = smat
	get_tree().current_scene.add_child(spark)
	spark.global_position = pos
	var tw := spark.create_tween()
	tw.tween_property(spark, "scale", Vector3.ONE * 2.4, 0.12)
	tw.parallel().tween_property(smat, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(spark.queue_free)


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
	if kind == ProjKind.ENEMY_PLASMA:
		if body.has_method("take_damage") and (body.is_in_group("player") or body.is_in_group("vehicle")):
			body.take_damage(damage)
			_spawn_impact_sparks(global_position, Color(1.0, 0.25, 0.35))
			queue_free()
		elif body is StaticBody3D:
			_spawn_impact_sparks(global_position, Color(1.0, 0.4, 0.25))
			queue_free()
	elif kind == ProjKind.ROCKET:
		if body.is_in_group("squad_unit") or body is StaticBody3D:
			_explode_rocket()
			queue_free()
	else:
		if body.is_in_group("squad_unit") and body.has_method("take_damage"):
			body.take_damage(damage)
			_spawn_impact_sparks(global_position, Color(1.0, 0.85, 0.25))
			queue_free()
		elif body is StaticBody3D:
			_spawn_impact_sparks(global_position, Color(1.0, 0.72, 0.2))
			queue_free()
