extends CharacterBody3D
class_name SquadUnit

signal unit_destroyed(unit: SquadUnit)

enum Role { SCRIPTED, INTERCEPT, FLANK, GUARD_RING, SWARM }

var role: Role = Role.SCRIPTED
var hp := 75.0
var move_speed := 9.2
var fire_timer := 1.4
var target_pos: Vector3 = Vector3.ZERO
var target_vel: Vector3 = Vector3.ZERO
var ring_pos: Vector3 = Vector3.ZERO
var flank_side := 1.0

var core_mat: StandardMaterial3D
var role_label: Label3D


func _ready() -> void:
	add_to_group("squad_unit")
	flank_side = 1.0 if (get_instance_id() % 2 == 0) else -1.0
	_build_visuals()
	_build_collision()
	set_role(role)


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.6
	cap.height = 1.85
	col.shape = cap
	col.position = Vector3(0.0, 0.95, 0.0)
	add_child(col)


func _build_visuals() -> void:
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.24, 0.28, 0.34)
	hull_mat.roughness = 0.35
	hull_mat.metallic = 0.45

	core_mat = StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.95, 0.35, 0.2)
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.95, 0.35, 0.2)
	core_mat.emission_energy_multiplier = 1.8

	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.5
	cap.height = 1.65
	body.mesh = cap
	body.material_override = hull_mat
	body.position = Vector3(0.0, 0.95, 0.0)
	add_child(body)

	var visor := MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(0.75, 0.24, 0.22)
	visor.mesh = v_box
	visor.material_override = core_mat
	visor.position = Vector3(0.0, 1.42, -0.44)
	add_child(visor)

	role_label = Label3D.new()
	role_label.position = Vector3(0.0, 2.35, 0.0)
	role_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	role_label.font_size = 36
	role_label.outline_size = 6
	role_label.text = "SCRIPTED"
	add_child(role_label)


func set_role(new_role: Role) -> void:
	role = new_role
	var col := Color(0.85, 0.42, 0.25)
	var tag := "SCRIPTED"
	match role:
		Role.SCRIPTED:
			col = Color(0.85, 0.42, 0.25)
			tag = "SCRIPTED"
			move_speed = 8.0
		Role.INTERCEPT:
			col = Color(0.92, 0.18, 0.52)
			tag = "INTERCEPT"
			move_speed = 11.8
		Role.FLANK:
			col = Color(0.95, 0.62, 0.12)
			tag = "FLANK"
			move_speed = 11.0
		Role.GUARD_RING:
			col = Color(0.58, 0.26, 0.92)
			tag = "GUARD"
			move_speed = 10.5
		Role.SWARM:
			col = Color(0.95, 0.18, 0.18)
			tag = "SWARM"
			move_speed = 12.2

	if core_mat:
		core_mat.albedo_color = col
		core_mat.emission = col
	if role_label:
		role_label.text = tag
		role_label.modulate = col


func get_role_color() -> Color:
	return core_mat.albedo_color if core_mat else Color.RED


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0.0

	var goal := target_pos
	match role:
		Role.INTERCEPT:
			goal = target_pos + target_vel * 1.4
		Role.FLANK:
			var to_player := target_pos - global_position
			to_player.y = 0.0
			var perp := Vector3(-to_player.z, 0.0, to_player.x).normalized() * flank_side
			goal = target_pos + perp * 9.5
		Role.GUARD_RING:
			if ring_pos.length() > 0.1:
				goal = ring_pos + Vector3(flank_side * 3.5, 0.0, 3.5)
		Role.SWARM, Role.SCRIPTED:
			goal = target_pos

	var dir := goal - global_position
	dir.y = 0.0
	if dir.length() > 2.2:
		dir = dir.normalized()
		velocity.x = lerpf(velocity.x, dir.x * move_speed, delta * 5.0)
		velocity.z = lerpf(velocity.z, dir.z * move_speed, delta * 5.0)
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * 8.0)
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 6.0)

	move_and_slide()

	fire_timer -= delta
	if fire_timer <= 0.0 and global_position.distance_to(target_pos) < 28.0:
		fire_timer = 1.45 if role != Role.SWARM else 0.95
		_fire_at_player()


func _fire_at_player() -> void:
	var proj := EMPProjectile.new()
	proj.is_enemy = true
	proj.damage = 8.0
	var aim := ((target_pos + Vector3(0.0, 1.0, 0.0)) - (global_position + Vector3(0.0, 1.3, 0.0))).normalized()
	proj.global_position = global_position + Vector3(0.0, 1.3, 0.0) + aim * 1.0
	proj.velocity = aim * 24.0
	get_tree().current_scene.add_child(proj)


func take_damage(amount: float) -> void:
	hp -= amount
	if hp <= 0.0:
		unit_destroyed.emit(self)
		queue_free()
