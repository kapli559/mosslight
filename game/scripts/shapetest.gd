extends SceneTree
## Every solid shape must stop the player's capsule at its outside. "-- flip" turns the shapes inside out: then this test must fail.
func _initialize() -> void:
	var flip := "flip" in OS.get_cmdline_user_args()
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/col.json")); var f := FileAccess.get_file_as_bytes("res://assets/world/col.bin").to_float32_array()
	var i := 0; var at := {}; var placed := {}
	for q in JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json")).solids: # the way it stands in the world: turned and stretched
		if not placed.has(q[0]): placed[q[0]] = Basis(Vector3(q[2], q[6], q[10]), Vector3(q[3], q[7], q[11]), Vector3(q[4], q[8], q[12]))
	for k in c:
		var v := PackedVector3Array(); var o := int(c[k][1]); v.resize(int(c[k][2]))
		for j in v.size():
			var e := (j - j % 3 + 2 - j % 3) if flip else j
			v[j] = Vector3(f[o + e * 3], f[o + e * 3 + 1], f[o + e * 3 + 2])
		if c[k][0] == "hull": continue
		var s := ConcavePolygonShape3D.new(); s.set_faces(v)
		var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = s; b.add_child(cs); var p := Vector3(i * 1500.0, 0, 0); b.transform = Transform3D(placed.get(k, Basis()), p); root.add_child(b)
		if placed.has(k): for j in v.size(): v[j] = placed[k] * v[j]
		at[k] = [p, v]; i += 1
	var me := CharacterBody3D.new(); var mc := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.4; cap.height = 1.7; mc.shape = cap; me.add_child(mc); root.add_child(me)
	for w in 4: await physics_frame
	var bad := 0
	for k in at:
		var p: Vector3 = at[k][0]; var v: PackedVector3Array = at[k][1]; var n := 0; var through := 0; var why := ""; var base := Vector3.ZERO; var vol := 0.0 # which side is outside comes from the volume, not from the winding Godot expects
		for q in v: base += q / v.size()
		if k.begins_with("trunk"): base = Vector3(base.x, -14, base.z)
		for j in range(0, v.size(), 3): vol += (v[j] - base).dot((v[j + 1] - base).cross(v[j + 2] - base))
		for t in 60: # start outside a triangle and walk at it in steps as small as in the game
			var j := int(v.size() / 3.0 * t / 60.0) * 3; var mid := (v[j] + v[j + 1] + v[j + 2]) / 3.0; var nn := (v[j + 1] - v[j]).cross(v[j + 2] - v[j]).normalized() * signf(vol)
			if absf(nn.y) > 0.5 or nn == Vector3.ZERO: continue
			n += 1; me.global_position = p + mid + nn * 2.0
			for w in 30: if me.move_and_collide(-nn * 0.12): break
			if (me.global_position - p - mid).dot(nn) < 0.0: through += 1; why += " %.1f,%.1f,%.1f" % [mid.x, mid.y, mid.z]
		if through > 0: bad += 1
		print("SHAPE %-28s tries %2d  walks in %2d %s" % [k, n, through, why.left(90)])
	print("SHAPES BAD ", bad, " of ", at.size(), "  flipped" if flip else ""); quit()
