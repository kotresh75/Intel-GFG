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

const TEXT_DARK := Color(0.10, 0.16, 0.20)
const ACCENT_TEAL := Color(0.08, 0.50, 0.42)
const ACCENT_AMBER := Color(0.75, 0.45, 0.08)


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
	stats_label.text = "GUARDIAN PROTOCOL\nENERGY: 100 | FUEL: 100%\nMODE: ON-FOOT"
	left_panel.add_child(stats_label)

	var mid_panel := _make_panel(0.5, 0.0, 0.5, 0.0, -170, 16, 170, 105)
	mission_label = Label.new()
	mission_label.modulate = TEXT_DARK
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_label.text = "SOLAR RINGS: 0\nGRID CHARGE: 0%"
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
	directive_label.text = "WORLD AI: STANDING BY"
	vbox.add_child(directive_label)

	var bot_panel := _make_panel(0.0, 1.0, 0.0, 1.0, 16, -110, 680, -16)
	controls_label = Label.new()
	controls_label.modulate = TEXT_DARK
	controls_label.text = "WASD: Move/Drive | Space: Jump | Shift: Sprint/Boost | LMB: Pulse | RMB: Mouse Look\nE: Eco-Cruiser | Q: Wave | V: Switch Character | C: Camera | R: Reset | F5: Restart | Esc/P: Pause | Tab: AI"
	bot_panel.add_child(controls_label)

	# Pause overlay with soft dim backdrop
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

	banner_label = Label.new()
	banner_label.anchor_left = 0.5
	banner_label.anchor_top = 0.2
	banner_label.anchor_right = 0.5
	banner_label.anchor_bottom = 0.2
	banner_label.offset_left = -280
	banner_label.offset_right = 280
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.modulate = Color(0.12, 0.35, 0.22)
	banner_label.text = ""
	add_child(banner_label)


func update_player_stats(hp: float, fuel: float, in_vehicle: bool, pulse_cd: float) -> void:
	var mode_str := "ECO-CRUISER" if in_vehicle else "ON-FOOT"
	var pulse_str := "READY (Q)" if pulse_cd <= 0.05 else "%.1fs" % pulse_cd
	var extra_str := " | BOOST: %d%%" % int(fuel) if in_vehicle else ""
	stats_label.text = "GUARDIAN PROTOCOL\nVITALITY: %d/100%s\nMODE: %s\nENERGY WAVE: %s" % [
		int(hp), extra_str, mode_str, pulse_str
	]


func update_mission(rings_collected: int, grid_charge: float, score: int) -> void:
	mission_label.text = "SCORE: %d\nSOLAR RINGS: %d\nCLEAN GRID: %d%%" % [
		score, rings_collected, int(grid_charge)
	]


func update_ai_telemetry(ai_enabled: bool, connected: bool, data: Dictionary) -> void:
	if not ai_enabled:
		ai_label.text = "WORLD MODE: STATIC RINGS (BASELINE)\nPress [TAB] to enable Intel OpenVINO"
		directive_label.modulate = ACCENT_AMBER
		directive_label.text = "ADAPTIVE WORLD: PAUSED"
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
	ai_label.text = "INTEL OPENVINO [%s] | %.2f ms\nPLAYSTYLE: %s\nSPD:%.2f AIR:%.2f PRK:%.2f EXP:%.2f" % [
		dev,
		lat,
		style,
		float(t.get("intercept", 0.0)),
		float(t.get("flank", 0.0)),
		float(t.get("ambush_beacon", 0.0)),
		float(t.get("swarm", 0.0)),
	]
	directive_label.modulate = ACCENT_TEAL
	directive_label.text = "ADAPTING WORLD FOR: %s" % style


func show_banner(msg: String) -> void:
	banner_label.text = msg


func set_paused(is_paused: bool) -> void:
	pause_backdrop.visible = is_paused
	pause_panel.visible = is_paused
