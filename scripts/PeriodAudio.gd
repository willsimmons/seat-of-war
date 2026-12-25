class_name PeriodAudio
extends Node

## Offline procedural Civil War audio synthesizer using Godot AudioStreamWAV
## Generates telegraph clicks, snare drum rolls, cavalry bugle calls, cannonades,
## musket volleys, and mournful Ken Burns parlor fiddle chords with zero external assets.

var muted: bool = false
var _sample_rate: int = 22050
var _streams: Dictionary = {}

func _ready() -> void:
	_streams["telegraph"] = _gen_telegraph()
	_streams["snare"] = _gen_snare_roll()
	_streams["bugle"] = _gen_bugle_call()
	_streams["cannon"] = _gen_cannonade()
	_streams["volley"] = _gen_musket_volley()
	_streams["fiddle"] = _gen_fiddle_chord()

func toggle_mute() -> bool:
	muted = not muted
	return muted

func play_sound(key: String) -> void:
	if muted or not _streams.has(key):
		return
	var player := AudioStreamPlayer.new()
	player.stream = _streams[key]
	player.volume_db = -8.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _pack_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = _sample_rate
	wav.stereo = false
	wav.data = data
	return wav

func _gen_telegraph() -> AudioStreamWAV:
	var n := int(_sample_rate * 0.05)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t := float(i) / float(_sample_rate)
		var env := exp(-t * 65.0)
		var freq := lerpf(1180.0, 420.0, t / 0.05)
		s[i] = sin(TAU * freq * t) * env * 0.35
	return _pack_wav(s)

func _gen_snare_roll() -> AudioStreamWAV:
	var dur := 0.42
	var n := int(_sample_rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1861
	var hits := [0.0, 0.09, 0.17, 0.26, 0.34]
	for h in hits:
		var start := int(h * _sample_rate)
		var len_h := int(0.06 * _sample_rate)
		for j in range(len_h):
			var idx := start + j
			if idx >= n:
				break
			var env := exp(-float(j) / float(len_h) * 3.8)
			s[idx] = clampf(s[idx] + (rng.randf() * 2.0 - 1.0) * env * 0.35, -1.0, 1.0)
	return _pack_wav(s)

func _gen_bugle_call() -> AudioStreamWAV:
	var dur := 0.92
	var n := int(_sample_rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var notes := [[392.0, 0.0, 0.14], [523.25, 0.15, 0.14], [659.25, 0.30, 0.16], [783.99, 0.48, 0.38]]
	for note in notes:
		var freq: float = note[0]
		var st := int(float(note[1]) * _sample_rate)
		var ln := int(float(note[2]) * _sample_rate)
		for j in range(ln):
			var idx := st + j
			if idx >= n:
				break
			var t := float(j) / float(_sample_rate)
			var env := minf(1.0, t / 0.025) * exp(-t * 3.5)
			var wave := sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 2.0 * t) * 0.25 + sin(TAU * freq * 3.0 * t) * 0.10
			s[idx] = clampf(s[idx] + wave * env * 0.28, -1.0, 1.0)
	return _pack_wav(s)

func _gen_cannonade() -> AudioStreamWAV:
	var dur := 0.55
	var n := int(_sample_rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1862
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(_sample_rate)
		var noise := rng.randf() * 2.0 - 1.0
		lp = lp * 0.92 + noise * 0.08
		var boom := sin(TAU * lerpf(95.0, 38.0, t / dur) * t) * 0.45
		var env := exp(-t * 5.8)
		s[i] = clampf((lp * 2.2 + boom) * env * 0.65, -1.0, 1.0)
	return _pack_wav(s)

func _gen_musket_volley() -> AudioStreamWAV:
	var dur := 0.28
	var n := int(_sample_rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1863
	for off in [0.0, 0.035, 0.075, 0.12]:
		var st := int(off * _sample_rate)
		var ln := int(0.09 * _sample_rate)
		for j in range(ln):
			var idx := st + j
			if idx >= n:
				break
			var env := exp(-float(j) / float(ln) * 4.5)
			s[idx] = clampf(s[idx] + (rng.randf() * 2.0 - 1.0) * env * 0.30, -1.0, 1.0)
	return _pack_wav(s)

func _gen_fiddle_chord() -> AudioStreamWAV:
	var dur := 1.9
	var n := int(_sample_rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var freqs := [293.66, 440.0, 587.33]
	for i in range(n):
		var t := float(i) / float(_sample_rate)
		var env := minf(1.0, t / 0.40) * exp(-maxf(0.0, t - 0.35) * 1.65)
		var vib := 1.0 + sin(TAU * 4.8 * t) * 0.004
		var v := 0.0
		for f in freqs:
			v += sin(TAU * f * vib * t) * 0.55 + sin(TAU * f * 2.0 * vib * t) * 0.18
		s[i] = clampf(v / float(freqs.size()) * env * 0.24, -1.0, 1.0)
	return _pack_wav(s)
