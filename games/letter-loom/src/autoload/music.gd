extends Node
## Background music. Autoload "Music". Two original loops rendered by tools/make_music.gd:
## "home" (Morning Loom: menus, map, shop) and "level" (Puzzle Steps: the puzzle screen).
## Changing screens cross-fades in 1.2 s; the setting Game.music_on is independent from the
## sound effects.

const TRACKS := {"home": "res://assets/music/morning_loom.wav", "level": "res://assets/music/puzzle_steps.wav"}
const VOLUME_DB := -12.0
const SILENT_DB := -60.0
const FADE := 1.2

var players: Array[AudioStreamPlayer] = []
var active := 0
var current := ""
var player: AudioStreamPlayer:  ## the player in front (kept for older callers)
	get:
		return players[active] if not players.is_empty() else null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = SILENT_DB
		add_child(p)
		players.append(p)
	play("home")


## Plays a track ("home" or "level"); a no-op when it is already playing.
func play(track: String) -> void:
	if track == current or not TRACKS.has(track):
		return
	current = track
	if Game.music_on:
		_crossfade(_stream(TRACKS[track]))


func set_enabled(on: bool) -> void:
	if on:
		var t := current
		current = ""
		play(t if t != "" else "home")
		return
	for p in players:
		var tw := create_tween()
		tw.tween_property(p, "volume_db", SILENT_DB, 0.4)
		tw.tween_callback(p.stop)


func _stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var stream = load(path)
	if stream is AudioStreamWAV: # loop the whole buffer (the render wraps its note tails around)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


func _crossfade(stream: AudioStream) -> void:
	if stream == null:
		return
	var old := players[active]
	active = 1 - active
	var next := players[active]
	next.stream = stream
	next.volume_db = SILENT_DB
	next.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(next, "volume_db", VOLUME_DB, FADE).set_trans(Tween.TRANS_SINE)
	if old.playing:
		tw.tween_property(old, "volume_db", SILENT_DB, FADE).set_trans(Tween.TRANS_SINE)
		tw.chain().tween_callback(old.stop)
