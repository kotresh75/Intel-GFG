extends CharacterBody3D
class_name PlayerHero

signal hp_changed(hp: float, max_hp: float)
signal armor_changed(armor: float, max_armor: float)
signal damage_taken()
signal weapon_changed(weapon_name: String)
signal pulse_triggered(pos: Vector3)
signal vehicle_toggle_requested()

const WALK_SPEED := 11.0
const SPRINT_SPEED := 17.5
const JUMP_VELOCITY := 11.2
const GRAVITY := 24.0
const QUAKE_ACCEL := 10.0
const QUAKE_AIR_ACCEL := 2.4
const QUAKE_FRICTION := 6.0
const QUAKE_STOP_SPEED := 2.5

enum WeaponType { ASSAULT_RIFLE, SHOTGUN, RAILGUN, ROCKET, MELEE }

const WEAPON_CFG := {
	WeaponType.ASSAULT_RIFLE: {"label": "1: ASSAULT RIFLE", "path": "res://assets/models/weapon_pulse.glb", "scale": 0.88},
	WeaponType.SHOTGUN: {"label": "2: COMBAT SHOTGUN", "path": "res://assets/models/blaster.glb", "scale": 0.92},
	WeaponType.RAILGUN: {"label": "3: SNIPER RAILGUN", "path": "res://assets/models/weapon_railgun.glb", "scale": 0.82},
	WeaponType.ROCKET: {"label": "4: HEAVY LAUNCHER", "path": "res://assets/models/weapon_rocket.glb", "scale": 0.82},
	WeaponType.MELEE: {"label": "5: TACTICAL BLADE (MELEE)", "path": "", "scale": 1.0},
}

var max_hp := 100.0
var hp := 100.0
var max_armor := 100.0
var armor := 50.0
var in_vehicle := false
var current_weapon: WeaponType = WeaponType.ASSAULT_RIFLE

var fire_cooldown := 0.0
var pulse_cooldown := 0.0
var shots_fired_recent := 0.0
var air_time_recent := 0.0
var bob_phase := 0.0
var yaw := 0.0
var pitch := -0.22

const CHARACTER_ORDER := ["sophia", "eve", "bot"]
const CHARACTERS := {
	"sophia": {
		"name": "Sophia",
		"path": "res://assets/models/hero.glb",
		"scale": 1.05,
		"idle": "Idle",
		"walk": "Run",
		"run": "Run",
		"jump": "Jump",
		"fall": "Fall",
	},
	"eve": {
		"name": "Eve",
		"path": "res://assets/models/eve.glb",
		"scale": 1.0,
		"idle": "idle",
		"walk": "walk",
		"run": "run",
		"jump": "jump",
		"fall": "jump",
	},
	"bot": {
		"name": "Echo-Bot",
		"path": "res://assets/models/robot.glb",
		"scale": 0.42,
		"idle": "Idle",
		"walk": "Walking",
		"run": "Running",
		"jump": "Jump",
		"fall": "Idle",
	},
}

var visual_root: Node3D
var hero_model: Node3D
var camera_pivot: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var fps_gun_root: Node3D
var fps_gun_mesh: Node3D
var fps_left_hand: Node3D
var world_gun_root: Node3D
var world_gun_mesh: Node3D
var first_person := true
var recoil_offset := 0.0
var melee_swing := 0.0
var anim_player: AnimationPlayer
var current_anim := ""
var current_char_id := "sophia"
var base_scale := 1.05
var was_on_floor := true
var muzzle_flash: MeshInstance3D
var muzzle_timer := 0.0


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
	_build_blaster()
	set_character(current_char_id)


func _build_blaster() -> void:
	world_gun_root = Node3D.new()
	world_gun_root.position = Vector3(0.38, 1.15, -0.38)
	visual_root.add_child(world_gun_root)
	_swap_weapon_models()

	muzzle_flash = MeshInstance3D.new()
	var f_sph := SphereMesh.new()
	f_sph.radius = 0.14
	f_sph.height = 0.28
	muzzle_flash.mesh = f_sph
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color(1.0, 0.8, 0.25)
	f_mat.emission_enabled = true
	f_mat.emission = Color(1.0, 0.8, 0.25)
	f_mat.emission_energy_multiplier = 3.5
	muzzle_flash.material_override = f_mat
	muzzle_flash.position = Vector3(0.38, 1.15, -0.72)
	muzzle_flash.visible = false
	visual_root.add_child(muzzle_flash)


func cycle_character() -> String:
	var idx := CHARACTER_ORDER.find(current_char_id)
	var next_id: String = CHARACTER_ORDER[(idx + 1) % CHARACTER_ORDER.size()]
	set_character(next_id)
	return str(CHARACTERS[next_id]["name"])


func set_character(char_id: String) -> void:
	if not CHARACTERS.has(char_id):
		return
	current_char_id = char_id
	current_anim = ""
	if hero_model and is_instance_valid(hero_model):
		hero_model.queue_free()
		hero_model = null

	var cfg: Dictionary = CHARACTERS[char_id]
	base_scale = float(cfg["scale"])
	var scene_res: PackedScene = load(str(cfg["path"]))
	if scene_res:
		hero_model = scene_res.instantiate()
		hero_model.scale = Vector3.ONE * base_scale
		hero_model.rotation.y = PI
		visual_root.add_child(hero_model)
		anim_player = _find_animation_player(hero_model)
		if char_id == "eve":
			if not anim_player:
				anim_player = AnimationPlayer.new()
				hero_model.add_child(anim_player)
				anim_player.add_animation_library("", AnimationLibrary.new())
			_load_clip_into_player(anim_player, hero_model, "res://assets/models/eve_idle.glb", "idle", true)
			_load_clip_into_player(anim_player, hero_model, "res://assets/models/eve_walk.glb", "walk", true)
			_load_clip_into_player(anim_player, hero_model, "res://assets/models/eve_run.glb", "run", true)
			_load_clip_into_player(anim_player, hero_model, "res://assets/models/atlas_jump.glb", "jump", false)
		if anim_player:
			for key in ["idle", "walk", "run", "fall"]:
				var a_name := str(cfg[key])
				if a_name != "" and anim_player.has_animation(a_name):
					var anim := anim_player.get_animation(a_name)
					if anim:
						anim.loop_mode = Animation.LOOP_LINEAR
			var j_name := str(cfg["jump"])
			if j_name != "" and anim_player.has_animation(j_name):
				var j_anim := anim_player.get_animation(j_name)
				if j_anim:
					j_anim.loop_mode = Animation.LOOP_NONE
			_play_anim(str(cfg["idle"]))
	else:
		push_warning("Could not load character model: " + str(cfg["path"]))


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


func _load_clip_into_player(ap: AnimationPlayer, model_root: Node, glb_path: String, anim_name: String, loop: bool) -> void:
	var skel := _find_skeleton(model_root)
	if not skel:
		return
	var root_node := ap.get_node(ap.root_node)
	var skel_path := str(root_node.get_path_to(skel))

	var clip_scene: PackedScene = load(glb_path)
	if not clip_scene:
		push_warning("Could not load clip: " + glb_path)
		return
	var tmp := clip_scene.instantiate()
	var clip_ap := _find_animation_player(tmp)
	if not clip_ap:
		tmp.queue_free()
		return
	var anim_list := clip_ap.get_animation_list()
	if anim_list.is_empty():
		tmp.queue_free()
		return
	var src_anim := clip_ap.get_animation(anim_list[0])
	if not src_anim:
		tmp.queue_free()
		return
	var new_anim := src_anim.duplicate(true) as Animation
	new_anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for t_idx in range(new_anim.get_track_count() - 1, -1, -1):
		if new_anim.track_get_type(t_idx) == Animation.TYPE_POSITION_3D:
			new_anim.remove_track(t_idx)
			continue
		var raw := str(new_anim.track_get_path(t_idx))
		var bone_name := raw.get_slice(":", 1) if ":" in raw else raw.get_slice("/", raw.get_slice_count("/") - 1)
		if skel.find_bone(bone_name) == -1:
			new_anim.remove_track(t_idx)
			continue
		new_anim.track_set_path(t_idx, NodePath(skel_path + ":" + bone_name))

	var lib := ap.get_animation_library("")
	if not lib:
		lib = AnimationLibrary.new()
		ap.add_animation_library("", lib)
	lib.add_animation(anim_name, new_anim)
	tmp.queue_free()


func _play_anim(anim_name: String, speed: float = 1.0) -> void:
	if not anim_player:
		return
	anim_player.speed_scale = speed
	if current_anim == anim_name:
		return
	if anim_player.has_animation(anim_name):
		anim_player.play(anim_name, 0.12)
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
	camera_pivot.position = Vector3(0.0, 1.72, 0.0)
	add_child(camera_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 0.0 if first_person else 5.2
	spring_arm.margin = 0.25
	spring_arm.collision_mask = 1
	camera_pivot.add_child(spring_arm)

	camera = Camera3D.new()
	camera.position = Vector3.ZERO if first_person else Vector3(0.55, 0.2, 0.0)
	camera.fov = 78.0 if first_person else 68.0
	camera.current = true
	camera.far = 260.0
	spring_arm.add_child(camera)

	_build_fps_viewmodel()
	_apply_pov_mode()


func _build_fps_viewmodel() -> void:
	fps_gun_root = Node3D.new()
	fps_gun_root.position = Vector3(0.24, -0.22, -0.44)
	camera.add_child(fps_gun_root)

	# Right FPS forearm + hand gripping the weapon
	var sleeve_mat := StandardMaterial3D.new()
	sleeve_mat.albedo_color = Color(0.18, 0.22, 0.28)
	sleeve_mat.roughness = 0.7
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.88, 0.70, 0.56)
	skin_mat.roughness = 0.65

	var r_arm := MeshInstance3D.new()
	var ra_box := BoxMesh.new()
	ra_box.size = Vector3(0.08, 0.08, 0.28)
	r_arm.mesh = ra_box
	r_arm.material_override = sleeve_mat
	r_arm.position = Vector3(0.03, -0.09, 0.16)
	r_arm.rotation_degrees = Vector3(12, -10, 0)
	fps_gun_root.add_child(r_arm)

	var r_hand := MeshInstance3D.new()
	var rh_box := BoxMesh.new()
	rh_box.size = Vector3(0.065, 0.075, 0.09)
	r_hand.mesh = rh_box
	r_hand.material_override = skin_mat
	r_hand.position = Vector3(0.0, -0.05, 0.02)
	fps_gun_root.add_child(r_hand)

	# Left FPS hand holding tactical AI phone
	fps_left_hand = Node3D.new()
	fps_left_hand.position = Vector3(-0.26, -0.24, -0.40)
	fps_left_hand.rotation_degrees = Vector3(-18, 22, -8)
	camera.add_child(fps_left_hand)

	var l_arm := MeshInstance3D.new()
	var la_box := BoxMesh.new()
	la_box.size = Vector3(0.08, 0.08, 0.28)
	l_arm.mesh = la_box
	l_arm.material_override = sleeve_mat
	l_arm.position = Vector3(-0.04, -0.08, 0.16)
	fps_left_hand.add_child(l_arm)

	var l_hand := MeshInstance3D.new()
	var lh_box := BoxMesh.new()
	lh_box.size = Vector3(0.07, 0.075, 0.085)
	l_hand.mesh = lh_box
	l_hand.material_override = skin_mat
	l_hand.position = Vector3(0.0, -0.02, 0.02)
	fps_left_hand.add_child(l_hand)

	# Tactical Smartphone in left hand
	var phone_body := MeshInstance3D.new()
	var pb_box := BoxMesh.new()
	pb_box.size = Vector3(0.095, 0.165, 0.014)
	phone_body.mesh = pb_box
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color(0.10, 0.12, 0.15)
	p_mat.metallic = 0.6
	p_mat.roughness = 0.3
	phone_body.material_override = p_mat
	phone_body.position = Vector3(0.0, 0.03, 0.0)
	fps_left_hand.add_child(phone_body)

	var phone_screen := MeshInstance3D.new()
	var ps_box := BoxMesh.new()
	ps_box.size = Vector3(0.082, 0.145, 0.004)
	phone_screen.mesh = ps_box
	var scr_mat := StandardMaterial3D.new()
	scr_mat.albedo_color = Color(0.12, 0.85, 0.65)
	scr_mat.emission_enabled = true
	scr_mat.emission = Color(0.12, 0.85, 0.65)
	scr_mat.emission_energy_multiplier = 1.6
	phone_screen.material_override = scr_mat
	phone_screen.position = Vector3(0.0, 0.03, 0.008)
	fps_left_hand.add_child(phone_screen)

	_swap_weapon_models()


func _build_melee_blade() -> Node3D:
	var root := Node3D.new()
	var grip_mat := StandardMaterial3D.new()
	grip_mat.albedo_color = Color(0.14, 0.14, 0.16)
	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color(0.82, 0.86, 0.90)
	steel_mat.metallic = 0.85
	steel_mat.roughness = 0.2

	var grip := MeshInstance3D.new()
	var g_box := BoxMesh.new()
	g_box.size = Vector3(0.03, 0.11, 0.04)
	grip.mesh = g_box
	grip.material_override = grip_mat
	grip.position = Vector3(0.0, -0.02, 0.0)
	root.add_child(grip)

	var blade := MeshInstance3D.new()
	var b_box := BoxMesh.new()
	b_box.size = Vector3(0.015, 0.24, 0.05)
	blade.mesh = b_box
	blade.material_override = steel_mat
	blade.position = Vector3(0.0, 0.14, -0.01)
	blade.rotation_degrees = Vector3(-18, 0, 0)
	root.add_child(blade)
	return root


func _swap_weapon_models() -> void:
	var cfg: Dictionary = WEAPON_CFG[current_weapon]
	var path := str(cfg["path"])
	if fps_gun_root:
		if fps_gun_mesh and is_instance_valid(fps_gun_mesh):
			fps_gun_mesh.queue_free()
		if path == "":
			fps_gun_mesh = _build_melee_blade()
		else:
			var gun_scene: PackedScene = load(path)
			if gun_scene:
				fps_gun_mesh = gun_scene.instantiate()
				fps_gun_mesh.scale = Vector3.ONE * float(cfg["scale"])
		if fps_gun_mesh:
			fps_gun_root.add_child(fps_gun_mesh)
	if world_gun_root:
		if world_gun_mesh and is_instance_valid(world_gun_mesh):
			world_gun_mesh.queue_free()
		if path == "":
			world_gun_mesh = _build_melee_blade()
		else:
			var gun_scene: PackedScene = load(path)
			if gun_scene:
				world_gun_mesh = gun_scene.instantiate()
				world_gun_mesh.scale = Vector3.ONE * (float(cfg["scale"]) * 1.18)
		if world_gun_mesh:
			world_gun_root.add_child(world_gun_mesh)


func _select_weapon(w: WeaponType) -> void:
	current_weapon = w
	_swap_weapon_models()
	weapon_changed.emit(str(WEAPON_CFG[w]["label"]))


func _apply_pov_mode() -> void:
	if spring_arm:
		spring_arm.spring_length = 0.0 if first_person else 5.2
	if camera:
		camera.position = Vector3.ZERO if first_person else Vector3(0.55, 0.2, 0.0)
	if fps_gun_root:
		fps_gun_root.visible = first_person and not in_vehicle
	if fps_left_hand:
		fps_left_hand.visible = first_person and not in_vehicle
	if visual_root:
		visual_root.visible = not first_person and not in_vehicle


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			_select_weapon(WeaponType.ASSAULT_RIFLE)
		elif event.keycode == KEY_2:
			_select_weapon(WeaponType.SHOTGUN)
		elif event.keycode == KEY_3:
			_select_weapon(WeaponType.RAILGUN)
		elif event.keycode == KEY_4:
			_select_weapon(WeaponType.ROCKET)
		elif event.keycode == KEY_5:
			_select_weapon(WeaponType.MELEE)
	elif event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0032
		pitch = clamp(pitch - event.relative.y * 0.0026, -0.75, 0.35)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_select_weapon(((int(current_weapon) + 1) % 5) as WeaponType)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_select_weapon(((int(current_weapon) + 4) % 5) as WeaponType)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			else:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.button_index == MOUSE_BUTTON_LEFT and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	fire_cooldown = max(0.0, fire_cooldown - delta)
	pulse_cooldown = max(0.0, pulse_cooldown - delta)
	muzzle_timer = max(0.0, muzzle_timer - delta)
	if muzzle_flash:
		muzzle_flash.visible = muzzle_timer > 0.0
	shots_fired_recent = max(0.0, shots_fired_recent - delta * 0.8)
	air_time_recent = max(0.0, air_time_recent - delta * 0.5)

	# Allow Arrow Left/Right camera orbit on trackpad
	if Input.is_key_pressed(KEY_LEFT):
		yaw += delta * 2.2
	if Input.is_key_pressed(KEY_RIGHT):
		yaw -= delta * 2.2

	if Input.is_action_just_pressed("reset_camera"):
		yaw = visual_root.rotation.y
		pitch = -0.22

	camera_pivot.rotation = Vector3(pitch, yaw, 0.0)

	if Input.is_action_just_pressed("interact_vehicle"):
		vehicle_toggle_requested.emit()

	if Input.is_action_just_pressed("toggle_pov"):
		first_person = not first_person
		_apply_pov_mode()

	if in_vehicle:
		visible = false
		if fps_gun_root:
			fps_gun_root.visible = false
		if fps_left_hand:
			fps_left_hand.visible = false
		return

	visible = true
	_apply_pov_mode()

	# Quake PM_Friction + PM_Accelerate / PM_AirAccelerate movement
	var move_in := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam_basis := Basis(Vector3.UP, yaw)
	var wish_dir := (cam_basis * Vector3(move_in.x, 0.0, move_in.y)).normalized()
	var wish_speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED

	var grounded := is_on_floor()
	if grounded:
		_apply_quake_friction(delta)
		_quake_accelerate(wish_dir, wish_speed, QUAKE_ACCEL, delta)
	else:
		# Authentic Quake air-strafing: clamp wish_speed in air for curved bunny-hop control
		_quake_accelerate(wish_dir, minf(wish_speed, 3.2), QUAKE_AIR_ACCEL, delta)

	if wish_dir.length() > 0.1:
		var target_angle := atan2(-wish_dir.x, -wish_dir.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_angle, delta * 12.0)

	# Jump & Landing animation
	if grounded:
		if not was_on_floor and hero_model:
			hero_model.scale = Vector3(1.12, 0.90, 1.12) * (base_scale / 1.05)
		if Input.is_action_just_pressed("jump_jetpack"):
			velocity.y = JUMP_VELOCITY
			SoundFX.play(self, "jump", -10.0)
			if hero_model:
				hero_model.scale = Vector3(0.92, 1.16, 0.92) * (base_scale / 1.05)
	else:
		air_time_recent = min(1.0, air_time_recent + delta * 1.2)
		velocity.y -= GRAVITY * delta
	was_on_floor = grounded

	# Doom/Quake view bobbing + weapon recoil + dynamic speed FOV
	var h_spd := Vector2(velocity.x, velocity.z).length()
	var base_cam_y := 0.0 if first_person else 0.2
	if grounded and h_spd > 1.5:
		bob_phase += delta * h_spd * 0.9
		camera.position.y = base_cam_y + sin(bob_phase) * 0.045
	else:
		camera.position.y = lerpf(camera.position.y, base_cam_y, delta * 10.0)
	recoil_offset = lerpf(recoil_offset, 0.0, delta * 14.0)
	melee_swing = lerpf(melee_swing, 0.0, delta * 12.0)
	if fps_gun_root:
		fps_gun_root.position = Vector3(0.24 + cos(bob_phase * 0.5) * 0.01, -0.22 + sin(bob_phase) * 0.012, -0.44 + recoil_offset - melee_swing * 0.18)
		fps_gun_root.rotation_degrees = Vector3(-melee_swing * 45.0, melee_swing * 28.0, 0.0)
	if fps_left_hand:
		fps_left_hand.position = Vector3(-0.26 - cos(bob_phase * 0.5) * 0.008, -0.24 + sin(bob_phase) * 0.009, -0.40)
	var base_fov := 78.0 if first_person else 68.0
	var target_fov := clampf(base_fov + maxf(0.0, h_spd - WALK_SPEED) * 0.75, base_fov, base_fov + 14.0)
	camera.fov = lerpf(camera.fov, target_fov, delta * 8.0)

	# Smoothly restore hero scale & apply airborne jump pose/tilt
	if hero_model:
		hero_model.scale = hero_model.scale.lerp(Vector3.ONE * base_scale, delta * 10.0)
		var target_tilt := clampf(velocity.y * 0.018, -0.2, 0.2) if not grounded else 0.0
		hero_model.rotation.x = lerpf(hero_model.rotation.x, target_tilt, delta * 10.0)

	# Drive real skeletal animations per active character
	var cfg: Dictionary = CHARACTERS[current_char_id]
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if not grounded:
		var j_anim := str(cfg["jump"])
		var f_anim := str(cfg["fall"])
		if velocity.y > 0.5 and j_anim != "":
			_play_anim(j_anim, 1.5 if current_char_id == "eve" else 1.0)
		elif f_anim != "":
			_play_anim(f_anim, 1.5 if current_char_id == "eve" else 1.0)
		else:
			var r_anim := str(cfg["run"])
			if anim_player and r_anim != "" and anim_player.has_animation(r_anim) and current_anim != "__leap__":
				anim_player.play(r_anim, 0.08)
				anim_player.seek(0.16, true)
				anim_player.pause()
				current_anim = "__leap__"
	elif horiz_speed > 11.5:
		_play_anim(str(cfg["run"]), 1.15)
	elif horiz_speed > 1.0:
		var walk_spd := clampf(horiz_speed / WALK_SPEED, 0.75, 1.15)
		_play_anim(str(cfg["walk"]), walk_spd)
	else:
		_play_anim(str(cfg["idle"]), 1.0)

	# EMP Blaster
	if Input.is_action_pressed("shoot") and fire_cooldown <= 0.0:
		_fire_emp()

	# EMP Pulse Wave (Q)
	if Input.is_action_just_pressed("pulse_wave") and pulse_cooldown <= 0.0:
		pulse_cooldown = 5.0
		pulse_triggered.emit(global_position)

	move_and_slide()


func _apply_quake_friction(delta: float) -> void:
	var hvel := Vector3(velocity.x, 0.0, velocity.z)
	var speed := hvel.length()
	if speed < 0.05:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var control := maxf(speed, QUAKE_STOP_SPEED)
	var drop := control * QUAKE_FRICTION * delta
	var new_speed := maxf(speed - drop, 0.0) / speed
	velocity.x *= new_speed
	velocity.z *= new_speed


func _quake_accelerate(wish_dir: Vector3, wish_speed: float, accel: float, delta: float) -> void:
	if wish_dir.length() < 0.01:
		return
	var current_speed := Vector3(velocity.x, 0.0, velocity.z).dot(wish_dir)
	var add_speed := wish_speed - current_speed
	if add_speed <= 0.0:
		return
	var accel_speed := minf(accel * wish_speed * delta, add_speed)
	velocity.x += accel_speed * wish_dir.x
	velocity.z += accel_speed * wish_dir.z


func _fire_emp() -> void:
	muzzle_timer = 0.06
	shots_fired_recent = min(5.0, shots_fired_recent + 1.0)
	var aim_dir := -camera.global_transform.basis.z.normalized()
	var spawn_pos := camera.global_position + aim_dir * 0.8 if first_person else global_position + Vector3(0.0, 1.35, 0.0) + aim_dir * 0.9

	match current_weapon:
		WeaponType.ASSAULT_RIFLE:
			fire_cooldown = 0.11
			recoil_offset = 0.05
			SoundFX.play(self, "pulse", -10.0)
			_eject_shell_casing(Color(0.92, 0.75, 0.22))
			var spread := Vector3(randf_range(-0.014, 0.014), randf_range(-0.014, 0.014), randf_range(-0.014, 0.014))
			var proj := EMPProjectile.new()
			proj.kind = EMPProjectile.ProjKind.BULLET
			proj.damage = 22.0
			proj.global_position = spawn_pos
			proj.velocity = (aim_dir + spread).normalized() * 68.0
			get_tree().current_scene.add_child(proj)
		WeaponType.SHOTGUN:
			fire_cooldown = 0.65
			recoil_offset = 0.14
			SoundFX.play(self, "shotgun", -6.0)
			_eject_shell_casing(Color(0.88, 0.18, 0.18))
			for _p in range(7):
				var spread := Vector3(randf_range(-0.055, 0.055), randf_range(-0.04, 0.04), randf_range(-0.055, 0.055))
				var pellet := EMPProjectile.new()
				pellet.kind = EMPProjectile.ProjKind.PELLET
				pellet.damage = 16.0
				pellet.lifetime = 0.75
				pellet.global_position = spawn_pos
				pellet.velocity = (aim_dir + spread).normalized() * 58.0
				get_tree().current_scene.add_child(pellet)
		WeaponType.RAILGUN:
			fire_cooldown = 0.75
			recoil_offset = 0.11
			SoundFX.play(self, "rail", -7.0)
			_fire_railgun_hitscan(spawn_pos, aim_dir)
		WeaponType.ROCKET:
			fire_cooldown = 0.85
			recoil_offset = 0.15
			SoundFX.play(self, "rocket", -7.0)
			var rocket := EMPProjectile.new()
			rocket.is_rocket = true
			rocket.damage = 80.0
			rocket.global_position = spawn_pos
			rocket.velocity = aim_dir * 32.0
			get_tree().current_scene.add_child(rocket)
		WeaponType.MELEE:
			fire_cooldown = 0.35
			melee_swing = 1.0
			SoundFX.play(self, "jump", -6.0)
			for u in get_tree().get_nodes_in_group("squad_unit"):
				if is_instance_valid(u) and u.has_method("take_damage"):
					var to_u: Vector3 = u.global_position - global_position
					if to_u.length() <= 3.8 and to_u.normalized().dot(aim_dir) > 0.2:
						u.take_damage(65.0)


func _eject_shell_casing(col: Color) -> void:
	var shell := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.014
	cyl.bottom_radius = 0.014
	cyl.height = 0.05
	shell.mesh = cyl
	var smat := StandardMaterial3D.new()
	smat.albedo_color = col
	smat.metallic = 0.75
	smat.roughness = 0.25
	shell.material_override = smat
	get_tree().current_scene.add_child(shell)
	var origin := camera.global_position + camera.global_transform.basis.x * 0.22 - camera.global_transform.basis.y * 0.14 - camera.global_transform.basis.z * 0.35
	shell.global_position = origin
	var dest := origin + camera.global_transform.basis.x * randf_range(0.55, 0.95) + Vector3(0.0, -0.8, 0.0)
	var tw := shell.create_tween()
	tw.tween_property(shell, "global_position", dest, 0.32)
	tw.parallel().tween_property(shell, "rotation", Vector3(randf_range(4.0, 9.0), randf_range(4.0, 9.0), 0.0), 0.32)
	tw.tween_callback(shell.queue_free)


func _fire_railgun_hitscan(origin: Vector3, dir: Vector3) -> void:
	var end_pos := origin + dir * 120.0
	var query := PhysicsRayQueryParameters3D.create(origin, end_pos)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		end_pos = hit["position"]
		var col_node: Object = hit["collider"]
		if col_node and col_node.is_in_group("squad_unit") and col_node.has_method("take_damage"):
			col_node.take_damage(85.0)

	# Glowing Quake rail beam visual
	var dist := origin.distance_to(end_pos)
	if dist > 0.2:
		var beam := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.06
		cyl.bottom_radius = 0.06
		cyl.height = dist
		beam.mesh = cyl
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.15, 0.95, 0.85, 0.9)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.emission_enabled = true
		bmat.emission = Color(0.15, 0.95, 0.85)
		bmat.emission_energy_multiplier = 3.5
		beam.material_override = bmat
		get_tree().current_scene.add_child(beam)
		beam.global_position = (origin + end_pos) * 0.5
		beam.look_at(end_pos, Vector3.UP)
		beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		var tw := beam.create_tween()
		tw.tween_property(bmat, "albedo_color:a", 0.0, 0.18)
		tw.tween_callback(beam.queue_free)


func take_damage(amount: float) -> void:
	var absorbed := minf(armor, amount * 0.5)
	armor = maxf(0.0, armor - absorbed)
	hp = maxf(0.0, hp - (amount - absorbed))
	armor_changed.emit(armor, max_armor)
	hp_changed.emit(hp, max_hp)
	damage_taken.emit()
	SoundFX.play(self, "hit", -6.0)
