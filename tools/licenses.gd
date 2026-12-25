extends SceneTree
## Writes the engine's own licence texts, which every build must ship with. godot --headless --path . --script tools/licenses.gd -- OUTFILE
func _init() -> void:
	var out := "RUSH is made with Godot Engine.\n\n" + Engine.get_license_text() + "\n\nThird-party parts of the engine:\n"
	for q: Dictionary in Engine.get_copyright_info():
		out += "\n" + str(q.name) + "\n"
		for p: Dictionary in q.parts: out += "  (c) " + "; ".join(PackedStringArray(p.copyright)) + "\n  License: " + str(p.license) + "\n"
	var l := Engine.get_license_info()
	for k: String in l: out += "\n\n==== " + k + " ====\n" + str(l[k])
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(out); quit()
