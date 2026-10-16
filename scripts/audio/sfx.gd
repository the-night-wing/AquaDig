extends Node
## Autoload "Sfx": tiny synthesized sound effects (no audio files needed).

const RATE := 22050
const VOICES := 8

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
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
	}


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
