extends Node
class_name OpenVINOClient

signal tactics_updated(data: Dictionary)
signal connection_changed(connected: bool)

const SERVER_URL := "ws://127.0.0.1:8000/infer"

var ws := WebSocketPeer.new()
var connected := false
var reconnect_timer := 0.0


func _ready() -> void:
	_connect_ws()


func _connect_ws() -> void:
	ws = WebSocketPeer.new()
	ws.connect_to_url(SERVER_URL)


func _process(delta: float) -> void:
	ws.poll()
	var state := ws.get_ready_state()

	if state == WebSocketPeer.STATE_OPEN:
		if not connected:
			connected = true
			connection_changed.emit(true)
		while ws.get_available_packet_count() > 0:
			var raw := ws.get_packet().get_string_from_utf8()
			var parsed = JSON.parse_string(raw)
			if typeof(parsed) == TYPE_DICTIONARY:
				tactics_updated.emit(parsed)
	elif state == WebSocketPeer.STATE_CLOSED:
		if connected:
			connected = false
			connection_changed.emit(false)
		reconnect_timer += delta
		if reconnect_timer >= 2.0:
			reconnect_timer = 0.0
			_connect_ws()


func send_telemetry(features: Array[float], context: Array[float], preferred_device: String = "AUTO") -> void:
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	var payload := {
		"device": preferred_device,
		"features": features,
		"context": context,
	}
	ws.send_text(JSON.stringify(payload))
