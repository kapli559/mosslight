class_name Bug extends Node3D
## One insect: friend, stranger, enemy or boss. Legs and wings are animated on the graphics card.

# mode, health, speed, damage, reach, sight, hostile, scale, radius, height it flies at, drops, voice
const KINDS := {
	"ant_red": {"mode": 0, "hp": 30, "spd": 8.0, "dmg": 8, "reach": 2.6, "sight": 30, "foe": true, "r": 1.1, "drops": {"chitin": 0.85}, "snd": "chitter"},
	"ant_soldier": {"mode": 0, "hp": 75, "spd": 7.2, "dmg": 16, "reach": 3.4, "sight": 34, "foe": true, "size": 1.55, "r": 1.7, "drops": {"chitin": 1.6}, "snd": "chitter"},
	"ant_black": {"mode": 0, "hp": 25, "spd": 6.0, "dmg": 4, "reach": 2.4, "sight": 0, "foe": false, "size": 0.85, "r": 1.0, "drops": {"chitin": 0.6}, "snd": "chitter"},
	"ant_queen": {"mode": 0, "hp": 999, "spd": 0.0, "foe": false, "r": 2.5}, "stag": {"mode": 0, "hp": 200, "spd": 4.0, "dmg": 10, "reach": 3.5, "sight": 0, "foe": false, "r": 2.0, "drops": {"chitin": 2.0}, "snd": "growl"},
	"ladybug": {"mode": 0, "hp": 30, "spd": 4.5, "foe": false, "r": 1.6, "drops": {}, "flits": true, "alt": 7.0}, "snail": {"mode": 2, "hp": 60, "spd": 0.8, "foe": false, "r": 2.2, "drops": {}},
	"caterpillar": {"mode": 2, "hp": 25, "spd": 1.8, "foe": false, "r": 1.6, "drops": {}}, "hopper": {"mode": 0, "hp": 35, "spd": 3.0, "foe": false, "r": 1.6, "drops": {}, "hops": true},
	"butterfly": {"mode": 1, "hp": 12, "spd": 7.0, "foe": false, "r": 1.2, "alt": 14.0, "drops": {"nectar": 0.4}}, "moth": {"mode": 1, "hp": 12, "spd": 6.0, "foe": false, "r": 1.2, "alt": 12.0, "drops": {}},
	"dragonfly": {"mode": 3, "hp": 20, "spd": 24.0, "foe": false, "r": 1.4, "alt": 12.0, "drops": {}}, "strider": {"mode": 0, "hp": 15, "spd": 9.0, "foe": false, "r": 1.2, "water": true, "drops": {}},
	"spider": {"mode": 0, "hp": 95, "spd": 10.5, "dmg": 20, "reach": 3.8, "sight": 36, "foe": true, "size": 1.25, "r": 1.9, "drops": {"silk": 1.3, "chitin": 0.5}, "snd": "hiss", "leap": 4.0},
	"wasp": {"mode": 3, "hp": 42, "spd": 13.0, "dmg": 13, "reach": 3.0, "sight": 40, "foe": true, "size": 1.2, "r": 1.3, "alt": 6.0, "drops": {"stinger": 0.8, "chitin": 0.7}, "snd": "wingbuzz"},
	"boss_mantis": {"mesh": "mantis", "mode": 4, "hp": 760, "spd": 9.5, "dmg": 19, "reach": 7.5, "sight": 90, "foe": true, "size": 1.9, "r": 3.2, "drops": {}, "snd": "hiss", "boss": "The Green Knight", "leap": 6.5},
	"boss_weaver": {"mesh": "spider", "mode": 0, "hp": 1350, "spd": 10.5, "dmg": 22, "reach": 8.5, "sight": 95, "foe": true, "size": 3.4, "r": 4.6, "drops": {}, "snd": "hiss", "boss": "The Weaver", "leap": 8.0, "shoots": "web", "calls": "spider"},
	"boss_warden": {"mesh": "stag", "mode": 0, "hp": 2300, "spd": 11.0, "dmg": 28, "reach": 9.5, "sight": 110, "foe": true, "size": 3.6, "r": 5.6, "drops": {}, "snd": "growl", "boss": "The Gloomwarden", "leap": 7.0, "shoots": "spore", "calls": "ant_red"}}

static var mats := {}
static var piv: Dictionary = {}

var kind := ""
var k: Dictionary
var hp := 30.0
var max_hp := 30.0
var foe := false
var dead := false
var gloomed := false
var npc := ""                  # story characters stand still, talk and cannot be hurt
var quest := false             # spawned by a quest: never despawns
var ridden := false
var home := Vector3.ZERO
var size := 1.0
var radius := 1.0
var front := 1.0               # how far the head and the tail reach from the middle
var tail := 1.0
var vel := Vector3.ZERO
var yaw := 0.0
var mesh: MeshInstance3D
var wings: MeshInstance3D
var goal := Vector3.ZERO
var think := 0.0
var rest := 0.0
var angry := false
var cool := 0.0
var strike := -1.0
var special := 5.0
var leap_t := -1.0
var phase := randf() * 10.0
var open := 0.0
var gait := randf() * 6.0       # where the legs are in their step
var pace := 1.9                 # how fast the legs must go so the feet do not slide
var jolt := 0.0                 # shaken by a hit
var squash := 0.0               # pressed flat by a landing
var lean := Vector2.ZERO
var flash := 0.0
var alt := 0.0
var fly_k := 0.0               # 0 on the ground, 1 fully in the air
var die_t := 0.0
var up := Vector3.UP
var nest := false
var seen := 0.0                # seconds since the health bar was last useful
var voice: AudioStreamPlayer3D

static func material(m: String, mode: int, wing := false, tint := Color.WHITE) -> ShaderMaterial:
	var key := m + str(wing) + str(tint)
	if not mats.has(key):
		if piv.is_empty(): piv = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bugs.json"))
		var arr := PackedVector3Array(); arr.resize(18); var p: Dictionary = piv[m]
		var kn := PackedVector3Array(); for q in p.get("knee", []): kn.append(Vector3(q[0], q[1], q[2]))
		kn.resize(4)
		for i in 18: if p.has(str(i)): arr[i] = Vector3(p[str(i)][0], p[str(i)][1], p[str(i)][2])
		mats[key] = World.shader_mat("wing" if wing else "bug", {"grain": World.noise_tex(false, 0.02), "piv": arr, "knee": kn, "mode": mode, "tint": Vector3(tint.r, tint.g, tint.b), "sss": 0.6 if m in ["snail", "caterpillar"] else 0.0})
	return mats[key]

static func make(what: String, at: Vector3, opt := {}) -> Bug:
	var b := Bug.new(); b.kind = what; b.k = KINDS[what]; b.home = at; b.goal = at; var m: String = b.k.get("mesh", what); var tint: Color = opt.get("tint", Color.WHITE)
	b.size = b.k.get("size", 1.0) * opt.get("scale", 1.0) * (1.0 if opt.has("npc") or b.k.has("boss") else randf_range(0.88, 1.14)); b.radius = b.k.r * (b.size if not b.k.has("size") else 1.0); b.max_hp = b.k.hp; b.hp = b.max_hp; b.foe = b.k.foe; b.npc = opt.get("npc", ""); b.gloomed = opt.get("gloom", b.k.has("boss") and what != "boss_mantis"); b.quest = opt.get("quest", false); b.alt = b.k.get("alt", 0.0)
	b.mesh = MeshInstance3D.new(); b.mesh.mesh = World.meshes[m]; b.mesh.material_override = material(m, b.k.mode, false, tint); b.mesh.scale = Vector3.ONE * b.size; b.add_child(b.mesh); b.pace = 5.53 / piv[m].get("reach", 2.9); var box := b.mesh.mesh.get_aabb(); b.front = -box.position.z * b.size * 0.72; b.tail = box.end.z * b.size * 0.72
	if World.meshes.has(m + "_wings"): b.wings = MeshInstance3D.new(); b.wings.mesh = World.meshes[m + "_wings"]; b.wings.material_override = material(m, b.k.mode, true); b.wings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.wings.scale = b.mesh.scale; b.add_child(b.wings)
	if what == "boss_warden": # the fungus that wears him
		for i in 7: var p := World.prop("cluster_glow"); p.position = Vector3(randf_range(-0.7, 0.7), 1.15, randf_range(-0.6, 1.4)); p.scale = Vector3.ONE * randf_range(0.2, 0.42); p.rotation = Vector3(randf_range(-0.4, 0.4), randf() * TAU, randf_range(-0.4, 0.4)); b.mesh.add_child(p)
		var l := OmniLight3D.new(); l.light_color = Color(0.3, 0.9, 1.0); l.light_energy = 6.0; l.omni_range = 30; l.position.y = 8; b.add_child(l)
	b.position = at; b.nest = at.y < World.NEST_Y * 0.5; b.yaw = opt.get("yaw", randf() * TAU); b.fly_k = 1.0 if b.k.mode in [1, 3] else 0.0
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	G.world.add_child(b); G.bugs.append(b); b.home.y = b.floor_y(at); b._shade()
	if b.k.get("snd", "") == "wingbuzz": b.voice = G.sfx.loop3d("wingbuzz", b, -8.0)
	return b

func _exit_tree() -> void: G.bugs.erase(self)
func nose() -> float: return front / 0.72 # the real tip of the head; "front" is a little less, for bumping into
func reach() -> float: return nose() + 2.6
func push_out(p: Vector3) -> Vector3: # keeps the player outside the body
	var o := p - global_position; if o.y > radius * 1.25 or o.y < -2.5: return Vector3.ZERO
	var w := radius * 0.5; var f := -global_basis.z; var q := o - f * clampf(o.dot(f), minf(0.0, w - tail), maxf(0.0, front - w)); q.y = 0.0; var l := q.length(); return Vector3.ZERO if l > w + 0.55 or l < 0.01 else q / l * (w + 0.55 - l)
func center() -> Vector3: return global_position + up * radius * 0.7

func _shade() -> void:
	for m in [mesh, wings]:
		if m == null: continue
		m.set_instance_shader_parameter("phase", gait); m.set_instance_shader_parameter("open", open)
		if m == mesh: m.set_instance_shader_parameter("gloom", 1.0 if gloomed else 0.0)

func floor_y(p: Vector3) -> float:
	if nest: return G.world._nest_floor(p).y
	if k.get("water", false): return maxf(G.world.water_at(p.x, p.z), G.world.ground(p.x, p.z))
	return G.world.ground(p.x, p.z)

func _process(d: float) -> void:
	if ridden: _anim(d, 1.0, 1.0); return
	var pp := G.player.global_position; var dist := global_position.distance_to(pp)
	if dist > 230.0 and not k.has("boss"): visible = false; return
	visible = true; d = minf(d, 0.05)
	if dead: _dying(d); return
	cool -= d; seen += d; flash = move_toward(flash, 0.0, d * 5.0)
	if npc != "": _stand(d, pp, dist); return
	think -= d
	if think <= 0.0: think = randf_range(0.18, 0.3); _decide(pp, dist)
	_move(d, pp, dist)

func _stand(d: float, pp: Vector3, dist: float) -> void: # story characters
	if dist < 26.0: yaw = lerp_angle(yaw, atan2(-(pp.x - position.x), -(pp.z - position.z)), 1.0 - exp(-d * 1.6))
	position.y = home.y + (alt * 0.35 + sin(Time.get_ticks_msec() * 0.0013) * 0.6 if k.mode == 1 else 0.0); fly_k = 1.0 if k.mode == 1 else 0.0
	_place(d, 0.0); _anim(d, 0.0, 0.45 if k.mode == 1 else 0.0)

func _decide(pp: Vector3, dist: float) -> void:
	var can_see: bool = foe and not G.player.dead and dist < k.get("sight", 0.0) * (2.0 if angry else 0.4 if G.player.crouch and not k.has("boss") else 1.0) and G.story.busy <= 0
	if foe and can_see and not angry: angry = true; G.sfx.at(k.get("snd", "chitter"), global_position, 0.0, 1.0 / sqrt(size))
	if angry and (dist > k.get("sight", 30.0) * 2.4 or G.player.dead): angry = false; goal = home
	if angry: goal = pp; return
	if rest > 0.0: rest -= 0.25; return
	if Vector2(goal.x - position.x, goal.z - position.z).length() < 2.5 + radius or randf() < 0.01:
		var a := randf() * TAU; var r := randf_range(8.0, 45.0 if alt > 0.0 else 26.0); goal = home + Vector3(cos(a) * r, 0, sin(a) * r)
		if not nest: goal.x = clampf(goal.x, -715, 715); goal.z = clampf(goal.z, -715, 715)
		if k.get("water", false) and G.world.water_at(goal.x, goal.z) - G.world.ground(goal.x, goal.z) < 0.8: goal = home
		if randf() < 0.55: rest = randf_range(0.5, 5.0)
		if k.get("flits", false): alt = k.alt if randf() < 0.4 else 0.0
	if not nest and not k.get("water", false) and alt == 0.0 and G.world.water_at(position.x, position.z) > G.world.ground(position.x, position.z) + 0.4: goal = home

func _move(d: float, pp: Vector3, dist: float) -> void:
	var flying: bool = k.mode in [1, 3] or alt > 0.0; fly_k = move_toward(fly_k, 1.0 if flying else 0.0, d * 0.9)
	var to := Vector3(goal.x - position.x, 0, goal.z - position.z); var l := to.length(); var spd: float = k.spd * (1.25 if flying and k.mode == 0 else 1.0) * (1.0 if angry else 0.45 if foe else 1.0)
	if rest > 0.0 and not angry: spd = 0.0
	if angry:
		_fight(d, pp, dist)
		var want: float = nose() + 1.5 + (0.0 if k.mode != 3 else sin(phase) * 1.0)
		if l < want: spd *= -0.6 if l < want * 0.8 else 0.0
		if strike >= 0.0: spd *= 0.15
		if k.mode == 3 and cool > 0.4: to = to.rotated(Vector3.UP, 1.3) # wasps circle between stings
	var dir := to.normalized() if l > 0.1 else Vector3.ZERO
	if leap_t >= 0.0:
		leap_t += d; position += vel * d; vel.y -= 30.0 * d
		if leap_t > 0.25 and position.y <= floor_y(position): position.y = floor_y(position); leap_t = -1.0; _land(pp)
		_place(d, 0.0); _anim(d, 0.3, 0.6); return
	for b in G.bugs: # keep some elbow room
		if b != self and not b.dead and absf(b.position.x - position.x) < 6.0: var o := position - b.position; o.y = 0; var gap := radius + b.radius; if o.length_squared() < gap * gap: dir += o.normalized() * 0.7
	vel = vel.lerp(dir * spd, 1.0 - exp(-d * (5.0 if angry else 2.0))); var step := vel * d
	if step.length_squared() > 1e-6 and not flying: step = _avoid(step)
	position += step
	var y := floor_y(position)
	if k.get("hops", false) and vel.length() > 1.0: y += absf(sin(phase * 0.35)) * 3.0
	if flying or fly_k > 0.0:
		var h: float = (alt if not angry else clampf(pp.y + 0.6 - y, 0.5, 30.0) if cool < 0.35 else 5.0) + sin(phase * 0.21) * 1.4; position.y = lerpf(position.y, y + h * smoothstep(0.0, 1.0, fly_k), 1.0 - exp(-d * (3.5 if angry else 1.2)))
		if fly_k <= 0.0: position.y = y
	else: position.y = lerpf(position.y, y, 1.0 - exp(-d * 14.0))
	var face := pp - position if angry else vel
	if Vector2(face.x, face.z).length() > 0.3: yaw = lerp_angle(yaw, atan2(-face.x, -face.z), 1.0 - exp(-d * (7.0 if angry else 3.0)))
	_place(d, vel.length()); _anim(d, smoothstep(0.02, 0.2, vel.length() / maxf(k.spd, 0.5)) * (1.0 - fly_k), fly_k)

func _avoid(step: Vector3) -> Vector3: # slide around stones and trunks
	if Engine.get_process_frames() % 2 == get_instance_id() % 2 and G.player.global_position.distance_squared_to(global_position) > 3600.0: return step
	var q := PhysicsRayQueryParameters3D.create(position + Vector3(0, 0.9 * size, 0), position + Vector3(0, 0.9 * size, 0) + step.normalized() * (radius + 1.2)); q.exclude = [G.player.get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or h.normal.y > 0.75: return step
	var n := Vector3(h.normal.x, 0, h.normal.z).normalized(); return step.slide(n) + n * 0.02

func _place(d: float, _s: float) -> void:
	var n := Vector3.UP
	if fly_k < 0.5 and not nest and not k.get("water", false): n = G.world.normal(position.x, position.z)
	up = up.lerp(n, 1.0 - exp(-d * 6.0)).normalized(); var f := Vector3(-sin(yaw), 0, -cos(yaw)); f = (f - up * f.dot(up)).normalized()
	basis = Basis(up.cross(-f).normalized(), up, -f)

func _anim(d: float, walk: float, op: float) -> void:
	phase += d * (vel.length() * 1.9 / size + 0.4); open = move_toward(open, op, d * 3.0); var v := vel.length(); gait += d * minf(v * pace / size, 26.0) * (-1.0 if v > 0.3 and vel.dot(-basis.z) < -0.2 * v else 1.0); jolt = move_toward(jolt, 0.0, d * 2.6); squash = move_toward(squash, 0.0, d * 2.4)
	var t := Time.get_ticks_msec() * 0.001; var w := 0.0; var s := 0.0 # draw back, then snap forward
	if strike >= 0.0: w = smoothstep(0.0, 0.34, strike) * (1.0 - smoothstep(0.36, 0.44, strike)); s = smoothstep(0.36, 0.45, strike) * (1.0 - smoothstep(0.5, 0.8, strike))
	lean = lean.lerp(Vector2(vel.dot(basis.x), vel.dot(-basis.z)) / maxf(k.spd, 1.0) * (0.32 if fly_k > 0.5 else 0.07), 1.0 - exp(-d * 5.0)); var j := jolt * jolt; var flat := sin(squash * PI) * 0.22
	mesh.rotation = Vector3(w * 0.24 - s * 0.2 - lean.y + sin(gait * 2.0) * 0.012 * walk, sin(t * 47.0) * j * 0.10, -lean.x + sin(gait) * 0.03 * walk + sin(t * 39.0) * j * 0.12); mesh.position = Vector3(0, (w * 0.14 - flat * 0.35) * radius + (sin(t * lerpf(3.0, 13.0, open) + 2.0) * 0.16 * size if k.mode == 1 and fly_k > 0.5 else 0.0), w * 0.35 * radius - minf(s * 0.8 * radius, 1.6)); mesh.scale = Vector3(1.0 + flat * 0.5 + j * 0.05, 1.0 - flat - j * 0.08, 1.0 + flat * 0.5) * size
	if wings: wings.transform = mesh.transform
	mesh.set_instance_shader_parameter("phase", gait); mesh.set_instance_shader_parameter("walk", walk); mesh.set_instance_shader_parameter("open", open); mesh.set_instance_shader_parameter("flash", flash)
	mesh.set_instance_shader_parameter("bite", clampf(1.0 - absf(strike - 0.45) * 5.0, 0.0, 1.0) if strike >= 0.0 else 0.0)
	if wings: wings.set_instance_shader_parameter("open", open); wings.set_instance_shader_parameter("phase", gait); wings.visible = open > 0.05 or k.mode == 3

# ------------------------------------------------------------------ fighting
func _fight(d: float, pp: Vector3, dist: float) -> void:
	if strike >= 0.0:
		strike += d
		if strike >= 0.45 and strike - d < 0.45 and dist < reach() + 1.0 and absf(pp.y - position.y) < 4.0 + radius * 1.5: G.player.hurt(k.dmg * (1.25 if gloomed and not k.has("boss") else 1.0), self)
		if strike > 0.8: strike = -1.0; cool = randf_range(0.8, 1.5) * (0.75 if k.has("boss") and hp < max_hp * 0.4 else 1.0)
		return
	if dist < reach() and cool <= 0.0 and (k.has("boss") or G.bugs.filter(func(b): return b.strike >= 0.0).size() < 2): strike = 0.0; G.sfx.at("bite", global_position, -4.0, 1.0 / sqrt(size)); return
	special -= d
	if special > 0.0 or not k.has("leap"): return
	var rage := hp < max_hp * 0.5; special = randf_range(2.5, 4.0) if rage else randf_range(4.0, 6.5); var pick := randf()
	if k.has("shoots") and pick < 0.45 and dist > 10.0: _shoot(pp)
	elif k.has("calls") and pick > 0.8 and G.bugs.filter(func(b): return b.kind == k.calls and not b.dead and b.quest).size() < 3:
		for i in 2: var a := randf() * TAU; var b := Bug.make(k.calls, position + Vector3(cos(a), 0, sin(a)) * (radius + 6.0), {"gloom": true, "quest": true}); b.angry = true
		G.sfx.at(k.snd, global_position, 4.0, 0.6)
	elif dist > reach() * 1.2 and dist < 46.0: # jump at the player
		var t := 0.85; var gap := Vector3(pp.x - position.x, 0, pp.z - position.z); vel = gap.normalized() * maxf(gap.length() - nose() - 0.8, 0.0) / t; vel.y = (pp.y - position.y) / t + 15.0 * t; leap_t = 0.0; G.sfx.at(k.get("snd", "hiss"), global_position, 2.0, 0.85)

func _land(pp: Vector3) -> void:
	vel = Vector3.ZERO; cool = 0.7; squash = 1.0; G.world.thump(position, minf(size * 0.6, 2.0)); G.sfx.at("thud", global_position, 2.0, 1.3 / sqrt(size)); G.main.puff(position, Color(0.4, 0.32, 0.22), 10 + int(size * 8), size)
	if position.distance_to(pp) < reach(): G.player.hurt(k.dmg * 1.1, self)
	if size > 1.8: G.player.shake(0.6)

func _shoot(pp: Vector3) -> void:
	var web: bool = k.shoots == "web"; var n := 1 if web else (8 if hp < max_hp * 0.5 else 5); G.sfx.at("spit", global_position, 2.0, 0.8)
	for i in n:
		var from := center() + Vector3(0, radius, 0); var to := pp + Vector3(0, 0.8, 0) + G.player.velocity * 0.35; var v := (to - from).normalized() * (30.0 if web else 22.0); v = v.rotated(Vector3.UP, (i - (n - 1) / 2.0) * 0.22); v.y += from.distance_to(to) * 0.12
		G.main.shot(from, v, k.dmg * (0.4 if web else 0.6), false, Color(0.95, 0.97, 1.0) if web else Color(0.3, 0.95, 1.0), 2.2 if web else 0.0)

func hurt(dmg: float, dir: Vector3) -> void:
	if dead or npc != "" or ridden: return
	G.ui.hit_t = 1.0; G.ui.hit_dead = hp <= dmg; hp -= dmg; flash = 1.0; jolt = 1.0; seen = 0.0; vel += dir * 9.0 / size; G.sfx.at("hit", center(), 0.0, randf_range(0.9, 1.1) / sqrt(sqrt(size))); G.main.puff(center(), Color(0.35, 0.95, 1.0) if gloomed else Color(0.75, 0.85, 0.35), 12, 0.7)
	if foe:
		for b in G.bugs: if b.foe and b.position.distance_to(position) < 26.0: b.angry = true
	else: goal = position + dir * 40.0; rest = 0.0
	if not k.has("boss") and strike < 0.35: strike = -1.0; cool = maxf(cool, 0.35)
	if hp <= 0.0: _die()

func _die() -> void:
	dead = true; die_t = 0.0; angry = false; G.sfx.at("die", center(), 2.0, 1.1 / sqrt(size))
	if voice: voice.queue_free(); voice = null
	for it in k.get("drops", {}):
		var c: float = k.drops[it]; var n := int(c) + (1 if randf() < c - int(c) else 0)
		for i in n: G.story.drop(it, position + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)))
	G.story.killed(kind)

func _dying(d: float) -> void: # flips on its back, legs curled
	die_t += d; flash = move_toward(flash, 0.0, d * 4.0); var y := floor_y(position); position.y = move_toward(position.y, y + radius * 0.5, d * 14.0)
	var t := smoothstep(0.0, 0.55, die_t); mesh.rotation = Vector3(0, 0, PI * t + sin(die_t * 9.0) * 0.22 * exp(-die_t * 1.6) * t); mesh.position = Vector3(0, size * (0.9 * t + 1.3 * sin(minf(die_t * 1.9, 1.0) * PI)), 0); gait += d * 16.0 * exp(-die_t * 1.3) # rolls over, the legs kick a last time
	if wings: wings.visible = false
	mesh.set_instance_shader_parameter("phase", gait); mesh.set_instance_shader_parameter("walk", exp(-die_t * 1.5)); mesh.set_instance_shader_parameter("open", t * smoothstep(0.3, 1.6, die_t)); mesh.set_instance_shader_parameter("flash", flash); mesh.set_instance_shader_parameter("gloom", maxf(0.0, (1.0 if gloomed else 0.0) - die_t * 0.5))
	if die_t > 7.0: mesh.scale = Vector3.ONE * size * clampf(8.0 - die_t, 0.01, 1.0)
	if die_t > 8.0: queue_free()
