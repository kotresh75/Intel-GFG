extends Node3D
class_name GameManager

var city: CityBuilder
var player: PlayerHero
var vehicle: CyberVehicle
var ov_client: OpenVINOClient
var hud: CyberHUD

var bots: Array[RogueBot] = []
var beacons: Array[RescueBeacon] = []

var ai_enabled := true
var ov_connected := false
var last_ai_data: Dictionary = {}

var score := 0
var rescued_count := 0
var bots_killed := 0
var city_stability := 100.0
var rescue_focus_recent := 0.0

var ai_tick_timer := 0.0
var spawn_timer := 0.0
var banner_timer := 0.0


func _ready() -> void:
	_setup_world()
	_setup_entities()
	_setup_hud_and_ai()
	_spawn_initial_beacons()
	_spawn_bot_wave(4)
	hud.show_banner("RESCUE CITIZENS AT GREEN BEACONS | [TAB] TOGGLE OPENVINO AI")
	banner_timer = 4.5


func _setup_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.03, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.18, 0.22, 0.35)
	e.ambient_light_energy = 0.9
	e.glow_enabled = true
	e.glow_intensity = 0.8
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	sun.light_energy = 1.25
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
	add_child(hud)


func _spawn_initial_beacons() -> void:
	for i in range(min(3, city.beacon_points.size())):
		var b := RescueBeacon.new()
		b.position = city.beacon_points[i]
		b.citizen_rescued.connect(_on_citizen_rescued)
		add_child(b)
		beacons.append(b)


func _spawn_bot_wave(count: int) -> void:
	if city.spawn_points.is_empty():
		return
	for i in range(count):
		var bot := RogueBot.new()
		var sp := city.spawn_points[(bots.size() + i * 3) % city.spawn_points.size()]
		bot.position = sp
		bot.bot_destroyed.connect(_on_bot_destroyed)
		add_child(bot)
		bots.append(bot)
	_apply_tactics_to_bots()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_ai"):
		ai_enabled = not ai_enabled
		_apply_tactics_to_bots()
		hud.show_banner("OPENVINO AI ENABLED" if ai_enabled else "SCRIPTED BASELINE MODE")
		banner_timer = 2.0

	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0:
			hud.show_banner("")

	rescue_focus_recent = max(0.0, rescue_focus_recent - delta * 0.12)

	var active_pos := vehicle.global_position if player.in_vehicle else player.global_position
	var active_vel := vehicle.velocity if player.in_vehicle else player.velocity
	if player.in_vehicle:
		player.global_position = vehicle.global_position

	var nearest_beacon := _get_nearest_beacon(active_pos)
	for bot in bots:
		if is_instance_valid(bot):
			bot.target_pos = active_pos
			bot.target_vel = active_vel
			bot.beacon_pos = nearest_beacon

	# City stability slowly drops if many rogue bots are active
	city_stability = clamp(city_stability - float(bots.size()) * 0.12 * delta, 0.0, 100.0)

	# Respawn wave if needed
	spawn_timer += delta
	if spawn_timer >= 6.5 and bots.size() < 8:
		spawn_timer = 0.0
		_spawn_bot_wave(2)

	# Send OpenVINO telemetry every 0.25s
	ai_tick_timer += delta
	if ai_tick_timer >= 0.25:
		ai_tick_timer = 0.0
		_send_ai_telemetry(active_pos, active_vel, nearest_beacon)

	var fuel := vehicle.boost_fuel if player.in_vehicle else player.jetpack_fuel
	hud.update_player_stats(player.hp, fuel, player.in_vehicle, player.pulse_cooldown)
	hud.update_mission(rescued_count, bots_killed, city_stability, score)
	hud.update_ai_telemetry(ai_enabled, ov_connected, last_ai_data)


func _send_ai_telemetry(pos: Vector3, vel: Vector3, nearest_beacon: Vector3) -> void:
	if not ai_enabled or not ov_connected:
		return
	var speed_norm := clampf(vel.length() / 40.0, 0.0, 1.0)
	var jet_ratio := clampf(player.jetpack_time_recent, 0.0, 1.0)
	var veh_ratio := 1.0 if player.in_vehicle else 0.0
	var fire_norm := clampf(player.shots_fired_recent / 5.0, 0.0, 1.0)
	var nearest_bot_dist := 1.0
	for b in bots:
		if is_instance_valid(b):
			nearest_bot_dist = min(nearest_bot_dist, pos.distance_to(b.global_position) / 50.0)
	var bot_prox := clampf(1.0 - nearest_bot_dist, 0.0, 1.0)

	var features: Array[float] = [speed_norm, jet_ratio, veh_ratio, fire_norm, rescue_focus_recent, bot_prox]
	var chaos := 1.0 - (city_stability / 100.0)
	var bots_norm := clampf(float(bots.size()) / 10.0, 0.0, 1.0)
	var rel_x := clampf(pos.x / 100.0, -1.0, 1.0)
	var rel_z := clampf(pos.z / 100.0, -1.0, 1.0)
	var beacon_dist := clampf(pos.distance_to(nearest_beacon) / 100.0, 0.0, 1.0)
	var hp_norm := clampf(player.hp / player.max_hp, 0.0, 1.0)

	var context: Array[float] = [chaos, bots_norm, rel_x, rel_z, beacon_dist, hp_norm]
	ov_client.send_telemetry(features, context, "AUTO")


func _on_tactics_updated(data: Dictionary) -> void:
	last_ai_data = data
	_apply_tactics_to_bots()


func _on_ov_connection_changed(is_conn: bool) -> void:
	ov_connected = is_conn


func _apply_tactics_to_bots() -> void:
	for i in range(bots.size()):
		var bot := bots[i]
		if not is_instance_valid(bot):
			continue
		if not ai_enabled or last_ai_data.is_empty():
			bot.set_role(RogueBot.Role.SCRIPTED)
			continue
		var t: Dictionary = last_ai_data.get("tactics", {})
		var w_int := float(t.get("intercept", 0.25))
		var w_flk := float(t.get("flank", 0.25))
		var w_amb := float(t.get("ambush_beacon", 0.25))
		var w_swm := float(t.get("swarm", 0.25))

		# Distribute squad roles proportionally to OpenVINO tactical weights
		var slot := i % 4
		if slot == 0 and w_int >= 0.45:
			bot.set_role(RogueBot.Role.INTERCEPT)
		elif slot == 1 and w_flk >= 0.45:
			bot.set_role(RogueBot.Role.FLANK)
		elif slot == 2 and w_amb >= 0.45:
			bot.set_role(RogueBot.Role.AMBUSH_BEACON)
		elif w_swm >= 0.55:
			bot.set_role(RogueBot.Role.SWARM)
		else:
			bot.set_role(RogueBot.Role.INTERCEPT if w_int >= w_flk else RogueBot.Role.FLANK)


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
	for b in bots:
		if is_instance_valid(b) and b.global_position.distance_to(origin) <= 14.0:
			b.take_damage(55.0)
	hud.show_banner("EMP PULSE WAVE DISCHARGED!")
	banner_timer = 1.5


func _on_citizen_rescued(beacon: RescueBeacon) -> void:
	rescued_count += 1
	score += 250
	city_stability = min(100.0, city_stability + 15.0)
	player.hp = min(player.max_hp, player.hp + 20.0)
	rescue_focus_recent = min(1.0, rescue_focus_recent + 0.55)
	hud.show_banner("CITIZEN RESCUED! +250 PTS | +15% STABILITY")
	banner_timer = 2.2
	# Relocate beacon to a new plaza
	if not city.beacon_points.is_empty():
		beacon.position = city.beacon_points[randi() % city.beacon_points.size()]


func _on_bot_destroyed(bot: RogueBot) -> void:
	bots.erase(bot)
	bots_killed += 1
	score += 100
	city_stability = min(100.0, city_stability + 3.0)


func _get_nearest_beacon(from_pos: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var best_d := 99999.0
	for b in beacons:
		if is_instance_valid(b):
			var d := from_pos.distance_to(b.global_position)
			if d < best_d:
				best_d = d
				best = b.global_position
	return best
