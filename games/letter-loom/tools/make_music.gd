extends SceneTree
## Renders Purlword's two original music loops ("Morning Loom" for the menus, G major, 78 bpm; "Puzzle Steps" for the levels, D major, 88 bpm) to assets/music/*.wav (run once, offline):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/make_music.gd
## Then `--import` (QOA compression is set in the .import files) and commit the .wav files.
##
## Same softness rules as the sound effects (src/autoload/sfx.gd): sine-based voices, melody
## fundamentals at or below 1 kHz, no bell partials, a 2.8 kHz low-pass, peaks near -10 dBFS.
## Loops are seamless: every note tail wraps around to the start of the buffer.

const RATE := 22050
const PEAK := 0.32
const LOWPASS_HZ := 2800.0

## MIDI note numbers of each chord, one chord per bar (G major: G, Em, C, D and friends).
const LOOM_CHORDS := [[43, 47, 50], [40, 43, 47], [36, 40, 43], [38, 42, 45],
	[43, 47, 50], [36, 40, 43], [45, 48, 52], [38, 42, 45],
	[40, 43, 47], [36, 40, 43], [43, 47, 50], [38, 42, 45],
	[36, 40, 43], [45, 48, 52], [38, 42, 45], [43, 47, 50]]
const PENTATONIC := [0, 2, 4, 7, 9]   ## major pentatonic steps, relative to the key


## The level loop (2026-11-25): D major, a little brighter and steadier, for thinking.
const PUZZLE_CHORDS := [[38, 42, 45], [43, 47, 50], [35, 38, 42], [40, 43, 47],
	[38, 42, 45], [45, 49, 52], [43, 47, 50], [45, 49, 52],
	[35, 38, 42], [43, 47, 50], [38, 42, 45], [40, 43, 47],
	[43, 47, 50], [45, 49, 52], [40, 43, 47], [38, 42, 45]]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/music")
	_write("morning_loom", _song(LOOM_CHORDS, 78.0, 7, 4117, 0.46, true))
	_write("puzzle_steps", _song(PUZZLE_CHORDS, 88.0, 2, 9311, 0.36, true))
	quit()


## chords: one per bar; key: pentatonic root offset (0 = C, 5 = F); density: melody notes per
## beat (0..1); arp: a quiet eighth-note arpeggio under the melody.
func _song(chords: Array, bpm: float, key: int, seed_value: int, density: float, arp: bool) -> PackedFloat32Array:
	var beat := 60.0 / bpm
	var bar := beat * 4.0
	var n := int(round(bar * chords.size() * RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var scale := []
	for octave in [60, 72]:
		for s in PENTATONIC:
			if octave + key + s <= 83:          # B5 = 988 Hz: melody stays at or below 1 kHz
				scale.append(octave + key + s)
	var last := scale.size() / 2
	var phrase := []                             # bars 1-4 melody, recalled in bars 9-12
	for b in chords.size():
		var chord: Array = chords[b]
		var t0 := b * bar
		# pad: the chord, slow swell, two slightly detuned sines per note
		for m in chord:
			_add(buf, t0, bar + 0.9, func(t): return _pad(_hz(m + 12), t, bar), 0.055)
		# bass: root on beats 1 and 3
		for k in [0, 2]:
			_add(buf, t0 + k * beat, beat * 2.2, func(t): return _bass(_hz(chord[0] - 12), t), 0.16)
		# arpeggio: chord tones in eighths, very quiet
		if arp:
			for e in 8:
				var m: int = chord[[0, 1, 2, 1][e % 4]] + 12
				_add(buf, t0 + e * beat * 0.5, 0.6, func(t): return _pluck(_hz(m), t, 7.0), 0.035)
		# melody: stepwise walk on the pentatonic scale, leaning on chord tones
		var notes := []
		if b >= 8 and b < 12 and phrase.size() > b - 8:
			notes = phrase[b - 8]                # call and response: bars 9-12 echo bars 1-4
		else:
			for step in 8:
				if step == 0 or rng.randf() < density * (0.9 if step % 2 == 0 else 0.4):
					last = clampi(last + [-2, -1, -1, 0, 1, 1, 2][rng.randi() % 7], 0, scale.size() - 1)
					var m: int = scale[last]
					if step == 0:                    # the downbeat lands on a chord tone
						m = _nearest_chord_tone(m, chord, scale)
					notes.append([step, m])
			if b < 4:
				phrase.append(notes)
		if b == chords.size() - 1:
			notes = [[0, _nearest_chord_tone(scale[2], chord, scale)]]  # resolve for the loop
		for nt in notes:
			var m: int = nt[1]
			_add(buf, t0 + nt[0] * beat * 0.5, 1.6, func(t): return _pluck(_hz(m), t, 3.2), 0.13)
	return _master(buf)


func _nearest_chord_tone(m: int, chord: Array, scale: Array) -> int:
	var best := m
	var dist := 99
	for s in scale:
		for c in chord:
			if posmod(int(s) - int(c), 12) == 0 and absi(int(s) - m) < dist:
				dist = absi(int(s) - m)
				best = s
	return best


## Adds a voice at time `at` for `length` seconds, wrapping past the end (seamless loop).
func _add(buf: PackedFloat32Array, at: float, length: float, voice: Callable, gain: float) -> void:
	var start := int(at * RATE)
	var count := int(length * RATE)
	var n := buf.size()
	for i in count:
		var idx := (start + i) % n
		buf[idx] += voice.call(float(i) / RATE) * gain


func _pad(f: float, t: float, hold: float) -> float:
	var env := minf(1.0, t / 0.6) * (1.0 if t < hold else maxf(0.0, 1.0 - (t - hold) / 0.9))
	return env * (sin(TAU * f * t) + sin(TAU * f * 1.003 * t) + 0.25 * sin(TAU * f * 2.0 * t)) * 0.5


func _bass(f: float, t: float) -> float:
	return (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * minf(1.0, t / 0.01) * exp(-t * 2.2)


## A soft mallet: sine with a quick attack and an exponential decay, a little octave colour
## that fades faster. No inharmonic (bell) partials.
func _pluck(f: float, t: float, decay: float) -> float:
	var vib := 1.0 + 0.002 * sin(TAU * 5.0 * t)
	return (sin(TAU * f * vib * t) + 0.22 * sin(TAU * f * 2.0 * t) * exp(-t * 6.0)) * minf(1.0, t / 0.006) * exp(-t * decay)


func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


## Two passes of a one-pole low-pass (the second pass starts from the end state, so the loop
## point stays seamless), then normalise to PEAK.
func _master(buf: PackedFloat32Array) -> PackedFloat32Array:
	var a := 1.0 - exp(-TAU * LOWPASS_HZ / RATE)
	var y := 0.0
	for pass_no in 2:
		var out := PackedFloat32Array()
		out.resize(buf.size())
		for i in buf.size():
			y += a * (buf[i] - y)
			out[i] = y
		if pass_no == 1:
			buf = out
	var peak := 0.0001
	for v in buf:
		peak = maxf(peak, absf(v))
	for i in buf.size():
		buf[i] = buf[i] / peak * PEAK
	return buf


func _write(name: String, buf: PackedFloat32Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = buf.size()
	var path := "res://assets/music/%s.wav" % name
	s.save_to_wav(path)
	print("Wrote %s (%.1f s)" % [path, buf.size() / float(RATE)])
