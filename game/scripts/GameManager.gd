extends Node3D
class_name GameManager

var city: CityBuilder
var player: PlayerHero
var vehicle: CyberVehicle
var ov_client: OpenVINOClient
var hud: CyberHUD

var rings: Array[EnergyRing] = []
var units: Array[SquadUnit] = []

var ai_enabled := true
var ov_connected := false
var last_ai_data: Dictionary = {}

var wave := 1
var score := 0
var rings_collected := 0
var units_defeated := 0
var explore_focus_recent := 0.0
var is_game_over := false

var ai_tick_timer := 0.0
var banner_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_world()
	_setup_entities()
	_setup_hud_and_ai()
	_spawn_initial_rings()
	_spawn_wave(4)
	hud.show_banner("ECHOSTRIKE 3D | DEFEAT OPENVINO SQUADS & COLLECT SOLAR RINGS | [TAB] TOGGLE AI")
	banner_timer = 4.5


func _setup_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.58, 0.92)
	sky_mat.sky_horizon_color = Color(0.76, 0.89, 0.97)
	sky_mat.ground_bottom_color = Color(0.32, 0.45, 0.30)
	sky_mat.ground_horizon_color = Color(0.72, 0.84, 0.78)
	sky.sky_material = sky_mat

	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.85
	e.fog_enabled = true
	e.fog_light_color = Color(0.78, 0.89, 0.96)
	e.fog_density = 0.0022
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 38.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	add_child(sun)

	city = CityBuilder.new()
	add_child(city)
	city.build_city()


func _setup_entities() -> void:
	player = PlayerHero.new()
	player.position = Vector3(0.0, 1.0, 0.0)
	player.vehicle_toggle_requested.connect(_on_vehicle_toggle)
	player.pulse_triggered.connect(_on_pulse_wave)
	player.hp_changed.connect(_on_player_hp_changed)
	player.damage_taken.connect(func() -> void: hud.trigger_damage_flash())
	player.scope_changed.connect(func(active: bool) -> void: hud.set_sniper_scope(active))
	player.weapon_changed.connect(func(w_name: String) -> void:
		hud.set_weapon_label(w_name)
		hud.show_banner(w_name)
		banner_timer = 1.2
	)
	add_child(player)

	vehicle = CyberVehicle.new()
	vehicle.position = Vector3(7.0, 0.8, 0.0)
	add_child(vehicle)


func _setup_hud_and_ai() -> void:
	ov_client = OpenVINOClient.new()
	ov_client.tactics_updated.connect(_on_tactics_updated)
	ov_client.connection_changed.connect(_on_ov_connection_changed)
	add_child(ov_client)

	hud = CyberHUD.new()
	hud.resume_requested.connect(_toggle_pause)
	hud.switch_character_requested.connect(_on_switch_character)
	hud.toggle_ai_requested.connect(_on_toggle_ai_from_menu)
	hud.reset_pos_requested.connect(_reset_positions)
	hud.restart_requested.connect(_restart_world)
	hud.quit_requested.connect(func() -> void: get_tree().quit())
	add_child(hud)


func _spawn_initial_rings() -> void:
	for i in range(min(5, city.ring_points.size())):
		var r := EnergyRing.new()
		r.position = city.ring_points[(i * 3) % city.ring_points.size()]
		r.energy_collected.connect(_on_energy_collected)
		add_child(r)
		rings.append(r)


func _spawn_wave(count: int) -> void:
	if city.ring_points.is_empty():
		return
	for i in range(count):
		var u := SquadUnit.new()
		var base_pt := city.ring_points[(i * 5 + wave * 2) % city.ring_points.size()]
		u.position = Vector3(base_pt.x + 12.0, 1.2, base_pt.z - 12.0)
		u.unit_destroyed.connect(_on_unit_destroyed)
		add_child(u)
		units.append(u)
	_apply_tactics_to_units()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("restart_game"):
		_restart_world()
		return
	if is_game_over:
		return
	if Input.is_action_just_pressed("pause_game"):
		_toggle_pause()
	if Input.is_action_just_pressed("reset_pos"):
		_reset_positions()
	if Input.is_action_just_pressed("switch_character"):
		_on_switch_character()

	if get_tree().paused:
		return

	if Input.is_action_just_pressed("toggle_ai"):
		ai_enabled = not ai_enabled
		_apply_tactics_to_units()
		hud.show_banner("OPENVINO SQUAD AI ENABLED" if ai_enabled else "SCRIPTED BASELINE MODE")
		banner_timer = 2.0

	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0:
			hud.show_banner("")

	explore_focus_recent = max(0.0, explore_focus_recent - delta * 0.1)

	var active_pos := vehicle.global_position if player.in_vehicle else player.global_position
	var active_vel := vehicle.velocity if player.in_vehicle else player.velocity
	if player.in_vehicle:
		player.global_position = vehicle.global_position

	var nearest_ring := _get_nearest_ring(active_pos)
	var radar_units: Array = []
	for u in units:
		if is_instance_valid(u):
			u.target_pos = active_pos
			u.target_vel = active_vel
			u.ring_pos = nearest_ring
			radar_units.append([u.global_position, u.get_role_color()])

	var ring_positions: Array[Vector3] = []
	for r in rings:
		if is_instance_valid(r):
			ring_positions.append(r.global_position)

	ai_tick_timer += delta
	if ai_tick_timer >= 0.25:
		ai_tick_timer = 0.0
		_send_ai_telemetry(active_pos, active_vel, nearest_ring)

	var fuel := vehicle.boost_fuel if player.in_vehicle else 100.0
	hud.update_player_stats(player.hp, player.armor, fuel, player.in_vehicle, player.pulse_cooldown)
	hud.update_mission(wave, units_defeated, rings_collected, score)
	hud.update_radar(active_pos, vehicle.global_position, ring_positions, radar_units)
	hud.update_ai_telemetry(ai_enabled, ov_connected, last_ai_data)


func _send_ai_telemetry(pos: Vector3, vel: Vector3, nearest_ring: Vector3) -> void:
	if not ai_enabled or not ov_connected:
		return
	var speed_norm := clampf(vel.length() / 40.0, 0.0, 1.0)
	var air_ratio := clampf(player.air_time_recent, 0.0, 1.0)
	var veh_ratio := 1.0 if player.in_vehicle else 0.0
	var fire_norm := clampf(player.shots_fired_recent / 5.0, 0.0, 1.0)
	var nearest_unit_dist := 1.0
	for u in units:
		if is_instance_valid(u):
			nearest_unit_dist = min(nearest_unit_dist, pos.distance_to(u.global_position) / 50.0)
	var unit_prox := clampf(1.0 - nearest_unit_dist, 0.0, 1.0)

	var features: Array[float] = [speed_norm, air_ratio, veh_ratio, fire_norm, explore_focus_recent, unit_prox]
	var units_norm := clampf(float(units.size()) / 8.0, 0.0, 1.0)
	var rel_x := clampf(pos.x / 100.0, -1.0, 1.0)
	var rel_z := clampf(pos.z / 100.0, -1.0, 1.0)
	var ring_dist := clampf(pos.distance_to(nearest_ring) / 100.0, 0.0, 1.0)
	var hp_norm := clampf(player.hp / player.max_hp, 0.0, 1.0)

	var context: Array[float] = [clampf(float(wave) * 0.2, 0.0, 1.0), units_norm, rel_x, rel_z, ring_dist, hp_norm]
	ov_client.send_telemetry(features, context, "AUTO")


func _on_tactics_updated(data: Dictionary) -> void:
	last_ai_data = data
	_apply_tactics_to_units()


func _on_ov_connection_changed(is_conn: bool) -> void:
	ov_connected = is_conn


func _apply_tactics_to_units() -> void:
	for i in range(units.size()):
		var u := units[i]
		if not is_instance_valid(u):
			continue
		if not ai_enabled or last_ai_data.is_empty():
			u.set_role(SquadUnit.Role.SCRIPTED)
			continue
		var t: Dictionary = last_ai_data.get("tactics", {})
		var w_int := float(t.get("intercept", 0.25))
		var w_flk := float(t.get("flank", 0.25))
		var w_grd := float(t.get("ambush_beacon", 0.25))
		var w_swm := float(t.get("swarm", 0.25))

		var slot := i % 4
		if slot == 0 and w_int >= 0.40:
			u.set_role(SquadUnit.Role.INTERCEPT)
		elif slot == 1 and w_flk >= 0.40:
			u.set_role(SquadUnit.Role.FLANK)
		elif slot == 2 and w_grd >= 0.40:
			u.set_role(SquadUnit.Role.GUARD_RING)
		elif w_swm >= 0.50:
			u.set_role(SquadUnit.Role.SWARM)
		else:
			u.set_role(SquadUnit.Role.INTERCEPT if w_int >= w_flk else SquadUnit.Role.FLANK)


func _on_vehicle_toggle() -> void:
	if player.in_vehicle:
		player.in_vehicle = false
		vehicle.set_occupied(false)
		player.camera.current = true
		player.global_position = vehicle.global_position + vehicle.global_transform.basis.x * 2.5 + Vector3(0.0, 0.5, 0.0)
	elif player.global_position.distance_to(vehicle.global_position) < 6.0:
		player.in_vehicle = true
		vehicle.set_occupied(true)


func _on_pulse_wave(origin: Vector3) -> void:
	for u in units:
		if is_instance_valid(u) and u.global_position.distance_to(origin) <= 15.0:
			u.take_damage(55.0)
	hud.show_banner("SOLAR ENERGY WAVE!")
	banner_timer = 1.4


func _on_energy_collected(ring: EnergyRing) -> void:
	SoundFX.play(self, "pickup", -7.0)
	rings_collected += 1
	score += 200
	player.hp = min(player.max_hp, player.hp + 25.0)
	player.armor = min(player.max_armor, player.armor + 25.0)
	explore_focus_recent = min(1.0, explore_focus_recent + 0.5)
	hud.show_banner("SOLAR RING! +200 PTS | +25 HP & ARMOR")
	banner_timer = 1.8

	if not city.ring_points.is_empty():
		var candidate := city.ring_points[randi() % city.ring_points.size()]
		candidate.y = 2.0
		ring.position = candidate


func _on_unit_destroyed(u: SquadUnit) -> void:
	units.erase(u)
	units_defeated += 1
	score += 150
	if units.is_empty():
		wave += 1
		hud.show_banner("WAVE %d INCOMING!" % wave)
		banner_timer = 2.5
		_spawn_wave(min(8, 3 + wave))


func _on_player_hp_changed(hp_val: float, _max_hp: float) -> void:
	if hp_val <= 0.0 and not is_game_over:
		is_game_over = true
		get_tree().paused = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		hud.show_game_over()


func _on_switch_character() -> void:
	var char_name := player.cycle_character()
	hud.show_banner("CHARACTER: " + char_name.to_upper())
	banner_timer = 2.0


func _on_toggle_ai_from_menu() -> void:
	ai_enabled = not ai_enabled
	_apply_tactics_to_units()
	hud.update_ai_telemetry(ai_enabled, ov_connected, last_ai_data)


func _toggle_pause() -> void:
	var next_paused := not get_tree().paused
	get_tree().paused = next_paused
	hud.set_paused(next_paused)
	if next_paused:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _reset_positions() -> void:
	if get_tree().paused:
		_toggle_pause()
	player.velocity = Vector3.ZERO
	vehicle.velocity = Vector3.ZERO
	vehicle.speed_forward = 0.0
	if player.in_vehicle:
		vehicle.global_position = Vector3(0.0, 1.0, 0.0)
		vehicle.rotation = Vector3.ZERO
	else:
		player.global_position = Vector3(0.0, 1.5, 0.0)
		vehicle.global_position = Vector3(7.0, 0.8, 0.0)
		vehicle.rotation = Vector3.ZERO
	hud.show_banner("POSITION RESET TO CENTRAL PLAZA")
	banner_timer = 1.8


func _restart_world() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().reload_current_scene()


func _get_nearest_ring(from_pos: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var best_d := 99999.0
	for r in rings:
		if is_instance_valid(r):
			var d := from_pos.distance_to(r.global_position)
			if d < best_d:
				best_d = d
				best = r.global_position
	return best
