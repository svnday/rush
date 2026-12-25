extends SceneTree
## Screenshots of every UI state, including crowded ones that take minutes to reach by riding.
## xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/ui_shots.gd -- --out=/tmp/shots --size=1280x720 [--only=busy,offer4]

var main: Node
var out := "/tmp/shots"
var only: PackedStringArray = []
var bad := 0

func _init() -> void:
	OS.set_environment("RUSH_SAVE", "user://ui_shots.json")
	_go.call_deferred()

func _go() -> void:
	var dim := Vector2i(1280, 720)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--only="): only = a.substr(7).split(",")
		elif a.begins_with("--size="): var q := a.substr(7).split("x"); dim = Vector2i(int(q[0]), int(q[1]))
	DirAccess.make_dir_recursive_absolute(out)
	var save: Node = root.get_node("Save"); save.data = save.DEFAULTS.duplicate(true); save.bank = 420; save.data.perks = {"hp": 2, "speed": 1, "choice": 1}; save.data.riders = [0, 2]
	main = load("res://game/main.tscn").instantiate(); root.add_child(main); await _frames(2); root.size = dim; await _frames(20)
	var menus: Node = main.menus
	for s: String in ["title", "setup", "shop", "how", "settings"]: menus.show_screen(s); await _shot(s)
	await _keys()
	main.start_shift({"length": 1200.0, "hood": "Midtown", "rider": 0, "bike": "road", "perks": {"reroll": 1, "choice": 1}, "seed": 5}); await _frames(30); await _shot("start")
	var run: Node = main.run
	_calls(run, 3); run.accept(0); await _shot("one_job")
	run.accept(0); run.jobs[0].stage = "drop"; run.jobs[0].at = run.jobs[0].to; run.jobs[0].total = 90.0; run.jobs[0].left = 8.0; _calls(run, 3); await _shot("two_jobs")
	main.map.open(run); await _shot("map_two")
	for z in 5: main.map.zoom(-1)
	await _shot("map_far"); main.map.zi = 0; main.map.mid = run.city.size / 32.0; await _shot("map_all")
	main.map.zi = 10; main.map.mid = run.pos / 16.0; await _shot("map_near"); main.map.close()
	# late in a shift: everything at once
	run.gear = {"bell": 2, "trafficcop": 1, "news": 5, "coffee": 2}; run.parts = {"loudspeaker": 1, "hivis": 1, "basket": 1, "thermos": 1, "helmet": 1, "narrow": 1}; run.bike = {"knobby": 1, "suspension": 1, "reinforced": 1}; run.bag = "trailer"
	run.injuries.assign(["wrist", "head", "ribs", "ankle"]); run.hp = 31.0; run.flash = 0.25; run.missed = 2; run.combo = 4; run.tips = 1287; run.level = 12; run.flow = run.flow_need * 0.7; run.t = 1150.0
	_calls(run, 3)
	for i in 3: run.accept(0)
	_calls(run, 3)
	for k: String in ["party", "protest", "parade"]: run.events.start(k, run.pos + {"party": Vector2(1500, 1700), "protest": Vector2(-3300, -900), "parade": Vector2(700, 0)}[k])
	run.radio = {"text": "BLOCK PARTY IN GREENWICH VILLAGE. FIND ANOTHER WAY AROUND, AND MIND THE BOUNCY CASTLE.", "t": 6.0}
	main.set_physics_process(false); run.frozen = true; main.hud._typed = 200.0; await _frames(20); main.hud._typed = 200.0; await _shot("busy")
	main.map.open(run); await _shot("map_busy"); main.map.close(); main.set_physics_process(true)
	run.injuries.assign(["head"])
	for c: Array in [["offer4", ["bell", "basket", "bodega_special", "trailer"]], ["offer3", ["slick", "whistle", "sandwich"]]]:
		run.offer.assign(c[1]); run.offer_why = "FAST DELIVERY"; run.rerolls = 1; main._show_offer(); await _shot(c[0])
	run.offer.clear(); menus.hide_all(); main._pause(); await _shot("pause"); menus.hide_all()
	run.done = 17; run.dist = 41000.0; run.near = 48; run.hits = 21; run.best_combo = 9; run.finish("FIRED: 3 MISSED ORDERS"); await _frames(70); await _shot("results")
	main.end_to_title(); await _frames(5); await _shot("title_again")
	print("ui shots done, %d problems" % bad); quit(1 if bad else 0)

func _frames(n: int) -> void:
	for i in n: await process_frame
func _shot(n: String) -> void:
	await _frames(6)
	if not only.is_empty() and n not in only: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _calls(run: Node, n: int) -> void:
	for i in 400:
		if run.calls.size() >= n: break
		var j: Dictionary = run.dispatch._make()
		if not j.is_empty(): j.fits = run.load_now + int(j.size) <= run.capacity; run.calls.append(j)
func _check(ok: bool, what: String) -> void:
	if not ok: bad += 1; printerr("FAILED: ", what)
func _tap(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); await _frames(2)
func _pad(b: JoyButton) -> void:
	for down: bool in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = down; Input.parse_input_event(e); await _frames(2)
func _click(p: Vector2) -> void:
	var s: float = main.menus.scale.x
	for down: bool in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = p * s; e.global_position = p * s; e.pressed = down; Input.parse_input_event(e); await _frames(2)

## Walks the menus with the keyboard, a gamepad and the mouse.
func _keys() -> void:
	var m: Node = main.menus; m.show_screen("title", "go"); await _frames(3)
	await _tap(KEY_DOWN); _check(m.cur == "shop", "down moves to BIKE SHOP, got " + m.cur)
	await _tap(KEY_ENTER); _check(m.screen == "shop", "enter opens the shop, got " + m.screen); await _frames(3)
	var save: Node = root.get_node("Save"); var bank: int = save.bank
	await _tap(KEY_ENTER); _check(save.bank < bank and save.perk("hp") == 3, "the shop sells a perk")
	await _tap(KEY_RIGHT); _check(m.cur == "riders0", "right moves to the riders, got " + m.cur)
	await _tap(KEY_ESCAPE); _check(m.screen == "title", "escape goes back, got " + m.screen); await _frames(3)
	await _pad(JOY_BUTTON_DPAD_UP); _check(m.cur == "quit", "d-pad up wraps to QUIT, got " + m.cur)
	await _pad(JOY_BUTTON_DPAD_UP); await _pad(JOY_BUTTON_DPAD_UP); _check(m.cur == "settings", "d-pad up to SETTINGS, got " + m.cur)
	await _pad(JOY_BUTTON_A); _check(m.screen == "settings", "A opens settings, got " + m.screen); await _frames(3)
	var v: float = save.settings.music
	await _pad(JOY_BUTTON_DPAD_LEFT); _check(save.settings.music < v, "left turns the music down")
	await _pad(JOY_BUTTON_B); _check(m.screen == "title", "B goes back, got " + m.screen); await _frames(3)
	await _click(m._item("go").r.get_center()); _check(m.screen == "setup", "a click starts the setup, got " + m.screen); await _frames(3)
	await _click(m._item("hoodHarlem").r.get_center()); _check("Harlem" not in save.data.hoods, "one click must not buy")
	await _click(m._item("hoodHarlem").r.get_center()); _check("Harlem" in save.data.hoods and save.data.last.hood == "Harlem", "a second click buys Harlem")
	await _click(m._item("start").r.get_center()); await _frames(5); _check(main.run != null and m.screen == "", "START SHIFT starts")
	if main.run == null: return
	await _tap(KEY_TAB); _check(main.map.is_open and main.run.frozen, "tab opens the map and pauses"); await _tap(KEY_TAB); _check(not main.map.is_open, "tab closes the map")
	_calls(main.run, 2); await _tap(KEY_1); _check(main.run.jobs.size() == 1, "1 takes a call")
	await _pad(JOY_BUTTON_X); await _pad(JOY_BUTTON_A); _check(main.run.jobs.size() == 2, "X then A takes a call")
	await _tap(KEY_ESCAPE); _check(m.screen == "pause", "escape pauses, got " + m.screen); await _tap(KEY_ESCAPE); _check(m.screen == "", "escape resumes, got " + m.screen)
	main.run._open_offer("FLOW BONUS"); m._age = -9.0; await _tap(KEY_1); _check(m.screen == "upgrade", "picks are ignored at first"); m._age = 1.0
	await _tap(KEY_2); _check(m.screen == "" and main.run.offer.is_empty(), "2 picks an upgrade")
	await _tap(KEY_ESCAPE); await _tap(KEY_UP); await _tap(KEY_ENTER); await _tap(KEY_ENTER); _check(m.screen == "results", "END SHIFT twice ends it, got " + m.screen)
