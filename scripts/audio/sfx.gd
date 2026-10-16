extends Node
## Autoload "Sfx": tiny synthesized sound effects (no audio files needed).

const RATE := 22050
const VOICES := 8

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_track := ""
var _music_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -12.0
	add_child(_music)
	_streams = {
		"drill": _make([[0.06, 90.0, 70.0, 0.35, 0.7]]),
		"break_soft": _make([[0.09, 220.0, 120.0, 0.5, 0.5]]),
		"break_hard": _make([[0.14, 140.0, 60.0, 0.6, 0.6]]),
		"pickup": _make([[0.07, 880.0, 880.0, 0.35, 0.0], [0.11, 1320.0, 1320.0, 0.35, 0.0]]),
		"curio": _make([[0.08, 660.0, 660.0, 0.3, 0.0], [0.08, 990.0, 990.0, 0.3, 0.0], [0.14, 1320.0, 1500.0, 0.3, 0.0]]),
		"hit": _make([[0.25, 300.0, 80.0, 0.6, 0.3]]),
		"bump": _make([[0.06, 120.0, 100.0, 0.4, 0.2]]),
		"buy": _make([[0.08, 523.0, 523.0, 0.3, 0.0], [0.08, 659.0, 659.0, 0.3, 0.0], [0.16, 784.0, 784.0, 0.3, 0.0]]),
		"radio": _make([[0.05, 1200.0, 1200.0, 0.2, 0.0], [0.04, 0.0, 0.0, 0.0, 0.0], [0.05, 1200.0, 1200.0, 0.2, 0.0]]),
		"warn": _make([[0.18, 440.0, 330.0, 0.3, 0.0]]),
		"rescue": _make([[0.15, 392.0, 392.0, 0.3, 0.0], [0.15, 330.0, 330.0, 0.3, 0.0], [0.3, 262.0, 262.0, 0.3, 0.0]]),
		"treasure": _make([[0.1, 523.0, 523.0, 0.3, 0.0], [0.1, 784.0, 784.0, 0.3, 0.0], [0.1, 1047.0, 1047.0, 0.3, 0.0], [0.3, 1568.0, 1568.0, 0.3, 0.0]]),
		"click": _make([[0.03, 700.0, 500.0, 0.2, 0.0]]),
		"splash": _make([[0.3, 200.0, 80.0, 0.4, 0.9]]),
		"heart": _make([[0.07, 70.0, 50.0, 0.7, 0.1], [0.08, 0.0, 0.0, 0.0, 0.0], [0.09, 65.0, 45.0, 0.55, 0.1]]),
	}


## Starts a looping procedural track ("harbor" or "deep"), generated on first use.
func music(track: String) -> void:
	_music_track = track
	refresh_music()


func refresh_music() -> void:
	var on: bool = Game.progress == null or Game.progress.prefs.get("music", true)
	if not on or _music_track == "":
		_music.stop()
		return
	if not _music_cache.has(_music_track):
		_music_cache[_music_track] = _make_harbor() if _music_track == "harbor" else _make_deep()
	if _music.stream != _music_cache[_music_track] or not _music.playing:
		_music.stream = _music_cache[_music_track]
		_music.play()


## Gentle plucked arpeggios over C - Am - F - G (8 s loop).
func _make_harbor() -> AudioStreamWAV:
	var seconds := 8.0
	var n := int(seconds * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var chords := [[261.6, 329.6, 392.0, 523.3], [220.0, 261.6, 329.6, 440.0], [174.6, 220.0, 261.6, 349.2], [196.0, 246.9, 293.7, 392.0]]
	var step := 0.25
	for ci in chords.size():
		for k in 8:
			var start := ci * 2.0 + k * step
			var f: float = chords[ci][[0, 1, 2, 3, 2, 1, 2, 3][k]]
			buf = _pluck(buf, start, f, 0.9, 0.22)
		buf = _pluck(buf, ci * 2.0, chords[ci][0] * 0.5, 1.9, 0.18)
	return _to_wav(buf)


## Slow underwater drone with a soft swell and the odd bubble blip (8 s loop).
func _make_deep() -> AudioStreamWAV:
	var seconds := 8.0
	var n := int(seconds * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / RATE
		var swell := 0.6 + 0.4 * sin(TAU * t / seconds)
		buf[i] = (sin(TAU * 55.0 * t) * 0.16 + sin(TAU * 82.4 * t) * 0.09 + sin(TAU * 110.0 * t + sin(TAU * 0.25 * t)) * 0.05) * swell
	for blip: float in [1.3, 3.9, 6.2]:
		buf = _pluck(buf, blip, 880.0, 0.12, 0.06)
	return _to_wav(buf)


func _pluck(buf: PackedFloat32Array, start: float, freq: float, length: float, vol: float) -> PackedFloat32Array:
	var s0 := int(start * RATE)
	var n := int(length * RATE)
	for i in n:
		var idx := (s0 + i) % buf.size()
		var t := float(i) / RATE
		var env := exp(-t * 5.0) * minf(1.0, t * 400.0)
		buf[idx] += (sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 2.0 * t)) * env * vol
	return buf


func _to_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = buf.size()
	return wav


func play(sound: String, pitch: float = 1.0) -> void:
	if Game.progress != null and not Game.progress.prefs.sfx:
		return
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.pitch_scale = pitch
	p.play()


## segments: [duration, start_hz, end_hz, volume, noise_mix]
func _make(segments: Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	var phase := 0.0
	var noise := 0.0
	for seg: Array in segments:
		var n := int(seg[0] * RATE)
		for i in n:
			var t := float(i) / maxf(1.0, n)
			var hz := lerpf(seg[1], seg[2], t)
			phase += hz / RATE
			var tone := 0.0
			if hz > 0.0:
				tone = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
				tone = tone * 0.5 + sin(phase * TAU) * 0.5
			if i % 3 == 0:
				noise = randf_range(-1.0, 1.0)
			var env := minf(1.0, t * 20.0) * (1.0 - t)
			var mix: float = seg[4]
			var s: float = (tone * (1.0 - mix) + noise * mix) * float(seg[3]) * env
			var v := int(clampf(s, -1.0, 1.0) * 32000.0)
			data.append(v & 0xFF)
			data.append((v >> 8) & 0xFF)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
