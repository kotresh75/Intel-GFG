extends CanvasLayer
class_name CyberHUD

var stats_label: Label
var mission_label: Label
var ai_label: Label
var directive_label: Label
var controls_label: Label
var banner_label: Label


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
	style.bg_color = Color(0.04, 0.07, 0.14, 0.82)
	style.border_color = Color(0.0, 0.85, 1.0, 0.75)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	return panel


func _build_ui() -> void:
	# Top-left: Hero / Vehicle stats
	var left_panel := _make_panel(0.0, 0.0, 0.0, 0.0, 16, 16, 330, 155)
	stats_label = Label.new()
	stats_label.text = "GUARDIAN PROTOCOL\nHP: 100 | FUEL: 100%\nMODE: ON-FOOT"
	left_panel.add_child(stats_label)

	# Top-center: Mission status
	var mid_panel := _make_panel(0.5, 0.0, 0.5, 0.0, -170, 16, 170, 105)
	mission_label = Label.new()
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_label.text = "RESCUED: 0 | BOTS: 0\nCITY STABILITY: 100%"
	mid_panel.add_child(mission_label)

	# Top-right: Intel OpenVINO Telemetry
	var right_panel := _make_panel(1.0, 0.0, 1.0, 0.0, -400, 16, -16, 215)
	var vbox := VBoxContainer.new()
	right_panel.add_child(vbox)

	ai_label = Label.new()
	ai_label.text = "INTEL OPENVINO: CONNECTING...\nLATENCY: -- ms | STYLE: --"
	vbox.add_child(ai_label)

	directive_label = Label.new()
	directive_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	directive_label.modulate = Color(0.2, 0.95, 1.0)
	directive_label.text = "DIRECTIVE: STANDING BY"
	vbox.add_child(directive_label)

	# Bottom-left: Controls
	var bot_panel := _make_panel(0.0, 1.0, 0.0, 1.0, 16, -96, 560, -16)
	controls_label = Label.new()
	controls_label.text = "WASD: Move/Drive | Space: Jump/Jetpack | Shift: Boost | LMB: EMP | RMB: Mouse Look\nE: Enter/Exit Cyber-Cruiser | Q: EMP Pulse | Tab: Toggle OpenVINO AI vs Scripted"
	bot_panel.add_child(controls_label)

	# Center banner for events / game over
	banner_label = Label.new()
	banner_label.anchor_left = 0.5
	banner_label.anchor_top = 0.2
	banner_label.anchor_right = 0.5
	banner_label.anchor_bottom = 0.2
	banner_label.offset_left = -260
	banner_label.offset_right = 260
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.modulate = Color(1.0, 0.9, 0.25)
	banner_label.text = ""
	add_child(banner_label)


func update_player_stats(hp: float, fuel: float, in_vehicle: bool, pulse_cd: float) -> void:
	var mode_str := "CYBER-CRUISER (RAM READY)" if in_vehicle else "ON-FOOT + JETPACK"
	var pulse_str := "READY (Q)" if pulse_cd <= 0.05 else "%.1fs" % pulse_cd
	stats_label.text = "GUARDIAN PROTOCOL\nHP: %d/100 | FUEL: %d%%\nMODE: %s\nEMP PULSE: %s" % [
		int(hp), int(fuel), mode_str, pulse_str
	]


func update_mission(rescued: int, bots_killed: int, stability: float, score: int) -> void:
	mission_label.text = "SCORE: %d\nRESCUED: %d | NEUTRALIZED: %d\nCITY STABILITY: %d%%" % [
		score, rescued, bots_killed, int(stability)
	]


func update_ai_telemetry(ai_enabled: bool, connected: bool, data: Dictionary) -> void:
	if not ai_enabled:
		ai_label.text = "AI MODE: SCRIPTED CHASE (BASELINE)\nPress [TAB] to enable Intel OpenVINO"
		directive_label.modulate = Color(1.0, 0.55, 0.25)
		directive_label.text = "DIRECTIVE: NAIVE STRAIGHT-LINE PURSUIT"
		return

	if not connected:
		ai_label.text = "INTEL OPENVINO: RECONNECTING...\nws://127.0.0.1:8000/infer"
		directive_label.modulate = Color(1.0, 0.85, 0.25)
		directive_label.text = "DIRECTIVE: WAITING FOR PYTHON SERVER"
		return

	var dev := str(data.get("device", "AUTO"))
	var lat := float(data.get("latency_ms", 0.0))
	var style := str(data.get("playstyle", "GUARDIAN"))
	var t: Dictionary = data.get("tactics", {})
	ai_label.text = "INTEL OPENVINO [%s] | %.2f ms\nPLAYSTYLE: %s\nINT:%.2f FLK:%.2f AMB:%.2f SWM:%.2f" % [
		dev,
		lat,
		style,
		float(t.get("intercept", 0.0)),
		float(t.get("flank", 0.0)),
		float(t.get("ambush_beacon", 0.0)),
		float(t.get("swarm", 0.0)),
	]
	directive_label.modulate = Color(0.2, 0.95, 1.0)
	directive_label.text = str(data.get("directive", "ADAPTIVE TACTICS ACTIVE"))


func show_banner(msg: String) -> void:
	banner_label.text = msg
