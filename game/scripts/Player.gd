extends CharacterBody3D
class_name PlayerHero

signal hp_changed(hp: float, max_hp: float)
signal pulse_triggered(pos: Vector3)
signal vehicle_toggle_requested()

const WALK_SPEED := 10.5
const SPRINT_SPEED := 16.5
const JUMP_VELOCITY := 10.8
const GRAVITY := 24.0

var max_hp := 100.0
var hp := 100.0
var in_vehicle := false

var fire_cooldown := 0.0
var pulse_cooldown := 0.0
var shots_fired_recent := 0.0
var air_time_recent := 0.0
var yaw := 0.0
var pitch := -0.28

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
var camera: Camera3D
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
	var gun_mat := StandardMaterial3D.new()
	gun_mat.albedo_color = Color(0.24, 0.28, 0.34)
	gun_mat.metallic = 0.65
	gun_mat.roughness = 0.25

	var gun := MeshInstance3D.new()
	var g_box := BoxMesh.new()
	g_box.size = Vector3(0.14, 0.16, 0.56)
	gun.mesh = g_box
	gun.material_override = gun_mat
	gun.position = Vector3(0.38, 1.15, -0.38)
	visual_root.add_child(gun)

	muzzle_flash = MeshInstance3D.new()
	var f_sph := SphereMesh.new()
	f_sph.radius = 0.14
	f_sph.height = 0.28
	muzzle_flash.mesh = f_sph
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.2, 0.95, 0.85)
	f_mat.emission_enabled = true
	f_mat.emission = Color(0.2, 0.95, 0.85)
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
	camera_pivot.position = Vector3(0.0, 1.75, 0.0)
	add_child(camera_pivot)

	var spring := SpringArm3D.new()
	spring.spring_length = 5.2
	spring.margin = 0.25
	spring.collision_mask = 1
	camera_pivot.add_child(spring)

	camera = Camera3D.new()
	camera.position = Vector3(0.55, 0.2, 0.0)
	camera.fov = 68.0
	camera.current = true
	camera.far = 260.0
	spring.add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0032
		pitch = clamp(pitch - event.relative.y * 0.0026, -0.75, 0.35)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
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

	if in_vehicle:
		visible = false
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

	# Jump & Landing animation
	var grounded := is_on_floor()
	if grounded:
		if not was_on_floor and hero_model:
			hero_model.scale = Vector3(1.12, 0.90, 1.12)
		if Input.is_action_just_pressed("jump_jetpack"):
			velocity.y = JUMP_VELOCITY
			if hero_model:
				hero_model.scale = Vector3(0.92, 1.16, 0.92)
	else:
		air_time_recent = min(1.0, air_time_recent + delta * 1.2)
		velocity.y -= GRAVITY * delta
	was_on_floor = grounded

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


func _fire_emp() -> void:
	fire_cooldown = 0.22
	muzzle_timer = 0.06
	shots_fired_recent = min(5.0, shots_fired_recent + 1.0)
	var proj := EMPProjectile.new()
	var aim_dir := -camera.global_transform.basis.z.normalized()
	proj.global_position = global_position + Vector3(0.0, 1.35, 0.0) + aim_dir * 0.8
	proj.velocity = aim_dir * 42.0
	get_tree().current_scene.add_child(proj)


func take_damage(amount: float) -> void:
	hp = max(0.0, hp - amount)
	hp_changed.emit(hp, max_hp)
