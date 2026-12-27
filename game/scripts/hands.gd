class_name Hands extends Node3D
## Both hands. Every pose is a place, a turn and the bend of the fingers; the hands glide from one pose to the next.
## Poses are written for the right hand, the left one is its mirror image.

const HOLD := Vector3(0, -0.036, -0.040)  # where a handle lies in the closed hand
const GRIP := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
const FIST := [Vector4(0.86, 0.9, 0.94, 1.0), Vector4(0.75, 0.95, 0.95, 1.0)]
const OPEN := [Vector4(0.1, 0.14, 0.17, 0.2), Vector4(0.12, 0.1, 0.35, 1.0)]
const EASY := [Vector4(0.34, 0.4, 0.46, 0.52), Vector4(0.3, 0.3, 0.7, 0.9)]
const CLAW := [Vector4(0.62, 0.6, 0.62, 0.66), Vector4(0.45, 0.3, 0.3, 0.45)]
const AWAY := Vector3(0.42, -1.05, -0.45)
const CUTS := [ # time, place, turn of the blade: a slash from the right, one from the left, one from above
	[[0.0, Vector3(0.34, -0.34, -0.62), Vector3(1.02, 0.36, 0.0)], [0.2, Vector3(0.5, -0.12, -0.5), Vector3(1.35, -0.85, -0.5)], [0.36, Vector3(0.2, -0.2, -0.78), Vector3(0.42, 0.1, 0.45)], [0.52, Vector3(-0.22, -0.38, -0.68), Vector3(-0.05, 1.25, 0.8)], [0.68, Vector3(-0.28, -0.46, -0.6), Vector3(0.0, 1.45, 0.8)], [1.0, Vector3(0.34, -0.34, -0.62), Vector3(1.02, 0.36, 0.0)]],
	[[0.0, Vector3(0.34, -0.34, -0.62), Vector3(1.02, 0.36, 0.0)], [0.2, Vector3(-0.14, -0.2, -0.56), Vector3(0.95, 1.5, 0.7)], [0.36, Vector3(0.12, -0.22, -0.8), Vector3(0.32, 0.25, 0.9)], [0.52, Vector3(0.46, -0.3, -0.66), Vector3(0.1, -0.95, 1.1)], [0.68, Vector3(0.52, -0.36, -0.58), Vector3(0.15, -1.15, 1.0)], [1.0, Vector3(0.34, -0.34, -0.62), Vector3(1.02, 0.36, 0.0)]],
	[[0.0, Vector3(0.34, -0.34, -0.62), Vector3(1.02, 0.36, 0.0)], [0.22, Vector3(0.28, 0.0, -0.46), Vector3(2.15, 0.12, 0.0)], [0.36, Vector3(0.2, -0.16, -0.8), Vector3(0.75, 0.12, 0.05)], [0.5, Vector3(0.16, -0.44, -0.76), Vector3(-0.4, 0.16, 0.1)], [0.68, Vector3(0.16, -0.5, -0.7), Vector3(-0.5, 0.18, 0.1)], [1.0, Vector3(0.34, -0.34, -0.62), Vector3(1.02, 0.36, 0.0)]]]
var p: Player
var right := {}
var left := {}
var lantern: MeshInstance3D
var weapon: MeshInstance3D
var held_x := Transform3D(Basis(), Vector3(0.34, -1.2, -0.6)) # where the weapon is
var turned := 0.0                # how the fist sits around the handle
var rest := Transform3D()        # how the model lies in its own handle
var away := 1.0                  # 1 = weapon put away
var reach_t := -1.0              # taking something
var drink_t := -1.0
var throw_t := -1.0
var combo := 0
var kick := Vector3.ZERO         # how much a swing pulls the head along
var push := 0.0                  # hands on the edge while climbing up
var fall := 0.0
var swing_v := Vector2.ZERO      # the lantern dangles
var swing_p := Vector2.ZERO
var trail: MeshInstance3D
var trail_pts: Array = []

func _init(player: Player) -> void:
	p = player; right = _hand(false); left = _hand(true); lantern = _part("lantern"); lantern.scale = Vector3.ONE * 0.95; add_child(lantern)
	trail = MeshInstance3D.new(); trail.mesh = ImmediateMesh.new(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true; trail.material_override = m; trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(trail)

static func _part(n: String) -> MeshInstance3D: var m := World.prop(n, "hand"); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
func _hand(mirror: bool) -> Dictionary:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/hand.json")); var pv := PackedVector3Array(); var ax := PackedVector3Array()
	for q in j.piv: pv.append(Vector3(q[0], q[1], q[2]))
	for q in j.axis: ax.append(Vector3(q[0], q[1], q[2]))
	var n := Node3D.new(); add_child(n); var m := MeshInstance3D.new(); m.mesh = World.meshes.hand2; m.material_override = World.shader_mat("hand", {"piv": pv, "axis": ax, "grain": World.noise_tex(false, 0.02)}); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.scale.x = -1.0 if mirror else 1.0; m.extra_cull_margin = 2.0; n.add_child(m)
	return {"n": n, "m": m.material_override, "mirror": mirror, "at": AWAY, "q": Quaternion.IDENTITY, "c": Vector4.ONE * 0.4, "t": Vector4(0.3, 0.3, 0.7, 1.0), "w": Vector3.ZERO}

func hold(n: String) -> void: # draw another weapon
	if weapon: weapon.queue_free(); weapon = null
	if n == "": return
	weapon = _part(n); add_child(weapon); var b := Basis(Vector3.RIGHT, -PI / 2); rest = Transform3D(b, b * Vector3(0, 0.09, 0)) if n == "w_sling" else Transform3D(); away = 1.0; right.at = AWAY

func elbow(o: Vector3) -> Vector3: return Vector3(0.6 + 0.35 * (o.x - 0.34), -0.86 + 0.45 * (o.y + 0.34), 0.02)
func around(x: Transform3D) -> float: # the fist sits so that the arm comes from the elbow
	var e := x.basis.inverse() * (elbow(x.origin) - x.origin); return atan2(-e.x, e.y)
func fist(x: Transform3D, a: float) -> Transform3D: var b := x.basis * Basis(Vector3.BACK, a) * GRIP; return Transform3D(b, x.origin - b * HOLD) # where the hand is when the handle is here
func blade(o: Vector3, turn: Vector3) -> Transform3D: var x := Transform3D(Basis.from_euler(turn), o); return fist(x, around(x))
func _pose(h: Dictionary, x: Transform3D, f: Array, d: float, speed := 14.0) -> void:
	var k := 1.0 - exp(-d * speed); var o := x.origin; var q := x.basis.get_rotation_quaternion()
	if h.mirror: q = Quaternion(q.x, -q.y, -q.z, q.w); o.x = -o.x
	h.at = h.at.lerp(o, k); h.q = h.q.slerp(q, k); h.c = h.c.lerp(f[0], 1.0 - exp(-d * speed * 1.2)); h.t = h.t.lerp(f[1], 1.0 - exp(-d * speed * 1.2)); 
	var el: Vector3 = elbow(Vector3(absf(h.at.x) if h.at.x * (-1.0 if h.mirror else 1.0) > 0.0 else -absf(h.at.x), h.at.y, h.at.z)); if h.mirror: el.x = -el.x
	var dir: Vector3 = (h.q.inverse() * (el - h.at)).normalized(); if h.mirror: dir.x = -dir.x
	var ang := minf(acos(clampf(dir.z, -1.0, 1.0)), 1.35); var ax := Vector3.BACK.cross(dir); h.w = h.w.lerp(ax.normalized() * ang if ax.length() > 0.001 else Vector3.ZERO, maxf(k, 0.4))
	h.n.transform = Transform3D(Basis(h.q), h.at); h.n.visible = h.at.y > -0.98; h.m.set_shader_parameter("curl", h.c); h.m.set_shader_parameter("thumb", h.t); h.m.set_shader_parameter("wrist", h.w)
func at(x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0) -> Transform3D: return Transform3D(Basis.from_euler(Vector3(rx, ry, rz)), Vector3(x, y, z))

func take() -> void: if reach_t < 0.0: reach_t = 0.0
func drink() -> void: drink_t = 0.0
func throw() -> void: throw_t = 0.0
func strike() -> void: combo = (combo + 1) % 3

func _cut(s: float) -> Transform3D:
	var c: Array = CUTS[combo]; var i := 0
	while i < c.size() - 2 and s > c[i + 1][0]: i += 1
	var a: float = clampf((s - c[i][0]) / (c[i + 1][0] - c[i][0]), 0.0, 1.0); a = a if i in [1, 2] else smoothstep(0.0, 1.0, a)
	var qa := Basis.from_euler(c[i][2]).get_rotation_quaternion(); var qb := Basis.from_euler(c[i + 1][2]).get_rotation_quaternion(); var q := qa.slerp(qb, a); var o: Vector3 = (c[i][1] as Vector3).lerp(c[i + 1][1], a)
	return Transform3D(Basis(q), o)

func tick(d: float, hv: float, walk: float, ground: bool) -> void:
	var t := Time.get_ticks_msec() * 0.001; var climbing := p.climb != Vector3.ZERO; var busy: bool = climbing or p.swimming or p.mount != null or not p.boat.is_empty() or p.gliding or not p.vault.is_empty()
	away = move_toward(away, 1.0 if busy or weapon == null else 0.0, d * 4.5); if weapon: weapon.visible = away < 0.6
	push = move_toward(push, 1.0 if not p.vault.is_empty() else 0.0, d * 6.0); fall = move_toward(fall, 1.0 if p.air > 0.25 and not busy else 0.0, d * 4.0); kick = kick.lerp(Vector3.ZERO, 1.0 - exp(-d * 8.0))
	for k in ["reach_t", "drink_t", "throw_t"]: var v: float = get(k); if v >= 0.0: v += d * (1.9 if k == "reach_t" else 1.0 if k == "drink_t" else 2.4); set(k, -1.0 if v >= 1.0 else v)
	var lag := Vector3(-p.sway.x, p.sway.y, 0) + Vector3(0, sin(t * 1.5) * 0.006 - p.dip * 0.5, 0); var sb := sin(p.bob); var run := clampf((hv - Player.WALK) / 3.0, 0.0, 1.0) * walk; var step := Vector3(sb * 0.022, absf(cos(p.bob)) * 0.026, sb * 0.03) * walk
	p.wetness_t = move_toward(p.wetness_t, 1.0 if p.swimming else 0.0, d * (4.0 if p.swimming else 0.06)); right.m.set_shader_parameter("wet", p.wetness_t); left.m.set_shader_parameter("wet", p.wetness_t)
	# both hands work together
	if busy:
		var ph := p.stroke
		if not p.vault.is_empty():
			var v := clampf(p.vault.t, 0.0, 1.0); for h in [right, left]: _pose(h, at(0.3, lerpf(0.02, -0.62, v), lerpf(-0.7, -0.5, v), lerpf(0.5, -0.35, v), 0.2, 0.1), CLAW if v < 0.5 else OPEN, d, 22.0)
		elif climbing:
			for h in [right, left]: var u := ph + (PI if h.mirror else 0.0); var up := 0.5 + 0.5 * sin(u); var off := maxf(0.0, cos(u)) if p.velocity.length() > 0.5 else 0.0; _pose(h, at(0.27 + off * 0.05, lerpf(-0.42, 0.16, up), -0.66 + off * 0.12, 1.25 - off * 0.35, 0.12, 0.12), OPEN if off > 0.45 else CLAW, d, 16.0)
		elif p.swimming:
			var go := clampf(p.velocity.length() / 5.0, 0.0, 1.0); var u := fposmod(ph / TAU * 1.15, 1.0); var a := smoothstep(0.25, 0.68, u) * (1.0 - smoothstep(0.7, 0.98, u)); var in_ := smoothstep(0.62, 0.8, u) * (1.0 - smoothstep(0.84, 1.0, u))
			for h in [right, left]:
				var s := at(lerpf(0.13, 0.56, a) - in_ * 0.08, -0.17 - in_ * 0.16 - a * 0.07, lerpf(-0.74, -0.5, a) + in_ * 0.2, -0.15 - a * 0.75, 0.1 - a * 1.0, -0.45 * a + 0.12); var idle := at(0.46 + 0.1 * sin(t * 1.7), -0.36 + 0.03 * sin(t * 3.4), -0.6, -0.25, -0.35, 0.22 * sin(t * 1.7 + 0.8))
				_pose(h, idle.interpolate_with(s, go), OPEN if go < 0.5 else [Vector4(0.1, 0.1, 0.1, 0.12), Vector4(0.25, 0.25, 1.0, 1.0)], d, 11.0)
		elif p.gliding:
			var s := sin(t * 2.0) * 0.012; _pose(right, blade(Vector3(0.235 + s, -0.2, -0.78), Vector3(PI / 2, 0.45, 0.0)), FIST, d); var l := blade(Vector3(0.235 + s, -0.42, -0.78), Vector3(PI / 2, -0.4, 0.0)); _left_at(l, FIST, d)
		elif p.mount: for h in [right, left]: _pose(h, at(0.33, -0.42 + 0.01 * sin(t * 13.0), -0.8, -0.25, 0.22, 0.25), CLAW, d)
		else: for h in [right, left]: _pose(h, at(0.62, -0.42 + 0.012 * sin(t * 1.1), -0.66, -0.35, 0.3, -0.75), CLAW, d)
	else:
		_right(d, lag + step, run, t); _left(d, lag, run, sb, t)
	# lantern
	lantern.visible = p.lamp_on and not busy; var goal := Vector2(p.sway.x * 5.0 + sb * 0.09 * walk, p.sway.y * 3.0 + absf(sb) * 0.06 * walk); swing_v += ((goal - swing_p) * 60.0 - swing_v * 4.0) * minf(d, 0.05); swing_p += swing_v * minf(d, 0.05)
	if lantern.visible: var o: Vector3 = left.n.transform * Vector3(0, -0.03, -0.045); var b := Basis.from_euler(Vector3(swing_p.y, 0.4, -swing_p.x)); lantern.transform = Transform3D(b.scaled(Vector3.ONE * 0.95), o - b * Vector3(0, 0.345, 0)); p.lamp.position = o + Vector3(0, -0.3, -0.05)
	_trail()

func _left_at(x: Transform3D, f: Array, d: float, speed := 14.0) -> void: # a pose given for the left side itself
	var b := x.basis; var q := b.get_rotation_quaternion(); q = Quaternion(q.x, -q.y, -q.z, q.w); _pose(left, Transform3D(Basis(q), Vector3(-x.origin.x, x.origin.y, x.origin.z)), f, d, speed)

func _right(d: float, off: Vector3, run: float, t: float) -> void:
	if weapon == null: _pose(right, at(0.4, lerpf(-1.05, -0.4, maxf(fall, run)) , -0.62, 0.1, 0.25, 0.3), EASY, d, 9.0); return
	var x := Transform3D(Basis.from_euler(Vector3(1.02, 0.36, 0.0)), Vector3(0.34, -0.34, -0.62)); var speed := 16.0
	if p.held == 2: x = Transform3D(Basis.from_euler(Vector3(1.5, 0.1, 0.0)), Vector3(0.2, -0.24, -0.72))
	x = x.interpolate_with(Transform3D(Basis.from_euler(Vector3(1.35, 0.75, 0.15)), Vector3(0.36, -0.42, -0.56)), run * 0.8 if p.held == 1 else 0.0)
	x.origin += off + Vector3(0.05, 0.06, 0.04) * fall; x.basis = Basis.from_euler(Vector3(fall * 0.25 + off.y * 0.8, off.x * 1.5, off.x * 0.8)) * x.basis
	x = x.interpolate_with(Transform3D(Basis.from_euler(Vector3(0.55, 1.3, 0.25)), Vector3(0.12, -0.2, -0.56)), p.block)
	if p.swing >= 0.0 and p.held == 1: x = _cut(p.swing); speed = 60.0
	elif p.swing >= 0.0: x.origin.z += 0.12 * (1.0 - p.swing); x.basis = Basis(Vector3.RIGHT, 0.25 * (1.0 - p.swing)) * x.basis; speed = 30.0
	x.origin.y -= away * 0.8; held_x = held_x.interpolate_with(x, 1.0 - exp(-d * speed)); turned = lerp_angle(turned, around(held_x), 1.0 - exp(-d * 24.0))
	weapon.transform = held_x * rest; _pose(right, fist(held_x, turned), FIST, d, 1000.0)

func _left(d: float, off: Vector3, run: float, sb: float, t: float) -> void:
	if drink_t >= 0.0: var u := smoothstep(0.0, 0.35, drink_t) * (1.0 - smoothstep(0.75, 1.0, drink_t)); _pose(left, at(0.12, lerpf(-0.75, -0.2, u), lerpf(-0.6, -0.42, u), 0.3 + 0.5 * smoothstep(0.35, 0.6, drink_t), 0.5, 2.7), [Vector4(0.42, 0.4, 0.42, 0.5), Vector4(0.2, 0.1, 1.0, 0.9)], d, 16.0)
	elif reach_t >= 0.0: var u := smoothstep(0.0, 0.42, reach_t) * (1.0 - smoothstep(0.55, 1.0, reach_t)); _pose(left, at(lerpf(0.34, 0.06, u), lerpf(-0.8, -0.27, u), lerpf(-0.45, -0.98, u), 0.25, -0.15, 0.35), OPEN if reach_t < 0.4 else FIST, d, 20.0)
	elif throw_t >= 0.0: var u := throw_t; _pose(left, at(0.22, lerpf(0.02, -0.16, u), lerpf(-0.42, -1.0, smoothstep(0.1, 0.4, u)), lerpf(1.3, -0.2, smoothstep(0.1, 0.45, u)), 0.0, 0.2), FIST if u < 0.25 else OPEN, d, 24.0)
	elif p.lamp_on: _pose(left, Transform3D(Basis.from_euler(Vector3(-0.2 + off.y, -0.35 + off.x, 0.15)), Vector3(0.42, -0.16 + sb * 0.014, -0.72) + Vector3(-off.x, off.y, 0)), FIST, d, 13.0)
	elif p.held == 2 and weapon: # pulls the band of the slingshot
		var pull := 1.0 if p.swing < 0.0 else smoothstep(0.45, 1.0, p.swing); _pose(left, at(-0.13, -0.2 + off.y - away * 0.8, lerpf(-0.78, -0.42, pull), 0.5, -0.5, 1.2), [Vector4(0.75, 0.8, 0.9, 0.95), Vector4(0.6, 0.75, 1.0, 1.0)], d, 30.0 if p.swing >= 0.0 else 14.0)
	elif p.block > 0.1 and weapon: _pose(left, at(0.3, -0.24, -0.62, 0.9, 0.35, -0.3), OPEN, d, 16.0)
	else: var u := maxf(run, fall); _pose(left, at(0.42 + 0.1 * fall, lerpf(-1.05, -0.42 + 0.06 * sb * run + 0.08 * fall, u), -0.6 - 0.12 * sb * run, 0.55 * run + 0.1 * fall, 0.3 - 0.4 * fall, 0.9 * run + 0.2 * fall) , EASY if run > fall else OPEN, d, 10.0)

func _trail() -> void: # the blade leaves a thin line of light in the air
	var m: ImmediateMesh = trail.mesh; m.clear_surfaces()
	if weapon and p.held == 1 and p.swing > 0.2 and p.swing < 0.62: var x: Transform3D = weapon.transform; var tip: float = weapon.mesh.get_aabb().position.z; trail_pts.append([x * Vector3(0, 0, tip * 0.45), x * Vector3(0, 0, tip)])
	elif trail_pts: trail_pts.pop_front()
	while trail_pts.size() > 9: trail_pts.pop_front()
	if trail_pts.size() < 3: return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in trail_pts.size(): var a := pow(float(i) / trail_pts.size(), 1.6) * 0.16; m.surface_set_color(Color(0.8, 0.95, 1.0, 0.0)); m.surface_add_vertex(trail_pts[i][0]); m.surface_set_color(Color(0.8, 0.95, 1.0, a)); m.surface_add_vertex(trail_pts[i][1])
	m.surface_end()
