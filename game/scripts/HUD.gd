extends CanvasLayer
class_name CyberHUD

signal resume_requested
signal reset_pos_requested
signal restart_requested
signal toggle_ai_requested
signal switch_character_requested
signal quit_requested

var stats_label: Label
var mission_label: Label
var ai_label: Label
var directive_label: Label
var controls_label: Label
var banner_label: Label
var pause_backdrop: ColorRect
var pause_panel: PanelContainer
var game_over_panel: PanelContainer
var radar: RadarView
var crosshair: CrosshairView
var sniper_scope: SniperScopeView
var damage_flash: ColorRect


class SniperScopeView extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var rad := minf(size.x, size.y) * 0.42
		draw_arc(c, rad, 0.0, TAU, 72, Color(0.05, 0.08, 0.10, 0.96), 44.0)
		draw_arc(c, rad - 20.0, 0.0, TAU, 72, Color(0.12, 0.85, 0.65, 0.9), 2.5)
		draw_line(Vector2(c.x - rad, c.y), Vector2(c.x + rad, c.y), Color(0.08, 0.12, 0.14, 0.85), 1.5)
		draw_line(Vector2(c.x, c.y - rad), Vector2(c.x, c.y + rad), Color(0.08, 0.12, 0.14, 0.85), 1.5)
		draw_circle(c, 3.0, Color(1.0, 0.25, 0.25))
var weapon_label_str := "1: ASSAULT RIFLE"


class CrosshairView extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var col := Color(0.08, 0.52, 0.44, 0.92)
		draw_line(c + Vector2(-10, 0), c + Vector2(-3, 0), col, 2.2)
		draw_line(c + Vector2(3, 0), c + Vector2(10, 0), col, 2.2)
		draw_line(c + Vector2(0, -10), c + Vector2(0, -3), col, 2.2)
		draw_line(c + Vector2(0, 3), c + Vector2(0, 10), col, 2.2)
		draw_circle(c, 2.0, Color(0.95, 0.72, 0.12))

const TEXT_DARK := Color(0.10, 0.16, 0.20)
const ACCENT_TEAL := Color(0.08, 0.50, 0.42)
const ACCENT_AMBER := Color(0.75, 0.45, 0.08)


class RadarView extends Control:
	var player_pos := Vector3.ZERO
	var vehicle_pos := Vector3.ZERO
	var ring_positions: Array[Vector3] = []
	var unit_entries: Array = []

	func _draw() -> void:
		var center := size * 0.5
		var rad := minf(size.x, size.y) * 0.46
		draw_circle(center, rad, Color(0.95, 0.98, 0.97, 0.86))
		draw_arc(center, rad, 0.0, TAU, 48, Color(0.18, 0.64, 0.48, 0.9), 2.0)
		draw_arc(center, rad * 0.5, 0.0, TAU, 36, Color(0.18, 0.64, 0.48, 0.25), 1.0)

		var map_scale := rad / 95.0
		for rp in ring_positions:
			var p := center + Vector2(rp.x - player_pos.x, rp.z - player_pos.z) * map_scale
			if p.distance_to(center) <= rad - 4.0:
				draw_circle(p, 4.0, Color(0.95, 0.72, 0.12))

		var vp := center + Vector2(vehicle_pos.x - player_pos.x, vehicle_pos.z - player_pos.z) * map_scale
		if vp.distance_to(center) <= rad - 4.0:
			draw_rect(Rect2(vp - Vector2(4, 4), Vector2(8, 8)), Color(0.15, 0.52, 0.92))

		for u in unit_entries:
			var upos: Vector3 = u[0]
			var ucol: Color = u[1]
			var p := center + Vector2(upos.x - player_pos.x, upos.z - player_pos.z) * map_scale
			if p.distance_to(center) <= rad - 4.0:
				draw_circle(p, 4.5, ucol)

		draw_circle(center, 5.0, Color(0.08, 0.55, 0.45))


func _ready() -> void:
	_build_ui()


func _make_panel(anchor_left: float, anchor_top: float, anchor_right: float, anchor_bottom: float, offset_l: float, offset_t: float, offset_r: float, offset_b: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = anchor_left
	panel.anchor_top = anchor_top
	panel.anchor_right = anchor_right
	panel.anchor_bottom = anchor_bottom
	panel.offset_left = offset_l
	panel.offset_top = offset_t
	panel.offset_right = offset_r
	panel.offset_bottom = offset_b

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.96, 0.98, 0.97, 0.88)
	style.border_color = Color(0.18, 0.64, 0.48, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	return panel


func _build_ui() -> void:
	var left_panel := _make_panel(0.0, 0.0, 0.0, 0.0, 16, 16, 330, 155)
	stats_label = Label.new()
	stats_label.modulate = TEXT_DARK
	stats_label.text = "ECHOSTRIKE 3D\nVITALITY: 100/100\nMODE: ON-FOOT"
	left_panel.add_child(stats_label)

	var mid_panel := _make_panel(0.5, 0.0, 0.5, 0.0, -175, 16, 175, 112)
	mission_label = Label.new()
	mission_label.modulate = TEXT_DARK
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_label.text = "WAVE 1 | SCORE: 0\nUNITS: 0 | RINGS: 0"
	mid_panel.add_child(mission_label)

	var right_panel := _make_panel(1.0, 0.0, 1.0, 0.0, -400, 16, -16, 210)
	var vbox := VBoxContainer.new()
	right_panel.add_child(vbox)

	ai_label = Label.new()
	ai_label.modulate = TEXT_DARK
	ai_label.text = "INTEL OPENVINO: CONNECTING...\nLATENCY: -- ms | STYLE: --"
	vbox.add_child(ai_label)

	directive_label = Label.new()
	directive_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	directive_label.modulate = ACCENT_TEAL
	directive_label.text = "SQUAD AI: STANDING BY"
	vbox.add_child(directive_label)

	var bot_panel := _make_panel(0.0, 1.0, 0.0, 1.0, 16, -110, 680, -16)
	controls_label = Label.new()
	controls_label.modulate = TEXT_DARK
	controls_label.text = "WASD: Move/Drive | Space: Jump | Shift: Sprint/Boost | LMB: Fire/Melee | RMB: Scope (Rifle/Sniper)\n1-5 / Wheel: Weapon | F: 1st/3rd POV | E: Eco-Cruiser | Q: Wave | V: Character | R: Reset | Esc/P: Pause | Tab: AI"
	bot_panel.add_child(controls_label)

	# Bottom-right Live AI Radar
	radar = RadarView.new()
	radar.anchor_left = 1.0
	radar.anchor_top = 1.0
	radar.anchor_right = 1.0
	radar.anchor_bottom = 1.0
	radar.offset_left = -182
	radar.offset_top = -182
	radar.offset_right = -16
	radar.offset_bottom = -16
	add_child(radar)

	# Center Doom/Quake Crosshair
	crosshair = CrosshairView.new()
	crosshair.anchor_left = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -16
	crosshair.offset_top = -16
	crosshair.offset_right = 16
	crosshair.offset_bottom = 16
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)

	sniper_scope = SniperScopeView.new()
	sniper_scope.set_anchors_preset(Control.PRESET_FULL_RECT)
	sniper_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sniper_scope.visible = false
	add_child(sniper_scope)

	# Doom-style red damage flash overlay
	damage_flash = ColorRect.new()
	damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_flash.color = Color(0.95, 0.12, 0.12, 0.0)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(damage_flash)

	banner_label = Label.new()
	banner_label.anchor_left = 0.5
	banner_label.anchor_top = 0.2
	banner_label.anchor_right = 0.5
	banner_label.anchor_bottom = 0.2
	banner_label.offset_left = -300
	banner_label.offset_right = 300
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.modulate = Color(0.10, 0.32, 0.20)
	banner_label.text = ""
	add_child(banner_label)

	pause_backdrop = ColorRect.new()
	pause_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_backdrop.color = Color(0.92, 0.96, 0.95, 0.45)
	pause_backdrop.visible = false
	pause_backdrop.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_backdrop)

	pause_panel = _make_panel(0.5, 0.5, 0.5, 0.5, -170, -185, 170, 185)
	pause_panel.visible = false
	pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var p_box := VBoxContainer.new()
	p_box.add_theme_constant_override("separation", 10)
	pause_panel.add_child(p_box)

	var p_title := Label.new()
	p_title.modulate = TEXT_DARK
	p_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_title.text = "GAME PAUSED"
	p_box.add_child(p_title)

	for btn_cfg in [
		["Resume (Esc / P)", "resume"],
		["Switch Character (V)", "switch_char"],
		["Toggle OpenVINO AI (Tab)", "toggle_ai"],
		["Reset Position (R)", "reset"],
		["Restart World (F5)", "restart"],
		["Quit Game", "quit"],
	]:
		var btn := Button.new()
		btn.text = btn_cfg[0]
		var action_name: String = btn_cfg[1]
		btn.pressed.connect(func() -> void:
			if action_name == "resume":
				resume_requested.emit()
			elif action_name == "switch_char":
				switch_character_requested.emit()
			elif action_name == "toggle_ai":
				toggle_ai_requested.emit()
			elif action_name == "reset":
				reset_pos_requested.emit()
			elif action_name == "restart":
				restart_requested.emit()
			elif action_name == "quit":
				quit_requested.emit()
		)
		p_box.add_child(btn)

	game_over_panel = _make_panel(0.5, 0.5, 0.5, 0.5, -170, -90, 170, 90)
	game_over_panel.visible = false
	game_over_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var go_box := VBoxContainer.new()
	go_box.add_theme_constant_override("separation", 12)
	game_over_panel.add_child(go_box)

	var go_title := Label.new()
	go_title.modulate = Color(0.75, 0.15, 0.15)
	go_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_title.text = "MISSION FAILED\nPress F5 or click Restart"
	go_box.add_child(go_title)

	var go_btn := Button.new()
	go_btn.text = "Restart Game (F5)"
	go_btn.pressed.connect(func() -> void: restart_requested.emit())
	go_box.add_child(go_btn)


func update_player_stats(hp: float, armor: float, fuel: float, in_vehicle: bool, pulse_cd: float) -> void:
	var mode_str := "ECO-CRUISER (RAM READY)" if in_vehicle else weapon_label_str
	var pulse_str := "READY (Q)" if pulse_cd <= 0.05 else "%.1fs" % pulse_cd
	var extra_str := " | BOOST: %d%%" % int(fuel) if in_vehicle else ""
	stats_label.text = "ECHOSTRIKE 3D\nHP: %d | ARMOR: %d%s\nWEAPON/MODE: %s\nENERGY WAVE: %s" % [
		int(hp), int(armor), extra_str, mode_str, pulse_str
	]


func set_sniper_scope(active: bool) -> void:
	sniper_scope.visible = active
	crosshair.visible = not active


func set_weapon_label(w_name: String) -> void:
	weapon_label_str = w_name


func trigger_damage_flash() -> void:
	damage_flash.color.a = 0.35
	var tw := damage_flash.create_tween()
	tw.tween_property(damage_flash, "color:a", 0.0, 0.22)


func update_mission(wave: int, defeated: int, rings_collected: int, score: int) -> void:
	mission_label.text = "WAVE %d | SCORE: %d\nDEFEATED: %d | SOLAR RINGS: %d" % [
		wave, score, defeated, rings_collected
	]


func update_radar(p_pos: Vector3, v_pos: Vector3, r_pos: Array[Vector3], units: Array) -> void:
	radar.player_pos = p_pos
	radar.vehicle_pos = v_pos
	radar.ring_positions = r_pos
	radar.unit_entries = units
	radar.queue_redraw()


func update_ai_telemetry(ai_enabled: bool, connected: bool, data: Dictionary) -> void:
	if not ai_enabled:
		ai_label.text = "AI MODE: SCRIPTED CHASE (BASELINE)\nPress [TAB] to enable Intel OpenVINO"
		directive_label.modulate = ACCENT_AMBER
		directive_label.text = "SQUAD AI: NAIVE STRAIGHT-LINE PURSUIT"
		return

	if not connected:
		ai_label.text = "INTEL OPENVINO: RECONNECTING...\nws://127.0.0.1:8000/infer"
		directive_label.modulate = ACCENT_AMBER
		directive_label.text = "WAITING FOR LOCAL PYTHON SERVER"
		return

	var dev := str(data.get("device", "AUTO"))
	var lat := float(data.get("latency_ms", 0.0))
	var style := str(data.get("playstyle", "GUARDIAN"))
	var t: Dictionary = data.get("tactics", {})
	ai_label.text = "INTEL OPENVINO [%s] | %.2f ms\nPLAYSTYLE: %s\nINT:%.2f FLK:%.2f GRD:%.2f SWM:%.2f" % [
		dev,
		lat,
		style,
		float(t.get("intercept", 0.0)),
		float(t.get("flank", 0.0)),
		float(t.get("ambush_beacon", 0.0)),
		float(t.get("swarm", 0.0)),
	]
	directive_label.modulate = ACCENT_TEAL
	directive_label.text = str(data.get("directive", "ADAPTIVE SQUAD TACTICS ACTIVE"))


func show_banner(msg: String) -> void:
	banner_label.text = msg


func set_paused(is_paused: bool) -> void:
	pause_backdrop.visible = is_paused
	pause_panel.visible = is_paused


func show_game_over() -> void:
	pause_backdrop.visible = true
	game_over_panel.visible = true
