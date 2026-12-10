extends CharacterBody3D
class_name CyberVehicle

const MAX_SPEED := 32.0
const BOOST_SPEED := 46.0
const ACCEL := 26.0
const TURN_SPEED := 2.4

var occupied := false
var speed_forward := 0.0
var boost_fuel := 100.0
var ram_cooldown := 0.0

var body_root: Node3D
var camera_pivot: Node3D
var camera: Camera3D
var boost_flame: MeshInstance3D


func _ready() -> void:
	add_to_group("vehicle")
	_build_visuals()
	_build_collision()
	_build_camera()


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 1.2, 4.4)
	col.shape = box
	col.position = Vector3(0.0, 0.75, 0.0)
	add_child(col)


func _build_visuals() -> void:
	body_root = Node3D.new()
	add_child(body_root)

	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.95, 0.96, 0.94)
	hull_mat.roughness = 0.3
	hull_mat.metallic = 0.25

	var neon_mat := StandardMaterial3D.new()
	neon_mat.albedo_color = Color(0.15, 0.72, 0.56)
	neon_mat.emission_enabled = true
	neon_mat.emission = Color(0.15, 0.72, 0.56)
	neon_mat.emission_energy_multiplier = 1.3

	var cabin_mat := StandardMaterial3D.new()
	cabin_mat.albedo_color = Color(0.28, 0.45, 0.58)
	cabin_mat.roughness = 0.15

	# Chassis
	var chassis := MeshInstance3D.new()
	var c_box := BoxMesh.new()
	c_box.size = Vector3(2.1, 0.7, 4.3)
	chassis.mesh = c_box
	chassis.material_override = hull_mat
	chassis.position = Vector3(0.0, 0.6, 0.0)
	body_root.add_child(chassis)

	# Cabin
	var cabin := MeshInstance3D.new()
	var cab_box := BoxMesh.new()
	cab_box.size = Vector3(1.65, 0.55, 2.0)
	cabin.mesh = cab_box
	cabin.material_override = cabin_mat
	cabin.position = Vector3(0.0, 1.15, 0.2)
	body_root.add_child(cabin)

	# Underglow / Neon strip
	var strip := MeshInstance3D.new()
	var s_box := BoxMesh.new()
	s_box.size = Vector3(2.18, 0.12, 4.38)
	strip.mesh = s_box
	strip.material_override = neon_mat
	strip.position = Vector3(0.0, 0.35, 0.0)
	body_root.add_child(strip)

	# Wheels
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.05, 0.05, 0.07)
	for wx in [-1.05, 1.05]:
		for wz in [-1.4, 1.4]:
			var w := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.42
			cyl.bottom_radius = 0.42
			cyl.height = 0.3
			w.mesh = cyl
			w.material_override = wheel_mat
			w.rotation.z = PI * 0.5
			w.position = Vector3(wx, 0.42, wz)
			body_root.add_child(w)

	# Rear boost flame
	boost_flame = MeshInstance3D.new()
	var f_cone := CylinderMesh.new()
	f_cone.top_radius = 0.28
	f_cone.bottom_radius = 0.02
	f_cone.height = 1.4
	boost_flame.mesh = f_cone
	boost_flame.material_override = neon_mat
	boost_flame.rotation.x = PI * 0.5
	boost_flame.position = Vector3(0.0, 0.6, 2.7)
	boost_flame.visible = false
	body_root.add_child(boost_flame)


func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0.0, 2.4, 0.0)
	add_child(camera_pivot)

	var spring := SpringArm3D.new()
	spring.spring_length = 11.0
	spring.collision_mask = 1
	camera_pivot.add_child(spring)

	camera = Camera3D.new()
	camera.current = false
	camera.far = 280.0
	spring.add_child(camera)
	camera_pivot.rotation.x = -0.25


func set_occupied(active: bool) -> void:
	occupied = active
	camera.current = active
	if not active:
		boost_flame.visible = false


func _physics_process(delta: float) -> void:
	ram_cooldown = max(0.0, ram_cooldown - delta)

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0

	if not occupied:
		speed_forward = lerpf(speed_forward, 0.0, delta * 3.5)
		boost_fuel = min(100.0, boost_fuel + delta * 15.0)
	else:
		var throttle := Input.get_axis("move_back", "move_forward")
		var steer := Input.get_axis("move_right", "move_left")
		var boosting := Input.is_action_pressed("sprint") and boost_fuel > 2.0 and throttle > 0.1

		if boosting:
			boost_fuel = max(0.0, boost_fuel - delta * 28.0)
			boost_flame.visible = true
		else:
			boost_fuel = min(100.0, boost_fuel + delta * 12.0)
			boost_flame.visible = false

		var target_max := BOOST_SPEED if boosting else MAX_SPEED
		if abs(throttle) > 0.05:
			speed_forward = lerpf(speed_forward, throttle * target_max, delta * 2.2)
		else:
			speed_forward = lerpf(speed_forward, 0.0, delta * 2.5)

		if abs(speed_forward) > 1.2:
			var steer_dir := 1.0 if speed_forward >= 0.0 else -1.0
			rotation.y += steer * TURN_SPEED * steer_dir * delta

	var forward_vec := -global_transform.basis.z
	velocity.x = forward_vec.x * speed_forward
	velocity.z = forward_vec.z * speed_forward
	move_and_slide()

	# Ram rogue bots when driving fast
	if occupied and abs(speed_forward) > 14.0 and ram_cooldown <= 0.0:
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			var collider := col.get_collider()
			if collider and collider.is_in_group("squad_unit") and collider.has_method("take_damage"):
				collider.take_damage(65.0)
				ram_cooldown = 0.35
				break


func take_damage(_amount: float) -> void:
	# Vehicle absorbs part of the hit while protecting hero
	pass
