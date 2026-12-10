extends CharacterBody3D
class_name RogueBot

signal bot_destroyed(bot: RogueBot)

enum Role { SCRIPTED, INTERCEPT, FLANK, AMBUSH_BEACON, SWARM }

var role: Role = Role.SCRIPTED
var hp := 70.0
var move_speed := 9.2
var fire_timer := 1.5
var target_pos: Vector3 = Vector3.ZERO
var target_vel: Vector3 = Vector3.ZERO
var beacon_pos: Vector3 = Vector3.ZERO
var flank_side := 1.0

var body_mesh: MeshInstance3D
var visor_mesh: MeshInstance3D
var visor_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("rogue_bot")
	flank_side = 1.0 if (get_instance_id() % 2 == 0) else -1.0
	_build_visuals()
	_build_collision()


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.65
	cap.height = 1.9
	col.shape = cap
	col.position = Vector3(0.0, 1.0, 0.0)
	add_child(col)


func _build_visuals() -> void:
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.16, 0.1, 0.16)
	hull_mat.roughness = 0.35

	visor_mat = StandardMaterial3D.new()
	visor_mat.albedo_color = Color(1.0, 0.2, 0.25)
	visor_mat.emission_enabled = true
	visor_mat.emission = Color(1.0, 0.2, 0.25)
	visor_mat.emission_energy_multiplier = 2.8

	body_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.1, 1.6, 1.1)
	body_mesh.mesh = box
	body_mesh.material_override = hull_mat
	body_mesh.position = Vector3(0.0, 1.0, 0.0)
	add_child(body_mesh)

	visor_mesh = MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(0.95, 0.28, 0.2)
	visor_mesh.mesh = v_box
	visor_mesh.material_override = visor_mat
	visor_mesh.position = Vector3(0.0, 1.35, -0.52)
	add_child(visor_mesh)


func set_role(new_role: Role) -> void:
	role = new_role
	var col := Color(0.75, 0.75, 0.75)
	match role:
		Role.SCRIPTED:
			col = Color(0.85, 0.35, 0.2)
			move_speed = 8.2
		Role.INTERCEPT:
			col = Color(1.0, 0.15, 0.45) # Magenta-Red
			move_speed = 11.8
		Role.FLANK:
			col = Color(1.0, 0.65, 0.1) # Amber
			move_speed = 11.0
		Role.AMBUSH_BEACON:
			col = Color(0.75, 0.2, 1.0) # Purple
			move_speed = 10.5
		Role.SWARM:
			col = Color(1.0, 0.1, 0.1) # Crimson
			move_speed = 12.2
	if visor_mat:
		visor_mat.albedo_color = col
		visor_mat.emission = col


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0

	var goal := target_pos
	match role:
		Role.INTERCEPT:
			# Predict player's ahead position using velocity vector
			goal = target_pos + target_vel * 1.4
		Role.FLANK:
			var to_player := (target_pos - global_position)
			to_player.y = 0.0
			var perp := Vector3(-to_player.z, 0.0, to_player.x).normalized() * flank_side
			goal = target_pos + perp * 9.0
		Role.AMBUSH_BEACON:
			if beacon_pos.length() > 0.1:
				goal = beacon_pos + Vector3(flank_side * 3.5, 0.0, 3.5)
		Role.SWARM, Role.SCRIPTED:
			goal = target_pos

	var dir := goal - global_position
	dir.y = 0.0
	var dist := dir.length()
	if dist > 2.0:
		dir = dir.normalized()
		velocity.x = lerpf(velocity.x, dir.x * move_speed, delta * 5.0)
		velocity.z = lerpf(velocity.z, dir.z * move_speed, delta * 5.0)
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * 8.0)
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 6.0)

	move_and_slide()

	fire_timer -= delta
	var dist_to_player := global_position.distance_to(target_pos)
	if fire_timer <= 0.0 and dist_to_player < 28.0:
		fire_timer = 1.4 if role != Role.SWARM else 0.95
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
		bot_destroyed.emit(self)
		queue_free()
