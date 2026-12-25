class_name Run extends Node2D
## One shift: the rider, health, Flow, jobs and everything around them. See docs/SPEC.md for the contract.

signal ended(result: Dictionary)
signal offered
signal called
const ACTORS := 0

var city: City
var world: WorldView
var traffic: Traffic
var crowd: Crowd
var events: Events
var foes: Foes
var gearsys: Gear
var dispatch: Dispatch
var view: ActorView
var cam: Camera2D
var rng := RandomNumberGenerator.new()

var cfg: Dictionary
var length := 1200.0
var t := 0.0
var hp := 100.0
var hp_max := 100.0
var flow := 0.0
var flow_need := 26.0
var level := 1
var tips := 0
var done := 0
var missed := 0
var max_missed := 3
var combo := 0
var best_combo := 0
var rerolls := 0
var hits := 0
var near := 0
var dist := 0.0
var gear: Dictionary = {}
var parts: Dictionary = {}
var bike: Dictionary = {}
var bag := "cube"
var injuries: Array[String] = []
var jobs: Array[Dictionary] = []
var calls: Array[Dictionary] = []
var offer: Array[String] = []
var offer_why := ""
var offers_waiting: Array[String] = []
var radio := {"text": "", "t": 0.0}
var closures: Array[Dictionary] = []
var services: Array = []
var frozen := false
var over := false
var control := "player"
var input_dir := Vector2.ZERO

# the rider
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var heading := 0.0
var speed := 0.0
var inv := 0.0
var down := 0.0
var spin := 0.0
var pedal := 0.0
var clean := 0.0
var helmet_ready := true
var trailer_ang := 0.0
var surface := 2
var tow := 0.0
var shake := 0.0
var edge_now: Dictionary = {}
var half := Vector2(480, 270)
var pops: Array = []
var fx: Array = []
var heal_t := 0.0
var strike_cd := 0.0
var flash := 0.0
var last_why := ""
var causes := {}
var _said := {}
var _tick := 0
var perks: Dictionary = {}

var load_now: int:
	get:
		var n := 0
		for j in jobs: n += int(j.size)
		return n
var capacity: int:
	get: return Items.BAG[bag].cap
var trail: bool:
	get: return bike.has("knobby") or cfg.get("bike", "road") == "trail"
var progress: float:
	get: return clampf(t / length, 0.0, 1.0)

func setup(c: Dictionary) -> void:
	cfg = c; length = c.get("length", 1200.0); perks = c.get("perks", {}); var rider := int(c.get("rider", 0)); var sd := int(c.get("seed", 0))
	if sd: rng.seed = sd; seed(sd)
	else: rng.randomize()
	city = City.get_city(); city.clock = 0.0; city.set_closed({})
	hp_max = 100.0 + 10.0 * perks.get("hp", 0) + (25.0 if rider == 1 else (-15.0 if rider == 2 else 0.0)); hp = hp_max; max_missed = 3 + int(perks.get("strike", 0)); rerolls = int(perks.get("reroll", 0))
	if rider == 1: gear["shove"] = 1
	if rider == 3: gear["news"] = 1
	flow_need = _need()
	var i := _start_door(city.hood_pos(c.get("hood", "Midtown"))); var e := city.edges[int(city.doors[i][2])]; var r := city.nearest_edge(city.door_pos(i)); pos = city.at(e, r.s, e.bike if e.has_bike else e.w * 0.25); heading = city.dir.angle(); trailer_ang = heading
	world = WorldView.new(); add_child(world); traffic = Traffic.new(self); crowd = Crowd.new(self); events = Events.new(self); foes = Foes.new(self); gearsys = Gear.new(self); dispatch = Dispatch.new(self)
	view = ActorView.new(); view.run = self; view.z_index = 4; add_child(view); cam = Camera2D.new(); cam.position_smoothing_enabled = false; add_child(cam); cam.position = pos
	dispatch.find_services()

func _start_door(p: Vector2) -> int:
	var best := 0; var bd := 1e18
	for i in city.doors.size():
		var e := city.edges[int(city.doors[i][2])]; var d := p.distance_squared_to(city.door_pos(i))
		if d < bd and e.has_bike and e.length > 300: bd = d; best = i
	return best

func _ready() -> void:
	cam.make_current(); _resize(); world.update_view(pos, half, 99); traffic.fill(); crowd.fill()
	say("DISPATCH: PICK A JOB, CHECK YOUR MAP, GET MOVING.")

func _resize() -> void:
	var s := Vector2(get_viewport_rect().size) if is_inside_tree() else Vector2(1920, 1080)
	var z := zoom_for(s.y); cam.zoom = Vector2(z, z); half = s / z * 0.5
static func zoom_for(h: float) -> float: return clampf(roundf(h / 540.0 * 2.0) / 2.0 * float(Save.settings.get("zoom", 1.0)), 0.5, 6.0)

func has(id: String) -> bool: return parts.has(id) or bike.has(id)
func inj(id: String) -> bool: return id in injuries
func evolved(id: String) -> bool: return gear.has(Items.EVOLVE[id].id)
## Does the rider hold what opens this kind of blocked street?
func opens(kind: String) -> bool:
	var g: String = Items.BLOCK_KEY[kind]; return evolved(g) or (int(gear.get(g, 0)) >= 3 and parts.has(Items.EVOLVE[g].part))
func say(s: String) -> void: radio = {"text": s, "t": 6.0}; Sound.play("radio", -8)
func pop(p: Vector2, s: String, c := Color("fffaec")) -> void:
	pops.append({"p": p, "s": s, "c": c, "t": 1.2})
	if pops.size() > 16: pops.pop_front()

func _physics_process(dt: float) -> void:
	if frozen or over or not offer.is_empty(): return
	step(dt)

func step(dt: float) -> void:
	_tick += 1; t += dt; city.clock += dt
	if t >= length: finish("SHIFT OVER"); return
	inv = maxf(0, inv - dt); shake = maxf(0, shake - dt * 24); strike_cd -= dt; flash = maxf(0, flash - dt); radio.t = maxf(0, radio.t - dt)
	for p: Dictionary in pops: p.t -= dt; p.p.y -= 16 * dt
	pops = pops.filter(func(p: Dictionary) -> bool: return p.t > 0)
	for f: Dictionary in fx: f.t -= dt
	fx = fx.filter(func(f: Dictionary) -> bool: return f.t > 0)
	edge_now = city.nearest_edge(pos)
	_ride(dt)
	if over: return
	var c := pos + vel * 0.55; cam.position = cam.position.lerp(c, 1.0 - exp(-4.0 * dt)); world.update_view(cam.position, half)
	traffic.step(dt); crowd.step(dt); foes.step(dt); gearsys.step(dt); events.step(dt); dispatch.step(dt); _services(dt)
	if not offers_waiting.is_empty() and offer.is_empty() and down <= 0: _open_offer(offers_waiting.pop_front())
	_sounds()

func _sounds() -> void:
	if _tick % 10: return
	Sound.loop("bike_loop", speed > 40 and down <= 0, -26 + speed * 0.03)
	var k := ""; var bd := 900.0
	for q in closures:
		var d := events.distance(q, pos)
		if d < bd: bd = d; k = q.kind
	Sound.loop("parade_loop", k == "parade", -6 - bd * 0.02); Sound.loop("riot_loop", k == "riot" or k == "protest", -6 - bd * 0.02); Sound.loop("crowd_loop", k == "party", -6 - bd * 0.02)
	Sound.music("music_rush" if length - t < minf(120, length * 0.15) else ("music_shift2" if progress > 0.5 else "music_shift1"))

func _want() -> Vector2:
	if control == "bot": return input_dir
	var v := Input.get_vector("left", "right", "up", "down", 0.3); return v
func _factor(ter: int) -> float:
	var kn := trail
	match ter:
		City.T.BIKE: return 1.12 if not edge_now.is_empty() and city.edges[edge_now.e].kind == City.K.GREENWAY else 1.07
		City.T.DRIVE: return 1.1
		City.T.WALK: return 0.78
		City.T.PLAZA, City.T.COBBLE: return 0.9
		City.T.PATH: return 0.95
		City.T.GRASS: return 0.95 if kn else 0.5
		City.T.TRAIL: return 1.02 if kn else 0.5
		City.T.LOT: return 1.05 if kn else 0.27
		City.T.RUBBLE: return 1.0 if kn and bike.has("reinforced") else (0.6 if kn or bike.has("reinforced") else 0.2)
	return 1.0

func _ride(dt: float) -> void:
	surface = city.terrain(pos.x, pos.y); var want := _want(); var paved := surface in [City.T.ROAD, City.T.BIKE, City.T.DRIVE, City.T.PATH, City.T.PLAZA]; tow = maxf(0, tow - dt)
	if down > 0:
		down -= dt; vel *= exp(-3 * dt); heading += spin * dt; spin *= exp(-3 * dt)
		if down <= 0: down = 0; speed = 0; heading = want.angle() if want != Vector2.ZERO else heading
	else:
		var top: float = (212.0 if cfg.get("bike", "road") == "trail" else 228.0) * (1.0 + 0.02 * perks.get("speed", 0)) * (1.05 if int(cfg.get("rider", 0)) == 2 else 1.0)
		if bike.has("slick") and paved: top *= 1.13
		if bike.has("knobby") and paved: top *= 0.96
		if bag == "trailer": top *= 0.95
		var mx: float = top * _factor(surface)
		if tow > 0: mx *= 1.35
		if events.pushing: mx *= 0.7
		var brakes := parts.has("brakes")
		if want != Vector2.ZERO:
			var d := wrapf(want.angle() - heading, -PI, PI); var back := absf(d) > 2.2 and speed > 70
			var r := (6.8 - 2.4 * clampf(speed / 228.0, 0, 1)) * (1.28 if brakes else 1.0) * (0.66 if inj("wrist") else 1.0) * (0.8 if bag == "rack" else (0.72 if bag == "trailer" else 1.0))
			if back: speed -= (620.0 if brakes else 430.0) * dt
			else:
				heading += clampf(d, -r * dt, r * dt)
				speed = minf(mx, speed + (120.0 if inj("ankle") else (195.0 if bike.has("suspension") else 215.0)) * dt) if speed < mx else maxf(mx, speed - 420 * dt)
			pedal += speed * dt * 0.045
		else: speed = maxf(0, speed - (420.0 if speed > mx else (220.0 if brakes else 140.0)) * dt)
		if inj("wheel") and speed > 60: heading += 0.35 * dt
		vel = vel.lerp(Vector2.from_angle(heading) * speed, 1.0 - exp(-(14.0 if brakes else 11.0) * dt))
		if surface == City.T.LOT and not trail and speed > 20: _hint("lot", "NEED KNOBBY TIRES")
	var was := pos; _move(dt); dist += pos.distance_to(was)
	var v := vel.length()
	if v > 120 and down <= 0:
		clean += dt
		if carrying(): gain_flow(dt * (1.5 if clean > 6 else 0.9))
	if clean > 8 and hp < hp_max: hp = minf(hp_max, hp + 0.4 * dt)
	if parts.has("thermos") and hp < hp_max: hp = minf(hp_max, hp + 0.35 * dt)
	var hitch := pos - Vector2.from_angle(heading) * 28; var tb := hitch - Vector2.from_angle(trailer_ang) * 44; tb -= vel * dt; trailer_ang = (hitch - tb).angle()
	if bag == "trailer" and down <= 0:
		if city.clearance(tb.x, tb.y) < 9 and v > 60: speed *= 1.0 - minf(1, dt * 2.5); _hint("trailer", "TRAILER CAUGHT")
		crowd.sweep(tb, 19)
	_ground_hazards()

func carrying() -> bool:
	for j in jobs:
		if j.stage == "drop": return true
	return false
func _hint(k: String, s: String) -> void:
	if t - _said.get(k, -99.0) > 2.5: _said[k] = t; pop(pos + Vector2(0, -26), s, UI.YEL)

func blocked(p: Vector2) -> String:
	if not trail and city.cp.has_point(p):
		var q := city.terrain(p.x, p.y)
		if q == City.T.GRASS or q == City.T.TRAIL: return "park"
	return events.blocked(p)

func _move(dt: float) -> void:
	var r := 9.0 if parts.has("narrow") else 11.0; var n := pos + vel * dt; var why := blocked(n)
	if why != "" and blocked(pos) == "":
		var s := Vector2(n.x, pos.y)
		if blocked(s) != "": s = Vector2(pos.x, n.y)
		if blocked(s) != "": s = pos
		var hard := vel.length() > 150 and inv <= 0; vel = (s - pos) / maxf(dt, 0.001); speed = minf(speed, maxf(40.0, vel.length())); n = s
		if why == "park": _hint("park", "NEED KNOBBY TIRES")
		else:
			_hint("block", "NO WAY THROUGH: " + Items.BLOCK_NAME[why])
			if hard: shake = 4; inv = 0.5; clean = 0; Sound.play("hit", -6)
	var c := city.clearance(n.x, n.y)
	if c < r:
		var g := city.push_dir(n.x, n.y)
		if g != Vector2.ZERO:
			n += g * (r - c); _wall(g)
			if city.clearance(n.x, n.y) < 1.5 and city.clearance(pos.x, pos.y) > 1.5: n = pos
		else: n = pos; vel = Vector2.ZERO
	var q := world.prop_hit(n, r - 2)
	if q.z > 0: var g := (n - Vector2(q.x, q.y)).normalized(); n = Vector2(q.x, q.y) + g * (q.z + r - 2); _wall(g)
	pos = n
func _wall(g: Vector2) -> void:
	var into := -vel.dot(g)
	if into <= 0: return
	vel += g * into
	if into > 150 and inv <= 0 and down <= 0: speed *= 0.35; shake = 4; inv = 0.5; Sound.play("hit"); pop(pos + Vector2(0, -30), "OOF", UI.RED); hurt(3, "wall")
	else: speed = minf(speed, maxf(40.0, vel.length()))

func _ground_hazards() -> void:
	if down > 0 or _tick % 2: return
	for hz: Array in world.hazards.get(Vector2i(pos / 1024.0), []):
		if (hz[1] as Vector2).distance_squared_to(pos) < 196 and _said.get(hz[1], -9.0) < t - 3:
			_said[hz[1]] = t
			if (hz[0] as String).begins_with("steam"): continue
			Sound.play("pothole")
			if bike.has("suspension"): continue
			speed *= 0.6; shake = 3; pop(pos + Vector2(0, -28), "POTHOLE!" if (hz[0] as String).begins_with("pot") else "RUBBLE!", UI.YEL)
			if speed > 70: hurt(2, "pothole")

func _need() -> float: return 26.0 * pow(1.17, level - 1) * sqrt(length / 1200.0)
func gain_flow(v: float) -> void:
	if not carrying() and v < 5: return
	flow += v * (1.0 + 0.06 * perks.get("flow", 0)) * (1.15 if int(cfg.get("rider", 0)) == 3 else 1.0)
	if flow >= flow_need: flow -= flow_need; level += 1; flow_need = _need(); offers_waiting.append("FLOW BONUS")
func near_miss(v: float) -> void: near += 1; gain_flow(v)

func hurt(v: float, why: String) -> void:
	hp -= v; hits += 1; causes[why] = int(causes.get(why, 0)) + 1; clean = 0; flow = maxf(0, flow - 2); flash = 0.25; var c := 25.0 * hp_max / 100.0; var n := int((hp_max - hp) / c)
	if injuries.size() < mini(n, 5) and hp > 0:
		var pool: Array = ["wrist", "ankle", "ribs", "head", "wheel"].filter(func(k: String) -> bool: return not inj(k) and not (k == "wheel" and bike.has("reinforced")))
		if why == "pothole" and "wheel" in pool: pool = ["wheel"]
		if not pool.is_empty(): var k: String = pool[rng.randi() % pool.size()]; injuries.append(k); pop(pos + Vector2(0, -46), Items.INJURY[k][0] + "!", UI.RED)
	if hp <= 0: hp = 0; finish("YOU GOT CARTED OFF")
func crash(v: Vector2, dmg: float) -> void:
	if OS.has_environment("RUSH_DEBUG"): _debug_crash()
	shake = 9; Sound.play("crash"); inv = 2.6; down = 1.25; vel = v; speed = 0; spin = 12; pop(pos + Vector2(0, -30), "CRASH!", UI.RED); clean = 0
	crowd.gawk()
	if parts.has("helmet") and helmet_ready: helmet_ready = false; hits += 1; pop(pos + Vector2(0, -46), "HELMET!", UI.GRN)
	else: hurt(dmg, "car")
func heal(v: float) -> void: hp = minf(hp_max, hp + v)
func strike(why: String) -> void:
	if strike_cd > 0: return
	strike_cd = 30; missed += 1; combo = 0; Sound.play("late"); var n := max_missed - missed
	if n <= 0: finish("FIRED: %d MISSED ORDERS" % missed)
	else: say("%s %s." % [why, "ONE MORE AND YOU'RE FIRED" if n == 1 else "%d MORE AND YOU'RE FIRED" % n])

func _services(dt: float) -> void:
	if _tick % 60 == 0: dispatch.find_services()
	var on := false
	for s: Dictionary in services:
		if pos.distance_squared_to(s.at) > 34 * 34: continue
		var ok: bool = hp < hp_max if s.kind == "bodega" else ("wheel" in injuries if s.kind == "shop" else injuries.any(func(k: String) -> bool: return k != "wheel"))
		if not ok or s.get("used", -999.0) > t - 45: continue
		on = true; heal_t += dt
		if heal_t > 1.4:
			heal_t = 0; s.used = t; Sound.play("heal")
			if s.kind == "bodega": heal(30 + 10 * perks.get("bodega", 0)); pop(pos + Vector2(0, -34), "PATCHED UP", UI.GRN)
			elif s.kind == "shop": injuries.erase("wheel"); pop(pos + Vector2(0, -34), "WHEEL TRUED", UI.GRN)
			else: injuries = injuries.filter(func(k: String) -> bool: return k == "wheel"); pop(pos + Vector2(0, -34), "ALL FIXED UP", UI.GRN)
			dispatch.used[s.at] = t
	if not on: heal_t = 0

# ---- upgrades
func _pool() -> Dictionary:
	var w := {}; var gears := gear.keys().map(func(k: String) -> String: return _base(k)); var full := gears.size() >= 4
	for k: String in Items.GEAR:
		if evolved(k): continue
		var l := int(gear.get(k, 0))
		if l == 0 and full: continue
		if l < 5: w[k] = 4.0 if l > 0 else 1.6
	for k: String in Items.PARTS:
		if parts.has(k) or parts.size() >= 6: continue
		w[k] = 1.0
		for g: String in Items.EVOLVE:
			if Items.EVOLVE[g].part == k and gear.has(g): w[k] = 4.0
	for k: String in Items.BIKE:
		if bike.has(k) or bike.has(Items.BIKE[k].get("not", "")) or (k == "knobby" and cfg.get("bike", "road") == "trail"): continue
		w[k] = 1.8 if k == "knobby" else 0.9
	for k: String in ["bigbag", "hotbag", "rack", "trailer"]:
		if Items.BAG[k].cap > capacity and not (k == "trailer" and bag != "rack"): w[k] = 1.2
	if hp < hp_max * 0.7: w["sandwich"] = 2.0
	return w
func _base(k: String) -> String:
	for g: String in Items.EVOLVE:
		if Items.EVOLVE[g].id == k: return g
	return k
func ready_to_evolve() -> Array[String]:
	var out: Array[String] = []
	for g: String in Items.EVOLVE:
		if int(gear.get(g, 0)) >= 5 and parts.has(Items.EVOLVE[g].part): out.append(Items.EVOLVE[g].id)
	return out
func _open_offer(why: String) -> void:
	var w := _pool(); var out: Array[String] = []; var n := 3 + int(perks.get("choice", 0))
	if why == "FAST DELIVERY":
		for k in ready_to_evolve(): out.append(k)
	while out.size() < n and not w.is_empty():
		var sum := 0.0
		for k: String in w: sum += w[k]
		var r := rng.randf() * sum
		for k: String in w:
			r -= w[k]
			if r <= 0: out.append(k); w.erase(k); break
	if out.is_empty(): tips += 5; return
	offer = out.slice(0, n); offer_why = why; Sound.play("levelup"); offered.emit()
func reroll() -> void:
	if rerolls > 0 and not offer.is_empty(): rerolls -= 1; _open_offer(offer_why)
func take(i: int) -> void:
	if i < 0 or i >= offer.size(): return
	var id := offer[i]; offer = []; give(id); Sound.play("evolve" if Items.kind(id) == "evolved" else "pickup")
func give(id: String) -> void:
	match Items.kind(id):
		"gear": gear[id] = int(gear.get(id, 0)) + 1
		"evolved": gear.erase(_base(id)); gear[id] = 1
		"part": parts[id] = 1
		"bike": bike[id] = 1
		"bag": bag = id; trailer_ang = heading
		_: heal(35)
	if id == "knobby": say("KNOBBY TIRES ON. EMPTY LOTS AND PARK TRAILS ARE OPEN TO YOU NOW.")
	for k: String in Items.BLOCK_KEY:
		if opens(k) and not _said.has("open" + k): _said["open" + k] = t; say("YOU CAN PUSH THROUGH A %s NOW." % Items.BLOCK_NAME[k])

func accept(i: int) -> void: dispatch.accept(i)
func decline(i: int) -> void: dispatch.decline(i)
func abandon() -> void: finish("SHIFT ENDED EARLY")
func result(why: String) -> Dictionary:
	return {"why": why, "tips": tips, "done": done, "missed": missed, "level": level, "t": t, "hits": hits, "near": near, "best_combo": best_combo, "dist": dist, "gear": gear.duplicate(), "parts": parts.duplicate()}
func finish(why: String) -> void:
	if over: return
	over = true; frozen = true
	for k in ["bike_loop", "parade_loop", "riot_loop", "crowd_loop"]: Sound.loop(k, false)
	last_why = why; ended.emit(result(why))
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and world: world = null
func _enter_tree() -> void:
	if is_inside_tree(): get_viewport().size_changed.connect(_resize)
func _exit_tree() -> void:
	if get_viewport().size_changed.is_connected(_resize): get_viewport().size_changed.disconnect(_resize)
func _debug_crash() -> void:
	var n: Traffic.Car = null; var bd := 1e9
	for c in traffic.cars:
		if c.pos.distance_to(pos) < bd: bd = c.pos.distance_to(pos); n = c
	if n == null: return
	var e := city.edges[edge_now.e]; print("  crash t=%.0f me v=%.0f car=%s v=%.0f rel=%.0f deg turning=%s parked=%s door=%.1f ahead=%.0f side=%.0f gap=%.0f street=%s w=%.0f s=%.0f/%.0f off=%.0f light=%d" % [t, vel.length(), n.kind, n.v, rad_to_deg(wrapf(heading - n.h, -PI, PI)), not n.turn.is_empty(), n.parked > 0, n.door, (pos - n.pos).dot(Vector2.from_angle(n.h)), (pos - n.pos).cross(Vector2.from_angle(n.h)), n.gap, e.name, e.w, edge_now.s, e.length, edge_now.off, city.light(e.b, e.group[1])])
