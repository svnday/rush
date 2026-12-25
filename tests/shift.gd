extends SceneTree
## Robot riders play whole shifts headless, faster than real time, and report how each went.
## godot --headless --path . --script tests/shift.gd -- --runs=2 --len=300 --seed=1 [--hood=Harlem] [--bike=trail]

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := {"runs": "1", "len": "300", "seed": "1", "hood": "", "bike": "road"}
	for s in OS.get_cmdline_user_args():
		var p := s.trim_prefix("--").split("=")
		if p.size() == 2: a[p[0]] = p[1]
	var R: GDScript = load("res://game/run.gd"); var B: GDScript = load("res://tests/bot.gd"); var hoods := ["Midtown", "West Village", "Harlem", "Chinatown", "Upper West Side", "Financial District", "East Village"]
	for i in int(a.runs):
		var sd := int(a.seed) + i; var h: String = a.hood if a.hood else hoods[sd % hoods.size()]; var r: Node2D = R.new(); r.setup({"seed": sd, "length": float(a.len), "hood": h, "bike": a.bike}); root.add_child(r); r.set_physics_process(false); var bot: RefCounted = B.new(r); var t0 := Time.get_ticks_msec(); var steps := 0; var worst := 0; var kinds := {}; var peds := 0.0; var cars := 0.0
		var every := 0.0
		while not r.over and steps < 200000:
			bot.think(1.0 / 60)
			var u := Time.get_ticks_usec()
			if r.offer.is_empty(): r.step(1.0 / 60); steps += 1
			if OS.has_environment("RUSH_LOG") and r.t > every: every += 30; print("   t=%.0f pos %s v %.0f jobs %s calls %d dir %s hold %s" % [r.t, r.pos.round(), r.speed, r.jobs.map(func(j: Dictionary) -> Array: return [j.stage, j.at, int(j.left)]), r.calls.size(), r.input_dir, bot.path.size()])
			worst = maxi(worst, Time.get_ticks_usec() - u); peds += r.crowd.peds.size(); cars += r.traffic.cars.size()
			for c: Dictionary in r.closures: kinds[c.kind] = 1
		var ms := Time.get_ticks_msec() - t0; var q: Dictionary = r.result(r.last_why)
		print("seed %d %s | %.0fs done %d missed %d tips %d lv %d hits %d near %d inj %s bag %s gear %s parts %s events %s stuck %s %s avg %.0f px/s | %.2f ms/step worst %.0f ms peds %.0f cars %.0f" % [sd, h, r.t, q.done, q.missed, q.tips, q.level, q.hits, q.near, r.injuries, r.bag, r.gear, r.parts.keys() + r.bike.keys(), kinds.keys(), bot.stuck, r.last_why + str(r.causes), q.dist / r.t, float(ms) / steps, worst / 1000.0, peds / steps, cars / steps]); root.remove_child(r); r.free()
	quit()
