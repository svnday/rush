extends Node
## Autoload "Save": progress and settings in user://rush.json. Written to a temp file, then renamed, so a crash cannot corrupt it.

const DEFAULTS := {
	"version": 1, "bank": 0, "shifts": 0, "perks": {}, "riders": [0], "bikes": ["road"], "hoods": ["Midtown"],
	"last": {"rider": 0, "bike": "road", "hood": "Midtown"},
	"best": {"tips": 0, "done": 0, "combo": 0, "level": 0},
	"settings": {"music": 0.7, "sfx": 0.8, "zoom": 1.0, "fullscreen": false, "shake": true, "map_pause": true, "shift_len": 1200},
}
var data: Dictionary = DEFAULTS.duplicate(true)
var settings: Dictionary:
	get: return data.settings
var bank: int:
	get: return int(data.bank)
	set(v): data.bank = maxi(0, v)

func _init() -> void: load_file()

func path() -> String:
	var p := OS.get_environment("RUSH_SAVE")
	return p if p != "" else "user://rush.json"

func load_file() -> void:
	data = DEFAULTS.duplicate(true); var p := path(); var tmp := p + ".tmp"
	if FileAccess.file_exists(p):
		var d: Variant = _parse(p)
		if d is Dictionary: _merge(data, d); _tidy(); return
		DirAccess.copy_absolute(p, p + ".bad")
		push_warning("RUSH: save file was unreadable, kept a copy as " + p + ".bad")
	if FileAccess.file_exists(tmp):
		var d: Variant = _parse(tmp)
		if d is Dictionary: _merge(data, d); _tidy()

func _parse(p: String) -> Variant:
	var j := JSON.new()
	return j.data if j.parse(FileAccess.get_file_as_string(p)) == OK else null

## Copies saved values over the defaults, but only where the type fits.
func _merge(into: Dictionary, from: Dictionary) -> void:
	for k: Variant in from:
		var v: Variant = from[k]
		if not into.has(k): into[k] = v
		elif into[k] is Dictionary and v is Dictionary: _merge(into[k], v)
		elif into[k] is int and (v is float or v is int): into[k] = int(v)
		elif into[k] is float and (v is float or v is int): into[k] = float(v)
		elif typeof(into[k]) == typeof(v): into[k] = v

## JSON has no integers and a file can be edited by hand: put every value back in range.
func _tidy() -> void:
	bank = int(data.bank)
	var perks := {}
	for k: String in Items.PERKS:
		if data.perks.get(k) is float: perks[k] = clampi(int(data.perks[k]), 0, Items.PERKS[k].cost.size())
	data.perks = perks
	var riders := [0]
	for v: Variant in data.riders:
		if v is float and int(v) > 0 and int(v) < Items.RIDERS.size() and int(v) not in riders: riders.append(int(v))
	data.riders = riders
	data.bikes = ["road"] + (data.bikes as Array).filter(func(v: Variant) -> bool: return v is String and v != "road" and Items.BIKES.has(v))
	data.hoods = ["Midtown"] + (data.hoods as Array).filter(func(v: Variant) -> bool: return v is String and v != "Midtown" and Items.STARTS.has(v))
	if data.last.rider not in data.riders: data.last.rider = 0
	if data.last.bike not in data.bikes: data.last.bike = "road"
	if data.last.hood not in data.hoods: data.last.hood = "Midtown"
	var s := settings
	s.music = clampf(s.music, 0, 1); s.sfx = clampf(s.sfx, 0, 1); s.zoom = clampf(s.zoom, 0.75, 1.5)
	if s.shift_len not in [300, 600, 1200]: s.shift_len = 1200

func perk(id: String) -> int: return int(data.perks.get(id, 0))

func flush() -> void:
	var p := path(); var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null: push_warning("RUSH: cannot write the save file: " + error_string(FileAccess.get_open_error())); return
	var ok := f.store_string(JSON.stringify(data, "\t")); f.close()
	if not ok: push_warning("RUSH: the save file was not fully written, keeping the old one"); return
	var e := DirAccess.rename_absolute(p + ".tmp", p)
	if e != OK: push_warning("RUSH: cannot replace the save file: " + error_string(e))
