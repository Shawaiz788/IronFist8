class_name SoundEngine
extends Node

const SAMPLE_RATE := 22050

var _sounds: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var muted: bool = false

func _ready() -> void:
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_pool.append(p)
	_generate_all_sfx()

func play(sfx_name: String, pitch_jitter: float = 0.06) -> void:
	if muted or not _sounds.has(sfx_name):
		return
	var player := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	player.stream = _sounds[sfx_name]
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()

func _generate_all_sfx() -> void:
	_sounds["light_hit"] = _synth_impact(0.11, 180.0, 55.0, 0.55)
	_sounds["heavy_hit"] = _synth_impact(0.24, 150.0, 34.0, 0.85)
	_sounds["electric"] = _synth_electric(0.26, 520.0, 1450.0)
	_sounds["electric_hit"] = _synth_electric(0.32, 220.0, 1280.0)
	_sounds["block"] = _synth_tone_burst(0.10, 620.0, 290.0, 0.45, true)
	_sounds["power_crush"] = _synth_tone_burst(0.22, 420.0, 160.0, 0.75, true)
	_sounds["whoosh"] = _synth_noise(0.09, 0.25)
	_sounds["grab"] = _synth_impact(0.16, 125.0, 48.0, 0.55)
	_sounds["wall_splat"] = _synth_impact(0.32, 110.0, 28.0, 0.95)
	_sounds["land"] = _synth_impact(0.12, 95.0, 38.0, 0.4)
	_sounds["heat_burst"] = _synth_cinematic_boom(0.45, 95.0, 340.0)
	_sounds["rage_on"] = _synth_tone_burst(0.35, 110.0, 220.0, 0.6, false)
	_sounds["rage_art"] = _synth_cinematic_boom(0.60, 75.0, 480.0)
	_sounds["round_start"] = _synth_tone_burst(0.45, 440.0, 440.0, 0.45, false)
	_sounds["fight"] = _synth_tone_burst(0.30, 660.0, 330.0, 0.65, false)
	_sounds["ko"] = _synth_cinematic_boom(0.75, 68.0, 180.0)
	_sounds["ui_click"] = _synth_tone_burst(0.05, 880.0, 1240.0, 0.28, false)

func _build_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav

func _synth_impact(dur: float, f_start: float, f_end: float, noise_amt: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := pow(1.0 - t, 2.2)
		var freq := lerpf(f_start, f_end, pow(t, 0.5))
		phase += TAU * freq / float(SAMPLE_RATE)
		var body := sin(phase) * 0.78
		var crack := randf_range(-1.0, 1.0) * noise_amt * pow(1.0 - t, 3.8)
		buf[i] = clampf((body + crack) * env * 1.15, -1.0, 1.0)
	return _build_wav(buf)

func _synth_electric(dur: float, f_lo: float, f_hi: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase1 := 0.0
	var phase2 := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := pow(1.0 - t, 1.6)
		var freq := lerpf(f_lo, f_hi, t) + sin(t * 90.0) * 140.0
		phase1 += TAU * freq / float(SAMPLE_RATE)
		phase2 += TAU * (95.0 * (1.0 - t * 0.5)) / float(SAMPLE_RATE)
		var zap := (1.0 if sin(phase1) > 0.0 else -1.0) * 0.35
		var sub := sin(phase2) * 0.55
		var crackle := randf_range(-1.0, 1.0) * (0.45 if (i % 7 < 3) else 0.1)
		buf[i] = clampf((zap + sub + crackle) * env, -1.0, 1.0)
	return _build_wav(buf)

func _synth_tone_burst(dur: float, f_start: float, f_end: float, amp: float, metallic: bool) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var p1 := 0.0
	var p2 := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := pow(1.0 - t, 1.8)
		var f := lerpf(f_start, f_end, t)
		p1 += TAU * f / float(SAMPLE_RATE)
		p2 += TAU * (f * (1.47 if metallic else 2.0)) / float(SAMPLE_RATE)
		var sig := sin(p1) * 0.65 + sin(p2) * 0.35
		buf[i] = clampf(sig * env * amp, -1.0, 1.0)
	return _build_wav(buf)

func _synth_noise(dur: float, amp: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var prev := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := sin(t * PI)
		var n := randf_range(-1.0, 1.0)
		prev = lerpf(prev, n, 0.35)
		buf[i] = clampf(prev * env * amp, -1.0, 1.0)
	return _build_wav(buf)

func _synth_cinematic_boom(dur: float, bass_freq: float, shimmer_freq: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var p_bass := 0.0
	var p_shim := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := pow(1.0 - t, 1.5)
		p_bass += TAU * lerpf(bass_freq * 1.4, bass_freq * 0.45, t) / float(SAMPLE_RATE)
		p_shim += TAU * lerpf(shimmer_freq, shimmer_freq * 1.6, t) / float(SAMPLE_RATE)
		var sig := sin(p_bass) * 0.72 + sin(p_shim) * 0.22 * (1.0 - t) + randf_range(-1.0, 1.0) * 0.2 * pow(1.0 - t, 4.0)
		buf[i] = clampf(sig * env * 1.1, -1.0, 1.0)
	return _build_wav(buf)
