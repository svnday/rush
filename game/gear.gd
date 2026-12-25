class_name Gear extends RefCounted
## Automatic gear. Everything moves people or slows trouble; nothing hurts anyone.

var r: Run
var cd: Dictionary = {}
var spills: Array = []
var shots: Array = []
var papers: Array = []
func _init(run: Run) -> void: r = run
func lv(k: String) -> int: return 6 if r.evolved(k) else int(r.gear.get(k, 0))
func reach() -> float: return 1.15 if r.parts.has("loudspeaker") else 1.0
func _ready_(k: String) -> bool: return cd.get(k, 0.0) <= 0 and r.down <= 0
func _push(x: Crowd.Ped, dir: Vector2, v: float, t := 0.75) -> void: r.crowd.shove(x, dir, v * (0.65 if r.inj("ribs") else 1.0), t)

func step(dt: float) -> void:
	for k: String in cd: cd[k] -= dt
	var f := Vector2.from_angle(r.heading); var sd := Vector2(-f.y, f.x); var sp := r.vel.length()
	var b := lv("bell")
	if b and _ready_("bell"):
		var R: float = [0, 92, 116, 124, 138, 165, 250][b] * reach(); var n := 0; var wide: float = 0.75 if b >= 4 else 0.5
		for x in r.crowd.peds:
			if x.st == Crowd.SHOVED: continue
			var d := x.pos - r.pos; var a := d.dot(f); var l := d.dot(sd); var dd := d.length()
			if (a > -6 and a < R and absf(l) < R * wide * 0.6) or dd < R * (0.9 if b == 6 else 0.5): _push(x, sd * (1.0 if l >= 0 else -1.0) + f * 0.25, 150 + b * 16); n += 1
		for c in r.foes.crit:
			if c.pos.distance_to(r.pos) < R: r.foes.scare(c)
		if n: cd.bell = [0, 1.7, 1.6, 1.25, 1.1, 0.9, 0.8][b]; r.fx.append({"k": "ring", "p": r.pos, "t": 0.45, "r": R, "h": r.heading}); if b == 6: Sound.play("airhorn", -10)
		else: cd.bell = 0.12
	var g := lv("shove")
	if g and _ready_("shove"):
		var L := []; var rad: float = [0, 30, 36, 38, 40, 44, 66][g]
		for x: Crowd.Ped in r.crowd.around(r.pos):
			if x.st != Crowd.SHOVED: var d := x.pos - r.pos; var q := (d - f * clampf(d.dot(f), -16, 25)).length(); if q < rad: L.append([q, x])
		L.sort_custom(func(u: Array, v: Array) -> bool: return u[0] < v[0]); var n := 0
		for q: Array in L.slice(0, [0, 1, 1, 2, 2, 3, 20][g]): _push(q[1], q[1].pos - r.pos, 175 + g * 20); n += 1
		for x in r.foes.foes:
			if x.out <= 0 and x.kind in ["rival", "ebike", "mascot"] and x.pos.distance_to(r.pos) < rad + 14: r.foes.wipe(x, "NICE SHOVE!"); r.inv = maxf(r.inv, 0.4); n += 1
		if n: cd.shove = [0, 1.15, 1.0, 0.9, 0.65, 0.6, 0.35][g]; r.fx.append({"k": "shove", "p": r.pos, "t": 0.2}); Sound.play("shove", -8)
	var w := lv("whistle")
	if w and _ready_("whistle"):
		var R: float = [0, 170, 220, 230, 240, 320, 340][w] * reach(); var n := 0
		for c in r.traffic.cars:
			if c.parked <= 0 and c.v > 30 and c.pos.distance_to(r.pos) < R: c.held = [0, 1.6, 1.8, 2.6, 2.7, 3.0, 1.2][w]; n += 1
		if n: cd.whistle = [0, 8.0, 7.5, 7.0, 5.0, 4.5, 0.5][w]; r.fx.append({"k": "ring", "p": r.pos, "t": 0.4, "r": R, "h": r.heading}) if w < 6 else null; Sound.play("whistle", -10)
	var haste := 0.8 if r.parts.has("basket") else 1.0; var bg := lv("bagel")
	if bg and _ready_("bagel"):
		var T := []
		for x in r.crowd.peds:
			var d := x.pos - r.pos; var a := d.dot(f)
			if x.st != Crowd.SHOVED and a > 40 and a < 260 and absf(d.dot(sd)) < 60: T.append([absf(d.dot(sd)) * 3 + a, x.pos + f * 6])
		for x in r.foes.foes:
			var d := x.pos - r.pos
			if x.out <= 0 and d.dot(f) > 20 and d.length() < 280: T.append([d.length() * 0.3, x.pos])
		T.sort_custom(func(u: Array, v: Array) -> bool: return u[0] < v[0]); var n := [0, 1, 1, 1, 2, 2, 3][bg] as int
		for i in mini(n, T.size()): shots.append({"p": r.pos + f * 20, "to": T[mini(i * 2, T.size() - 1)][1], "t": 0.0, "r": 30.0 if bg < 3 else (42.0 if bg < 6 else 62.0)})
		cd.bagel = [0, 2.6, 2.0, 1.9, 1.8, 1.1, 0.8][bg] * haste if not T.is_empty() else 0.2
		if not T.is_empty(): Sound.play("bagel", -8)
	for q: Dictionary in shots:
		q.t += dt; q.p = q.p.move_toward(q.to, 430 * dt)
		if q.p.distance_to(q.to) < 4 or q.t > 1: q.t = 9; _splat(q)
	shots = shots.filter(func(q: Dictionary) -> bool: return q.t < 5)
	var nw := lv("news")
	if nw and _ready_("news") and sp > 60:
		var at := r.pos + f * 130; var R: float = [0, 52, 74, 76, 80, 120, 175][nw] * reach(); var n := 0; var tm: float = [0, 4.0, 4.0, 4.0, 6.5, 7.0, 9.0][nw]
		for x in r.crowd.peds:
			if x.st in [Crowd.WALK, Crowd.STAND, Crowd.WAIT, Crowd.DARE] and x.pos.distance_to(at) < R: x.was = Crowd.WALK; x.st = Crowd.READ; x.t = tm; x.corner = false; n += 1
		if n: papers.append({"p": at, "t": 3.0}); cd.news = [0, 4.0, 3.6, 2.6, 2.5, 2.2, 1.6][nw] * haste; Sound.play("paper", -10)
		else: cd.news = 0.25
	for q: Dictionary in papers: q.t -= dt
	papers = papers.filter(func(q: Dictionary) -> bool: return q.t > 0)
	var c := lv("coffee")
	if c and _ready_("coffee") and sp > 80: cd.coffee = [0, 3.4, 3.2, 2.4, 2.4, 1.2, 0.9][c] * haste; spills.append({"p": r.pos - f * 34, "r": 17.0 if c < 2 else 25.0, "t": 5.0 if c < 4 else 8.0}); if c < 5: Sound.play("coffee", -16)
	if c == 6 and r.hp < r.hp_max: r.heal(0.5 * dt)
	for q: Dictionary in spills: q.t -= dt
	spills = spills.filter(func(q: Dictionary) -> bool: return q.t > 0)
func _splat(q: Dictionary) -> void:
	r.fx.append({"k": "crumbs", "p": q.to, "t": 0.3, "r": q.r})
	for x: Crowd.Ped in r.crowd.around(q.to):
		if x.st != Crowd.SHOVED and x.pos.distance_to(q.to) < q.r: _push(x, x.pos - r.pos + (x.pos - q.to) * 2, 160)
	for x in r.foes.foes:
		if x.out <= 0 and x.pos.distance_to(q.to) < q.r + 14: r.foes.wipe(x, "BAGELED!")
	for c in r.foes.crit:
		if c.pos.distance_to(q.to) < q.r + 20: r.foes.scare(c)
