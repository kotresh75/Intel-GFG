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
var hero_model: Node3D
var camera_pivot: Node3D
var camera: Camera3D
var thruster_flame: MeshInstance3D
var anim_player: AnimationPlayer
var current_anim := ""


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

	var scene_res: PackedScene = load("res://assets/models/hero.glb")
	if scene_res:
		hero_model = scene_res.instantiate()
		hero_model.scale = Vector3.ONE * 1.05
		hero_model.rotation.y = PI
		visual_root.add_child(hero_model)
		customize_appearance(Color(0.16, 0.58, 0.52), Color(0.92, 0.90, 0.85))
		anim_player = _find_animation_player(hero_model)
		if anim_player:
			for anim_name in anim_player.get_animation_list():
				var anim := anim_player.get_animation(anim_name)
				if anim:
					anim.loop_mode = Animation.LOOP_LINEAR
			_play_anim("idle")
	else:
		push_warning("Could not load res://assets/models/hero.glb")

	# Jetpack thruster flame behind torso
	thruster_flame = MeshInstance3D.new()
	var f_cone := CylinderMesh.new()
	f_cone.top_radius = 0.16
	f_cone.bottom_radius = 0.02
	f_cone.height = 0.75
	thruster_flame.mesh = f_cone
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(0.2, 0.85, 1.0)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(0.2, 0.85, 1.0)
	flame_mat.emission_energy_multiplier = 2.8
	thruster_flame.material_override = flame_mat
	thruster_flame.position = Vector3(0.0, 0.8, 0.38)
	thruster_flame.visible = false
	visual_root.add_child(thruster_flame)


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


func _play_anim(anim_name: String) -> void:
	if not anim_player or current_anim == anim_name:
		return
	if anim_player.has_animation(anim_name):
		anim_player.play(anim_name, 0.15)
		current_anim = anim_name


func customize_appearance(primary_col: Color, joint_col: Color) -> void:
	if not hero_model:
		return
	_apply_colors_recursive(hero_model, primary_col, joint_col)


func _apply_colors_recursive(node: Node, primary_col: Color, joint_col: Color) -> void:
	if node is MeshInstance3D and node.mesh:
		for s_idx in range(node.mesh.get_surface_count()):
			var orig: Material = node.mesh.surface_get_material(s_idx)
			var mat := StandardMaterial3D.new()
			mat.roughness = 0.55
			if orig and "Joints" in orig.resource_name:
				mat.albedo_color = joint_col
			else:
				mat.albedo_color = primary_col
			node.set_surface_override_material(s_idx, mat)
	for child in node.get_children():
		_apply_colors_recursive(child, primary_col, joint_col)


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

	# Drive skeletal animations (idle / walk / run) on normal human model
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 11.5:
		_play_anim("run")
	elif horiz_speed > 1.0:
		_play_anim("walk")
	else:
		_play_anim("idle")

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
