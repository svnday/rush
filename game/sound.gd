extends Node
## Autoload "Sound": one-shots from a small pool, named loops, and crossfading music. Silent and harmless in headless runs.

const POOL := 12
const GAP := 60                                        # ms between two of the same sound
const RARE := {"airhorn": 20000, "whistle": 20000}     # ms: loud things stay rare
const FADE := 1.0
var silent := false      # no audio at all (headless)
var quiet := false       # mute game sounds while the title street runs
var _held := false
var _streams: Dictionary = {}
var _last: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _loops: Dictionary = {}       # name -> {p: player, on: bool, db: float}
var _music: Array[AudioStreamPlayer] = []
var _cur := 0
var _track := ""

func _ready() -> void:
	silent = DisplayServer.get_name() == "headless"
	for n: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(n) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	volumes()
	if silent: return
	for i in POOL: _pool.append(_player("SFX"))
	for i in 2: _music.append(_player("Music")); _music[i].volume_db = -80

func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.bus = bus; add_child(p); return p

## Applies the volume settings to the buses.
func volumes() -> void:
	for q: Array in [["Music", Save.settings.music], ["SFX", Save.settings.sfx]]:
		var i := AudioServer.get_bus_index(q[0]); AudioServer.set_bus_mute(i, q[1] <= 0.001); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(q[1], 0.001)))

func _stream(n: String, looped: bool) -> AudioStream:
	if _streams.has(n): return _streams[n]
	var s: AudioStream = null
	for ext: String in ["ogg", "wav"]:
		var p := "res://assets/audio/%s.%s" % [n, ext]
		if ResourceLoader.exists(p): s = load(p); break
	if looped and s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = true
	elif looped and s is AudioStreamWAV:
		var w := s as AudioStreamWAV; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = int(w.get_length() * w.mix_rate)
	_streams[n] = s; return s

func play(n: String, db := 0.0, vary := 0.06) -> void:
	if not quiet: _one(n, db, vary)
## Menu sounds: heard even while the game itself is quiet.
func ui(n: String) -> void: _one(n, -6.0, 0.0)

func _one(n: String, db: float, vary: float) -> void:
	if silent: return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, -100000)) < int(RARE.get(n, GAP)): return
	var s := _stream(n, false)
	if s == null: return
	_last[n] = now; var best := _pool[0]
	for p in _pool:
		if not p.playing: best = p; break
		if p.get_playback_position() > best.get_playback_position(): best = p
	best.stream = s; best.volume_db = db; best.pitch_scale = 1.0 + randf_range(-vary, vary); best.play()

## Turns a named loop on or off; it fades in and out by itself.
func loop(n: String, on: bool, db := 0.0) -> void:
	if silent: return
	on = on and not quiet
	if not _loops.has(n):
		if not on: return
		var s := _stream(n, true)
		if s == null: return
		var p := _player("SFX"); p.stream = s; p.volume_db = -60; _loops[n] = {"p": p, "on": true, "db": db}
	_loops[n].on = on
	if on: _loops[n].db = db
## Silences the loops while the shift is paused.
func hold(on: bool) -> void:
	if on == _held: return
	_held = on
	for n: String in _loops: _loops[n].p.stream_paused = on
func stop_loops() -> void:
	for n: String in _loops: _loops[n].on = false

func music(n: String) -> void:
	if silent or n == _track: return
	var from := _music[_cur]; var at := from.get_playback_position() if from.playing else 0.0; var synced := _track.begins_with("music_shift") and n.begins_with("music_shift")
	_track = n; _cur = 1 - _cur; var to := _music[_cur]; var s := _stream(n, true) if n != "" else null
	if s == null: to.stop(); return
	to.stream = s; to.volume_db = -40; to.play(fmod(at, s.get_length()) if synced else 0.0)      # both shift layers share tempo and key

func _process(dt: float) -> void:
	if silent: return
	for i in 2:
		var p := _music[i]; var on := i == _cur and _track != ""
		if not p.playing: continue
		p.volume_db = linear_to_db(clampf(db_to_linear(p.volume_db) + (dt if on else -dt) / FADE, 0.0001, 1.0))
		if not on and p.volume_db < -60: p.stop()
	if _held: return
	for n: String in _loops:
		var l: Dictionary = _loops[n]; var p: AudioStreamPlayer = l.p
		if l.on and not p.playing: p.play()
		p.volume_db = move_toward(p.volume_db, l.db if l.on else -60.0, dt * (90.0 if l.on else 60.0))
		if not l.on and p.playing and p.volume_db <= -59: p.stop()
