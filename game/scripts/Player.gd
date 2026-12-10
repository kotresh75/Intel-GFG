extends CharacterBody3D
class_name PlayerHero

signal hp_changed(hp: float, max_hp: float)
signal pulse_triggered(pos: Vector3)
signal vehicle_toggle_requested()

const WALK_SPEED := 10.5
const SPRINT_SPEED := 16.5
const JUMP_VELOCITY := 9.5
const JETPACK_THRUST := 24.0
const GRAVITY := 22.0

var max_hp := 100.0
var hp := 100.0
var jetpack_fuel := 100.0
var is_using_jetpack := false
var in_vehicle := false

var fire_cooldown := 0.0
var pulse_cooldown := 0.0
var shots_fired_recent := 0.0
var jetpack_time_recent := 0.0
var yaw := 0.0
var pitch := -0.28

var visual_root: Node3D
var camera_pivot: Node3D
var camera: Camera3D
var thruster_flame: MeshInstance3D
var pulse_ring: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var propeller: Node3D
var anim_phase := 0.0


func _ready() -> void:
	add_to_group("player")
	_build_visuals()
	_build_collision()
	_build_camera()


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0.0, 0.9, 0.0)
	add_child(col)


func _build_visuals() -> void:
	visual_root = Node3D.new()
	add_child(visual_root)

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.98, 0.80, 0.66)
	skin_mat.roughness = 0.6

	var hoodie_mat := StandardMaterial3D.new()
	hoodie_mat.albedo_color = Color(0.14, 0.68, 0.58)
	hoodie_mat.roughness = 0.55

	var pants_mat := StandardMaterial3D.new()
	pants_mat.albedo_color = Color(0.22, 0.34, 0.54)
	pants_mat.roughness = 0.7

	var shoe_mat := StandardMaterial3D.new()
	shoe_mat.albedo_color = Color(0.95, 0.36, 0.22)

	var white_mat := StandardMaterial3D.new()
	white_mat.albedo_color = Color(1.0, 1.0, 1.0)

	var black_mat := StandardMaterial3D.new()
	black_mat.albedo_color = Color(0.06, 0.06, 0.08)

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.98, 0.76, 0.16)

	# Torso (hoodie)
	var torso := MeshInstance3D.new()
	var t_cap := CapsuleMesh.new()
	t_cap.radius = 0.34
	t_cap.height = 0.9
	torso.mesh = t_cap
	torso.material_override = hoodie_mat
	torso.position = Vector3(0.0, 1.05, 0.0)
	visual_root.add_child(torso)

	# Big cartoon head
	var head := MeshInstance3D.new()
	var h_sph := SphereMesh.new()
	h_sph.radius = 0.34
	h_sph.height = 0.68
	head.mesh = h_sph
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.82, 0.0)
	visual_root.add_child(head)

	# Googly eyes (slightly asymmetrical for comedy)
	for eye_cfg in [[-0.13, 0.11, 0.02], [0.13, 0.09, -0.02]]:
		var eye := MeshInstance3D.new()
		var e_sph := SphereMesh.new()
		e_sph.radius = eye_cfg[1]
		e_sph.height = eye_cfg[1] * 2.0
		eye.mesh = e_sph
		eye.material_override = white_mat
		eye.position = Vector3(eye_cfg[0], 1.88, -0.28)
		visual_root.add_child(eye)

		var pupil := MeshInstance3D.new()
		var p_sph := SphereMesh.new()
		p_sph.radius = 0.045
		p_sph.height = 0.09
		pupil.mesh = p_sph
		pupil.material_override = black_mat
		pupil.position = Vector3(eye_cfg[0] + eye_cfg[2], 1.88, -0.37)
		visual_root.add_child(pupil)

	# Round clown/cartoon nose + big smile
	var nose := MeshInstance3D.new()
	var n_sph := SphereMesh.new()
	n_sph.radius = 0.065
	n_sph.height = 0.13
	nose.mesh = n_sph
	nose.material_override = shoe_mat
	nose.position = Vector3(0.0, 1.80, -0.36)
	visual_root.add_child(nose)

	var smile := MeshInstance3D.new()
	var sm_box := BoxMesh.new()
	sm_box.size = Vector3(0.22, 0.05, 0.06)
	smile.mesh = sm_box
	smile.material_override = white_mat
	smile.position = Vector3(0.0, 1.68, -0.32)
	visual_root.add_child(smile)

	# Propeller beanie cap
	var cap := MeshInstance3D.new()
	var c_sph := SphereMesh.new()
	c_sph.radius = 0.35
	c_sph.height = 0.32
	cap.mesh = c_sph
	cap.material_override = cap_mat
	cap.position = Vector3(0.0, 2.08, 0.0)
	visual_root.add_child(cap)

	propeller = Node3D.new()
	propeller.position = Vector3(0.0, 2.26, 0.0)
	visual_root.add_child(propeller)
	var blade := MeshInstance3D.new()
	var bl_box := BoxMesh.new()
	bl_box.size = Vector3(0.55, 0.03, 0.09)
	blade.mesh = bl_box
	blade.material_override = shoe_mat
	propeller.add_child(blade)

	# Articulated Arms & Legs
	left_arm = _make_limb(Vector3(-0.44, 1.38, 0.0), Vector3(0.18, 0.58, 0.18), hoodie_mat, skin_mat, true)
	right_arm = _make_limb(Vector3(0.44, 1.38, 0.0), Vector3(0.18, 0.58, 0.18), hoodie_mat, skin_mat, true)
	left_leg = _make_limb(Vector3(-0.18, 0.65, 0.0), Vector3(0.22, 0.62, 0.22), pants_mat, shoe_mat, false)
	right_leg = _make_limb(Vector3(0.18, 0.65, 0.0), Vector3(0.22, 0.62, 0.22), pants_mat, shoe_mat, false)

	# Jetpack backpack
	var pack := MeshInstance3D.new()
	var p_box := BoxMesh.new()
	p_box.size = Vector3(0.48, 0.56, 0.26)
	pack.mesh = p_box
	pack.material_override = cap_mat
	pack.position = Vector3(0.0, 1.12, 0.34)
	visual_root.add_child(pack)

	thruster_flame = MeshInstance3D.new()
	var f_cone := CylinderMesh.new()
	f_cone.top_radius = 0.18
	f_cone.bottom_radius = 0.02
	f_cone.height = 0.75
	thruster_flame.mesh = f_cone
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(0.2, 0.85, 1.0)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(0.2, 0.85, 1.0)
	flame_mat.emission_energy_multiplier = 2.8
	thruster_flame.material_override = flame_mat
	thruster_flame.position = Vector3(0.0, 0.45, 0.35)
	thruster_flame.visible = false
	visual_root.add_child(thruster_flame)


func _make_limb(pivot_pos: Vector3, size: Vector3, top_mat: Material, tip_mat: Material, is_arm: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	visual_root.add_child(pivot)

	var limb := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	limb.mesh = box
	limb.material_override = top_mat
	limb.position = Vector3(0.0, -size.y * 0.45, 0.0)
	pivot.add_child(limb)

	var tip := MeshInstance3D.new()
	var t_box := BoxMesh.new()
	t_box.size = Vector3(size.x * 1.1, 0.16, size.z * (1.1 if is_arm else 1.5))
	tip.mesh = t_box
	tip.material_override = tip_mat
	tip.position = Vector3(0.0, -size.y * 0.9, 0.0 if is_arm else -0.05)
	pivot.add_child(tip)
	return pivot


func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0.0, 1.7, 0.0)
	add_child(camera_pivot)

	var spring := SpringArm3D.new()
	spring.spring_length = 7.5
	spring.collision_mask = 1
	camera_pivot.add_child(spring)

	camera = Camera3D.new()
	camera.current = true
	camera.far = 260.0
	spring.add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.003
		pitch = clamp(pitch - event.relative.y * 0.0025, -0.85, 0.35)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	fire_cooldown = max(0.0, fire_cooldown - delta)
	pulse_cooldown = max(0.0, pulse_cooldown - delta)
	shots_fired_recent = max(0.0, shots_fired_recent - delta * 0.8)
	jetpack_time_recent = max(0.0, jetpack_time_recent - delta * 0.5)

	if Input.is_action_just_pressed("reset_camera"):
		yaw = visual_root.rotation.y
		pitch = -0.28

	camera_pivot.rotation = Vector3(pitch, yaw, 0.0)

	if Input.is_action_just_pressed("interact_vehicle"):
		vehicle_toggle_requested.emit()

	if in_vehicle:
		visible = false
		thruster_flame.visible = false
		return

	visible = true

	var move_in := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam_basis := Basis(Vector3.UP, yaw)
	var dir := (cam_basis * Vector3(move_in.x, 0.0, move_in.y)).normalized()

	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	velocity.x = lerpf(velocity.x, dir.x * speed, delta * 10.0)
	velocity.z = lerpf(velocity.z, dir.z * speed, delta * 10.0)

	if dir.length() > 0.1:
		var target_angle := atan2(-dir.x, -dir.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_angle, delta * 12.0)

	# Jump & Jetpack
	if is_on_floor():
		jetpack_fuel = min(100.0, jetpack_fuel + delta * 35.0)
		is_using_jetpack = false
		if Input.is_action_just_pressed("jump_jetpack"):
			velocity.y = JUMP_VELOCITY
	else:
		if Input.is_action_pressed("jump_jetpack") and jetpack_fuel > 2.0:
			is_using_jetpack = true
			jetpack_fuel = max(0.0, jetpack_fuel - delta * 36.0)
			jetpack_time_recent = min(1.0, jetpack_time_recent + delta * 1.4)
			velocity.y = min(11.0, velocity.y + JETPACK_THRUST * delta)
		else:
			is_using_jetpack = false
			velocity.y -= GRAVITY * delta

	thruster_flame.visible = is_using_jetpack

	# Animate funny propeller cap & limbs
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	propeller.rotation.y += delta * (18.0 if is_using_jetpack else (10.0 if horiz_speed > 1.0 else 3.0))
	if is_using_jetpack:
		anim_phase += delta * 14.0
		left_arm.rotation.x = -2.4 + sin(anim_phase) * 0.45
		right_arm.rotation.x = -2.4 - sin(anim_phase) * 0.45
		left_leg.rotation.x = sin(anim_phase * 0.8) * 0.35
		right_leg.rotation.x = -sin(anim_phase * 0.8) * 0.35
	elif horiz_speed > 0.8:
		anim_phase += delta * horiz_speed * 1.1
		var swing := sin(anim_phase) * 0.85
		left_arm.rotation.x = swing
		right_arm.rotation.x = -swing
		left_leg.rotation.x = -swing
		right_leg.rotation.x = swing
	else:
		left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.0, delta * 10.0)
		right_arm.rotation.x = lerpf(right_arm.rotation.x, 0.0, delta * 10.0)
		left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.0, delta * 10.0)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.0, delta * 10.0)

	# EMP Blaster
	if Input.is_action_pressed("shoot") and fire_cooldown <= 0.0:
		_fire_emp()

	# EMP Pulse Wave (Q)
	if Input.is_action_just_pressed("pulse_wave") and pulse_cooldown <= 0.0:
		pulse_cooldown = 5.0
		pulse_triggered.emit(global_position)

	move_and_slide()


func _fire_emp() -> void:
	fire_cooldown = 0.22
	shots_fired_recent = min(5.0, shots_fired_recent + 1.0)
	var proj := EMPProjectile.new()
	var aim_dir := -camera.global_transform.basis.z.normalized()
	proj.global_position = global_position + Vector3(0.0, 1.35, 0.0) + aim_dir * 0.8
	proj.velocity = aim_dir * 42.0
	get_tree().current_scene.add_child(proj)


func take_damage(amount: float) -> void:
	hp = max(0.0, hp - amount)
	hp_changed.emit(hp, max_hp)
