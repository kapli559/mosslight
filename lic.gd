extends SceneTree
func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); f.store_string("MOSSLIGHT\n\nMade with Godot Engine (https://godotengine.org/license)\n\n" + Engine.get_license_text() + "\n\nParts used inside Godot Engine:\n")
	for c in Engine.get_copyright_info(): for q in c.parts: f.store_string("- %s: %s (%s)\n" % [c.name, "; ".join(q.copyright), q.license])
	f.store_string("\nScanned plants, ground, rocks and skies: Poly Haven (https://polyhaven.com), CC0.\nEverything else (bugs, mushrooms, world, sounds, music, story) was made for this game.\n"); quit()
