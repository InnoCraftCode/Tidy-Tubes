extends Node
## Soft procedural sounds, built once at start-up (no audio files). Autoload "Sfx".
## Kept gentle on purpose (workspace rule): sine fundamentals at or below 1 kHz, no bright
## partials, a 2.8 kHz low-pass and peaks around -8 dBFS.

const RATE := 22050
const PEAK := 0.4                  ## about -8 dBFS
const LOWPASS_HZ := 2800.0

## Pentatonic steps: the rows of a board light up as a little rising tune.
const ROW_PITCH := [1.0, 1.125, 1.25, 1.5, 1.6875]

var streams := {}
var players: Array[AudioStreamPlayer] = []
var next_player := 0


func _ready() -> void:
	streams["slide"] = _render(0.07, func(t): return (_sine(196.0, t) + 0.4 * _sine(392.0, t)) * _env(t, 0.002, 50.0))
	streams["tap"] = _render(0.08, func(t): return (_sine(220.0, t) + 0.5 * _sine(440.0, t)) * _env(t, 0.002, 45.0))
	streams["word"] = _render(0.5, func(t): return _note(392.0, t, 0.0) + 0.6 * _note(587.33, t, 0.05))
	streams["nope"] = _render(0.2, func(t): return _sine(150.0 - 50.0 * t / 0.2, t) * _env(t, 0.004, 18.0))
	streams["coin"] = _render(0.3, func(t): return _note(659.25, t, 0.0) + _note(880.0, t, 0.07))
	streams["win"] = _render(1.3, func(t): return _note(392.0, t, 0.0) + _note(493.88, t, 0.12) + _note(587.33, t, 0.24) + _note(783.99, t, 0.36) * 1.2)
	# polish pass (2026-11-25): popups, stars, combos, purchases. Same softness rules.
	streams["pop"] = _render(0.14, func(t): return _sine(330.0 + 110.0 * minf(1.0, t / 0.05), t) * _env(t, 0.004, 26.0))
	streams["star"] = _render(0.45, func(t): return _note(523.25, t, 0.0) + 0.4 * _note(783.99, t, 0.0))
	streams["combo"] = _render(0.7, func(t): return _note(440.0, t, 0.0) + _note(554.37, t, 0.07) + _note(659.25, t, 0.14) + 0.8 * _note(880.0, t, 0.21))
	streams["unlock"] = _render(0.9, func(t): return (_sine(523.25, t) + _sine(659.25, t) + _sine(783.99, t)) * _env(t, 0.06, 3.2) * 0.4 + _note(1046.5 / 2.0, t, 0.25))
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)


func play(sound: String, pitch := 1.0) -> void:
	if not Game.sound_on or not streams.has(sound):
		return
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = streams[sound]
	p.pitch_scale = pitch
	p.play()


func word(row: int) -> void:
	play("word", ROW_PITCH[row % ROW_PITCH.size()])


# ---------------------------------------------------------------- synthesis

func _sine(f: float, t: float) -> float:
	return sin(TAU * f * t)


## Attack then exponential decay.
func _env(t: float, attack: float, decay: float) -> float:
	if t < attack:
		return t / attack
	return exp(-(t - attack) * decay)


## A soft plucked note starting at `start`.
func _note(f: float, t: float, start: float) -> float:
	if t < start:
		return 0.0
	var u := t - start
	return _sine(f, u) * _env(u, 0.008, 5.0) * 0.5


func _render(seconds: float, wave: Callable) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rc := 1.0 / (TAU * LOWPASS_HZ)
	var alpha := (1.0 / RATE) / (rc + 1.0 / RATE)
	var y := 0.0
	var peak := 0.0001
	for i in n:
		var t := float(i) / RATE
		y += alpha * (float(wave.call(t)) - y)
		var fade := minf(1.0, (n - i) / (RATE * 0.01)) # 10 ms tail fade: no click
		samples[i] = y * fade
		peak = maxf(peak, absf(samples[i]))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(samples[i] / peak * PEAK, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	return stream
