extends Node
class_name SoundFX

const SAMPLE_RATE := 22050
static var _cache: Dictionary = {}


static func play(parent: Node, sfx_name: String, volume_db: float = -8.0) -> void:
	if not _cache.has(sfx_name):
		_cache[sfx_name] = _build_wav(sfx_name)
	var player := AudioStreamPlayer.new()
	player.stream = _cache[sfx_name]
	player.volume_db = volume_db
	parent.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


static func _build_wav(sfx_name: String) -> AudioStreamWAV:
	var duration := 0.14
	var f0 := 520.0
	var f1 := 220.0
	var noise_mix := 0.15

	match sfx_name:
		"pulse":
			duration = 0.09; f0 = 640.0; f1 = 210.0; noise_mix = 0.38
		"shotgun":
			duration = 0.24; f0 = 280.0; f1 = 65.0; noise_mix = 0.78
		"rail":
			duration = 0.24; f0 = 1280.0; f1 = 180.0; noise_mix = 0.25
		"rocket":
			duration = 0.22; f0 = 260.0; f1 = 75.0; noise_mix = 0.55
		"explosion":
			duration = 0.38; f0 = 140.0; f1 = 35.0; noise_mix = 0.85
		"jump":
			duration = 0.12; f0 = 180.0; f1 = 420.0; noise_mix = 0.08
		"pickup":
			duration = 0.16; f0 = 540.0; f1 = 980.0; noise_mix = 0.0
		"hit":
			duration = 0.15; f0 = 190.0; f1 = 80.0; noise_mix = 0.45

	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * (1.0 - t)
		var tone := sin(phase) * (1.0 - noise_mix) + randf_range(-1.0, 1.0) * noise_mix
		var sample := clampi(int(tone * env * 22000.0), -32768, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav
