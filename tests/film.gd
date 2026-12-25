extends SceneTree
## Films a robot shift: a PNG every --every seconds of game time, from --at. Needs a display (xvfb-run).
## godot --rendering-driver opengl3 --path . --resolution 960x540 --script tests/film.gd -- --out=/tmp/film --at=20 --n=12 --every=0.5 --seed=5 --hood=Midtown [--give=a,b] [--event=riot]
func _initialize() -> void: OS.set_environment("RUSH_SAVE", "user://film.json"); _go.call_deferred()
func _go() -> void:
	var a := {"out": "/tmp/film", "at": "20", "n": "12", "every": "0.5", "seed": "5", "hood": "Midtown", "give": "", "event": "", "len": "600", "bike": "road", "hits": ""}
	for s in OS.get_cmdline_user_args():
		var p := s.trim_prefix("--").split("=")
		if p.size() == 2: a[p[0]] = p[1]
	DirAccess.make_dir_recursive_absolute(a.out); var main: Node = load("res://game/main.tscn").instantiate(); root.add_child(main); await process_frame; await process_frame
	main.start_shift({"length": float(a.len), "hood": a.hood, "seed": int(a.seed), "bike": a.bike, "rider": 0, "perks": {}}); var r: Node = main.run; var bot: RefCounted = load("res://tests/bot.gd").new(r); r.set_physics_process(false); var shot := 0; var next := float(a.at); var hits := 0
	for g: String in (a.give as String).split(",", false): r.give(g)
	if a.event: r.events.start(a.event, r.pos + Vector2(500, 0))
	while shot < int(a.n) and not r.over:
		bot.think(1.0 / 60)
		if r.offer.is_empty(): r.step(1.0 / 60)
		var go: bool = r.t >= next if a.hits == "" else (int(r.causes.get(a.hits, 0)) > hits)
		if go:
			hits = int(r.causes.get(a.hits, 0)); next = r.t + float(a.every); await process_frame; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%02d.png" % [a.out, shot]); shot += 1
	quit()
