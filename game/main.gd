extends Node2D
## The whole program: owns the shift, HUD, map and menus, and decides which of them gets input.
## Test arguments (after --): --shift --len=300 --hood=Midtown --seed=5 --rider=0 --bike=road --screen=NAME --shot=file.png --at=SECONDS --size=1920x1080

var run: Run
var street: Run                    # the idle street behind the title
var hud := Hud.new()
var map := BigMap.new()
var menus := Menus.new()
var _args: Dictionary = {}
var _shot_t := -1.0
var _pan := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; get_window().min_size = Vector2i(640, 360); get_tree().auto_accept_quit = false
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("=", true, 1); _args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	add_child(hud); add_child(map); add_child(menus)
	menus.start.connect(start_shift); menus.resume.connect(_resume); menus.to_title.connect(end_to_title); menus.quit.connect(_quit); menus.settings_changed.connect(_apply_settings)
	menus.open_map.connect(func() -> void: menus.hide_all(); map.open(run))
	menus.end_shift.connect(func() -> void: menus.hide_all(); run.abandon())
	menus.picked.connect(_pick); menus.reroll.connect(func() -> void: run.reroll(); _show_offer())
	if _args.has("size"): var q: PackedStringArray = _args.size.split("x"); get_window().size = Vector2i(int(q[0]), int(q[1]))
	elif DisplayServer.get_name() != "headless": _apply_settings()
	if _args.has("shot"): _shot_t = float(_args.get("at", "1"))
	var s: String = _args.get("screen", "")
	if _args.has("shift") or s in ["results", "upgrade", "map", "pause", "hud"]:
		start_shift({"length": float(_args.get("len", "300")), "hood": str(_args.get("hood", "Midtown")).replace("_", " "), "rider": int(_args.get("rider", "0")), "bike": _args.get("bike", "road"), "perks": {}, "seed": int(_args.get("seed", "5"))})
		match s:
			"results": run.finish("SHIFT OVER")
			"upgrade": run._open_offer("FLOW BONUS")
			"map": _demo_calls(); map.open(run)
			"pause": _pause()
	else:
		end_to_title()
		if s != "" and s != "title": menus.show_screen(s, "start" if s == "setup" else "")

## For --screen=map: enough calls to fill the map at once.
func _demo_calls() -> void:
	for i in 200:
		if run.calls.size() < 3: run.dispatch.next_call = 0; run.dispatch.step(0.0)
	run.accept(0)

# ---- shifts
func start_shift(cfg: Dictionary) -> void:
	_clear(); menus.hide_all(); Sound.quiet = false
	run = Run.new(); run.setup(cfg); add_child(run); move_child(run, 0); run.ended.connect(_on_ended); run.offered.connect(_show_offer); hud.run = run; hud.sel = -1; menus.run = run
	Sound.loop("city_loop", true, -18)

func _clear() -> void:
	map.close(); hud.run = null; menus.run = null; Sound.stop_loops(); Sound.hold(false)
	for r: Run in [run, street]:
		if r != null: remove_child(r); r.queue_free()
	run = null; street = null

func _on_ended(q: Dictionary) -> void:
	map.close(); Sound.stop_loops(); Sound.music("music_title"); var d := Save.data; menus.result = q; menus.fresh = {}
	Save.bank += int(q.tips); d.shifts = int(d.shifts) + 1
	for k: Array in [["tips", q.tips], ["done", q.done], ["combo", q.best_combo], ["level", q.level]]:
		if int(k[1]) > int(d.best.get(k[0], 0)): d.best[k[0]] = int(k[1]); menus.fresh[k[0]] = true
	Save.flush(); menus.show_screen("results", "again")

func end_to_title() -> void: _clear(); Sound.music("music_title"); _open_street(); menus.show_screen("title", "go")

## A real street with traffic and people, but no shift: only the scenery is stepped.
func _open_street() -> void:
	Sound.quiet = true; street = Run.new(); street.setup({"length": 1200.0, "hood": "Midtown", "rider": int(Save.data.last.rider), "bike": Save.data.last.bike, "perks": {}, "seed": 0}); street.control = "bot"; street.frozen = true; add_child(street); move_child(street, 0); _pan = 0

func _step_street(dt: float) -> void:
	var r := street; r.t += dt; r.city.clock += dt; r._tick += 1; r.inv = 9; r.hp = r.hp_max; r.pops.clear(); r.edge_now = r.city.nearest_edge(r.pos); _pan += dt
	r.traffic.step(dt); r.crowd.step(dt); r.cam.position = r.pos + Vector2(-r.half.x * 0.33 + sin(_pan * 0.13) * 30, sin(_pan * 0.17) * 24); r.world.update_view(r.cam.position, r.half)

func _show_offer() -> void:
	if run and not run.offer.is_empty(): map.close(); menus.show_screen("upgrade", "card0")
func _pick(i: int) -> void:
	run.take(i); menus.hide_all()
	if not run.offer.is_empty(): _show_offer()
func _pause() -> void:
	if run and not run.over and not menus.busy(): map.close(); menus.show_screen("pause", "resume"); Sound.ui("click")
func _resume() -> void:
	menus.hide_all()
	if run and not run.offer.is_empty(): _show_offer()

func _physics_process(dt: float) -> void:
	if street: _step_street(dt)
	if run and not run.over: run.frozen = menus.busy() or (map.is_open and Save.settings.map_pause); Sound.hold(run.frozen)

func _process(dt: float) -> void:
	hud.calm = menus.busy(); hud.hidden = menus.screen in ["results", "shop", "settings"]
	if run: run.cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * run.shake * 0.6 if Save.settings.shake and not run.frozen else Vector2.ZERO
	if _shot_t >= 0:
		_shot_t -= dt
		if _shot_t < 0: _shoot()

func _shoot() -> void:
	await RenderingServer.frame_post_draw
	var e := get_viewport().get_texture().get_image().save_png(_args.shot); print("shot ", _args.shot, " ", error_string(e)); get_tree().quit()

# ---- input and window
func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k and k.pressed and not k.echo and (k.keycode == KEY_F11 or (k.keycode == KEY_ENTER and k.alt_pressed)):
		Save.settings.fullscreen = not Save.settings.fullscreen; _apply_settings(); Save.flush(); get_viewport().set_input_as_handled()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_echo(): return
	var used := false
	if menus.busy(): used = menus.handle(e)
	elif map.is_open: used = map.handle(e)
	elif run and not run.over:
		if e.is_action_pressed("map"): map.open(run); used = true
		elif e.is_action_pressed("pause"): _pause(); used = true
		else: used = hud.handle(e)
	if used: get_viewport().set_input_as_handled()

func _apply_settings() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != bool(Save.settings.fullscreen): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if not full else DisplayServer.WINDOW_MODE_WINDOWED)
	Sound.volumes()
	for r: Run in [run, street]:
		if r: r._resize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _args.is_empty(): _pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST: _quit()
## Leaving the program in the middle of a shift still banks the tips.
func _quit() -> void:
	if run and not run.over: run.abandon()
	Save.flush(); get_tree().quit()
