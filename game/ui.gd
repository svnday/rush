extends Node
## Autoload "UI": colours, bitmap text, panels, icons and the input map. Everything is drawn in "UI pixels" (see SPEC, Screen).

const CREAM := Color8(255, 250, 236)
const YEL := Color8(255, 220, 90)
const GRN := Color8(140, 226, 150)
const RED := Color8(255, 143, 122)
const INK := Color8(26, 20, 36)
const PANEL := Color8(32, 27, 46)
const GOLD := Color8(206, 166, 96)
const DIM := Color8(158, 148, 172)
const SLOT := Color8(58, 50, 78)
const BLUE := Color8(86, 164, 236)
const BLUE2 := Color8(134, 198, 250)
const BOX := Color8(232, 58, 48)
const BOX2 := Color8(255, 104, 88)

var font: Font
var big: Font
var pad := false                  # was the last input from a gamepad?
var _ui: Texture2D
var _icons: Dictionary = {}
var _riders: Texture2D
var _rider_at: Dictionary = {}

func _init() -> void:
	font = load("res://assets/font.fnt"); big = load("res://assets/fontbig.fnt"); _ui = load("res://assets/sprites.png")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	for k: String in d:
		if k.begins_with("i_"): var q: Array = d[k]; _icons[k.substr(2)] = Rect2(q[0], q[1], q[2], q[3])
	_actions()

# ---- input
func _actions() -> void:
	var key := func(k: Key) -> InputEvent:
		var e := InputEventKey.new(); e.physical_keycode = k; e.device = -1
		return e
	var btn := func(b: JoyButton) -> InputEvent:
		var e := InputEventJoypadButton.new(); e.button_index = b; e.device = -1
		return e
	var axis := func(a: JoyAxis, v: float) -> InputEvent:
		var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; e.device = -1
		return e
	var map := {
		"left": [key.call(KEY_A), key.call(KEY_LEFT), btn.call(JOY_BUTTON_DPAD_LEFT), axis.call(JOY_AXIS_LEFT_X, -1.0)],
		"right": [key.call(KEY_D), key.call(KEY_RIGHT), btn.call(JOY_BUTTON_DPAD_RIGHT), axis.call(JOY_AXIS_LEFT_X, 1.0)],
		"up": [key.call(KEY_W), key.call(KEY_UP), btn.call(JOY_BUTTON_DPAD_UP), axis.call(JOY_AXIS_LEFT_Y, -1.0)],
		"down": [key.call(KEY_S), key.call(KEY_DOWN), btn.call(JOY_BUTTON_DPAD_DOWN), axis.call(JOY_AXIS_LEFT_Y, 1.0)],
		"ok": [key.call(KEY_ENTER), key.call(KEY_KP_ENTER), key.call(KEY_SPACE), btn.call(JOY_BUTTON_A)],
		"back": [key.call(KEY_ESCAPE), btn.call(JOY_BUTTON_B)],
		"map": [key.call(KEY_TAB), key.call(KEY_M), btn.call(JOY_BUTTON_Y)],
		"pause": [key.call(KEY_ESCAPE), key.call(KEY_P), btn.call(JOY_BUTTON_START)],
		"decline": [key.call(KEY_X), btn.call(JOY_BUTTON_LEFT_SHOULDER)],
		"cycle": [btn.call(JOY_BUTTON_X)],
		"reroll": [key.call(KEY_R), btn.call(JOY_BUTTON_X)],
		"zoom_in": [key.call(KEY_EQUAL), key.call(KEY_KP_ADD), key.call(KEY_E), axis.call(JOY_AXIS_TRIGGER_RIGHT, 1.0)],
		"zoom_out": [key.call(KEY_MINUS), key.call(KEY_KP_SUBTRACT), key.call(KEY_Q), axis.call(JOY_AXIS_TRIGGER_LEFT, 1.0)],
	}
	for i in 4:
		var k: Array = [[KEY_1, KEY_KP_1], [KEY_2, KEY_KP_2], [KEY_3, KEY_KP_3], [KEY_4, KEY_KP_4]][i]
		map["pick%d" % (i + 1)] = [key.call(k[0]), key.call(k[1])]
		if i < 3: map["call%d" % (i + 1)] = [key.call(k[0]), key.call(k[1])]
	for a: String in map:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.5)
		for e: InputEvent in map[a]: InputMap.action_add_event(a, e)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.5): pad = true
	elif e is InputEventKey or e is InputEventMouseButton: pad = false

# ---- layout
func scale_now() -> float: return maxf(1.0, floorf(minf(get_window().size.y / 360.0, get_window().size.x / 640.0)))
func size() -> Vector2: return (Vector2(get_window().size) / scale_now()).floor()

# ---- drawing
func panel(c: CanvasItem, r: Rect2, border := GOLD, fill := PANEL) -> void:
	c.draw_rect(r, border); c.draw_rect(r.grow(-1), fill)

func clean(s: String) -> String: return s.to_upper().replace("©", "(C)").replace("’", "'")

## Draws text with its top left corner at pos.
func text(c: CanvasItem, pos: Vector2, s: String, color := CREAM, use_big := false) -> void:
	if use_big: c.draw_string(big, pos + Vector2(0, 16), clean(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
	else: c.draw_string(font, pos + Vector2(0, 8), clean(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
## Both fonts are monospaced, so widths need no measuring.
func text_w(s: String, use_big := false) -> float: return maxf(0.0, clean(s).length() * (13.0 if use_big else 6.0) - (2.0 if use_big else 1.0))
func text_c(c: CanvasItem, pos: Vector2, s: String, color := CREAM, use_big := false) -> void: text(c, Vector2(roundf(pos.x - text_w(s, use_big) * 0.5), pos.y), s, color, use_big)
func text_r(c: CanvasItem, pos: Vector2, s: String, color := CREAM, use_big := false) -> void: text(c, Vector2(pos.x - text_w(s, use_big), pos.y), s, color, use_big)
## Text with a 1 px outline, for drawing over busy backgrounds.
func text_o(c: CanvasItem, pos: Vector2, s: String, color := CREAM, line := INK, use_big := false) -> void:
	for o: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]: text(c, pos + o, s, line, use_big)
	text(c, pos, s, color, use_big)
## Cuts text to a width.
func fit(s: String, w: float) -> String:
	var n := int((w + 1) / 6.0)
	return s if s.length() <= n else s.left(maxi(0, n - 2)).strip_edges() + ".."
func lines(s: String, w: float) -> PackedStringArray:
	var out := PackedStringArray(); var line := ""; var n := int((w + 1) / 6.0)
	for word in s.split(" ", false):
		if line != "" and line.length() + 1 + word.length() > n: out.append(line); line = word
		else: line = word if line == "" else line + " " + word
	if line != "": out.append(line)
	return out
## Wrapped text; returns the y below the last line.
func para(c: CanvasItem, pos: Vector2, s: String, w: float, color := CREAM, centre := false) -> float:
	for l in lines(s, w):
		if centre: text_c(c, Vector2(pos.x + w * 0.5, pos.y), l, color)
		else: text(c, pos, l, color)
		pos.y += 11
	return pos.y

func icon(c: CanvasItem, id: String, pos: Vector2, tint := Color.WHITE, mul := 1.0) -> void:
	if id == "cube": id = "box"
	if _icons.has(id): c.draw_texture_rect_region(_ui, Rect2(pos, _icons[id].size * mul), _icons[id], tint)

const HEART := [" ## ## ", "#######", "#######", "#######", " ##### ", "  ###  ", "   #   "]
## A 9x9 heart, fill 0, 1 or 2 halves.
func heart(c: CanvasItem, pos: Vector2, fill: int) -> void:
	for y in 7:
		var row: String = HEART[y]; var a := row.find("#"); var b := row.rfind("#") + 1
		c.draw_rect(Rect2(pos + Vector2(a, y), Vector2(b - a + 2, 3)), INK)
	for y in 7:
		var row: String = HEART[y]
		for x in 7:
			if row[x] == "#": c.draw_rect(Rect2(pos + Vector2(x + 1, y + 1), Vector2.ONE), (Color8(236, 72, 84) if x < (0 if fill == 0 else (4 if fill == 1 else 7)) else Color8(78, 68, 96)) if not (fill > 0 and x == 1 and y == 1) else Color8(255, 160, 160))

## A small filled triangle. Unlike draw_colored_polygon it cannot fail on tiny shapes.
func tri(c: CanvasItem, a: Vector2, b: Vector2, d: Vector2, color: Color) -> void: c.draw_primitive(PackedVector2Array([a, b, d]), PackedColorArray([color, color, color]), PackedVector2Array())

## The red delivery bag used on tickets and as the frame of the logo.
func red_bag(c: CanvasItem, r: Rect2, label := "") -> void:
	c.draw_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), BOX); c.draw_rect(Rect2(r.position + Vector2(1, r.size.y - 2), Vector2(r.size.x - 2, 2)), Color8(168, 34, 40)); c.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), BOX2)
	c.draw_rect(Rect2(r.position + Vector2(1, 5), Vector2(r.size.x - 2, 1)), Color8(168, 34, 40))
	var m := (r.position + r.size * 0.5).floor()
	if label == "": c.draw_rect(Rect2(m + Vector2(-6, -4), Vector2(4, 13)), CREAM); c.draw_rect(Rect2(m + Vector2(2, -4), Vector2(4, 13)), CREAM)
	else: text_c(c, m + Vector2(1, -7), label, CREAM, true)

## Diagonal hatching inside a rect; lines stay fixed to `origin` so they do not swim when the view moves.
func hatch(c: CanvasItem, r: Rect2, color: Color, step := 6.0, origin := Vector2.ZERO, width := 1.0) -> void:
	if r.size.x <= 0 or r.size.y <= 0: return
	var o := origin.x + origin.y; var a := r.position; var b := r.end; var k := ceilf((a.x + a.y - o) / step) * step + o; var pts := PackedVector2Array()
	while k < b.x + b.y: var x0 := maxf(a.x, k - b.y); var x1 := minf(b.x, k - a.y); pts.append(Vector2(x0, k - x0)); pts.append(Vector2(x1, k - x1)); k += step
	if pts.size() > 1: c.draw_multiline(pts, color, width)

## Key hints: "[ENTER] OK" for the keyboard, pad names for a gamepad.
func keys(kb: String, gp: String) -> String: return gp if pad else kb

## The rider sprite as [texture, region, anchor], angle step 0-31.
func rider(id: int, bike: String, bag := "cube", ang := 0, foot := 0) -> Array:
	if _riders == null:
		_riders = load("res://assets/player.png"); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/player.json"))
		for k: String in d: var q: Array = d[k]; _rider_at[k] = [Rect2(q[0], q[1], q[2], q[3]), Vector2(q[4], q[5])]
	var a: Array = _rider_at.get("r%d_%s_%s_%d_%d" % [id, bike, bag, foot, ang], [Rect2(), Vector2()])
	return [_riders, a[0], a[1]]
func draw_rider(c: CanvasItem, pos: Vector2, id: int, bike: String, ang := 0, tint := Color.WHITE, mul := 1.0) -> void:
	var q := rider(id, bike, "cube", ang); c.draw_texture_rect_region(q[0], Rect2(pos - q[2] * mul, (q[1] as Rect2).size * mul), q[1], tint)

static func clock(s: float) -> String: var n := maxi(0, ceili(s)); return "%d:%02d" % [n / 60, n % 60]
