class_name Player extends CharacterBody3D
## First-person hero: running, bouncing, swimming, gliding, riding the ladybug, fighting.

const EYE := 1.62
const TALL := 1.8
const LOW := 1.0                # crouching
const WALK := 7.6
const RUN := 12.8
const JUMP := 10.2
const GRAV := 22.0

var cam := Camera3D.new()
var hands: Hands
var weapon := ""                 # mesh of what the right hand holds
var wetness_t := 0.0             # hands stay wet for a while after a swim
var lamp := OmniLight3D.new()
var sail: Node3D                # the dandelion seed above your head
var yaw := 0.0
var pitch := 0.0
var sens := 0.0022
var fov := 78.0
var hp := 100.0
var max_hp := 100.0
var stam := 100.0
var dead := false
var safe := Vector3.ZERO        # where you wake up again
var gliding := false
var swimming := false
var mount: Bug = null
var boat: Dictionary = {}
var heading := 0.0
var hook := Vector3.INF         # where the silk line is stuck
var line: MeshInstance3D
var held := 1                   # 1 blade, 2 slingshot
var swing := -1.0
var hit_done := false
var block := 0.0
var block_t := 0.0
var cool := 0.0
var slow := 0.0
var trauma := 0.0
var bob := 0.0
var dip := 0.0
var air := 0.0
var last_vy := 0.0
var hurt_t := 0.0
var sway := Vector2.ZERO
var lamp_on := false
var launch := 0.0               # just thrown upwards: ignore the floor for a moment
var wind: AudioStreamPlayer
var hum: AudioStreamPlayer
var step_y := 0.0               # the camera catches up softly after a step
var vault := {}                 # pulling yourself over an edge: from, to, t, time
var climb := Vector3.ZERO       # direction out of the wall you hang on, zero when not climbing
var push_t := 0.0               # how long you have been walking against something
var stuck_t := 0.0
var body := CollisionShape3D.new()
var crouch := false
var eye := EYE
var under := false              # eyes below the water
var breath := 1.0
var stroke := 0.0
const DODGE := 0.36
var slide_t := 0.0               # crouching while running lets you slide
var dodge_t := 0.0               # nothing can hit you while this runs
var dodge_v := Vector3.ZERO
var hurt_from := Vector3.INF     # where the last hit came from
var auto := {}                  # used by the self-test to press keys

func _ready() -> void:
	var s := CapsuleShape3D.new(); s.radius = 0.42; s.height = TALL; body.shape = s; body.position.y = TALL * 0.5; add_child(body)
	floor_max_angle = deg_to_rad(60); floor_snap_length = 0.5; safe_margin = 0.02
	cam.top_level = true; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.near = 0.04; cam.far = 2800; cam.fov = fov; add_child(cam); cam.make_current()
	var at := CameraAttributesPractical.new(); at.dof_blur_far_enabled = true; at.dof_blur_far_distance = 150; at.dof_blur_far_transition = 260; at.dof_blur_amount = 0.035; cam.attributes = at
	hands = Hands.new(self); hands.scale = Vector3.ONE * 0.4; cam.add_child(hands) # small and close looks the same, but never pokes into bugs and walls
	lamp.light_color = Color(0.72, 0.95, 1.0); lamp.omni_range = 38; lamp.omni_attenuation = 0.7; lamp.light_energy = 0; lamp.shadow_enabled = true; lamp.light_volumetric_fog_energy = 0.6; hands.add_child(lamp)
	sail = Node3D.new(); var g := Hands._part("glider"); g.scale = Vector3.ONE * 1.0; sail.add_child(g); cam.add_child(sail); sail.visible = false
	line = MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.02; cy.bottom_radius = 0.02; cy.height = 1; cy.radial_segments = 6; line.mesh = cy; var lm := StandardMaterial3D.new(); lm.albedo_color = Color(0.95, 0.97, 1); lm.emission_enabled = true; lm.emission = Color(0.4, 0.5, 0.6); line.material_override = lm; line.top_level = true; line.visible = false; line.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(line)
	wind = G.sfx.loop("wind_rush", -60.0); hum = G.sfx.loop("wingbuzz", -60.0); equip()

func equip() -> void: # show the best blade or the slingshot
	var n := ""
	if held == 2 and G.story and G.story.has("sling"): n = "w_sling"
	elif G.story:
		held = 1
		for w in ["dagger", "pinsword", "mantis", "mossblade"]: if G.story.has(w): n = {"dagger": "w_dagger", "pinsword": "w_pin", "mantis": "w_mantis", "mossblade": "w_moss"}[w]
	if n != weapon: weapon = n; hands.hold(n)

func power() -> float:
	var p := 4.0
	for w in ["dagger", "pinsword", "mantis", "mossblade"]: if G.story.has(w): p = StoryData.RECIPES[w][4]
	return p
func armor() -> float:
	var a := 0.0
	for w in ["vest", "shell", "royal"]: if G.story.has(w): a = StoryData.RECIPES[w][4]
	return a

func key(a: String) -> bool: return auto.get(a, false) or (G.main.playing() and Input.is_action_pressed(a))
func look_dir() -> Vector3: return -cam.global_basis.z
func shake(t: float) -> void: trauma = minf(trauma + t, 1.0)

func _unhandled_input(e: InputEvent) -> void:
	if not G.main.playing(): return
	if e is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or G.main.quiet):
		yaw -= e.relative.x * sens; pitch = clampf(pitch - e.relative.y * sens, -1.5, 1.5); sway += e.relative * 0.0006
	elif e.is_action_pressed("build"): G.world.builder.cycle()
	elif G.world.builder.holding != "" and (e.is_action_pressed("attack") or e.is_action_pressed("block")): (G.world.builder.put if e.is_action_pressed("attack") else G.world.builder.stop).call()
	elif e.is_action_pressed("attack"): attack()
	elif e.is_action_pressed("weapon1"): held = 1; equip(); G.sfx.play("click")
	elif e.is_action_pressed("weapon2"): held = 2; equip(); G.sfx.play("click")
	elif e.is_action_pressed("lamp"):
		if G.story.has("lantern"): lamp_on = not lamp_on; G.sfx.play("click")
		else: G.ui.toast("You have no lantern yet")
	elif e.is_action_pressed("heal"): G.story.heal()
	elif e.is_action_pressed("whistle"): whistle()
	elif e.is_action_pressed("hook"): throw_hook()
	elif e.is_action_pressed("dodge"): dodge(Input.get_vector("left", "right", "forward", "back"))

func dodge(inp: Vector2) -> void: # a quick jump to the side, or backwards when you press no direction
	if dead or dodge_t > 0.0 or mount or boat or swimming or gliding or crouch or climb != Vector3.ZERO or not vault.is_empty() or not is_on_floor(): return
	if stam < 20.0: G.ui.toast("Too tired to dodge"); return
	if inp == Vector2.ZERO: inp = Vector2(0, 1)
	stam -= 20.0; dodge_t = DODGE; dodge_v = (Vector3(cos(yaw), 0, -sin(yaw)) * inp.x + Vector3(sin(yaw), 0, cos(yaw)) * inp.y).normalized() * 21.0; G.sfx.play("swing", -6.0, 0.65); G.sfx.play("land", -12.0, 1.3)

func attack() -> void:
	if dead or cool > 0.0 or mount or climb != Vector3.ZERO or boat: return
	if held == 2 and G.story.has("sling"):
		cool = 0.55; swing = 0.0; hit_done = true; G.sfx.play("sling"); G.main.shot(cam.global_position + look_dir() * 0.6 + cam.global_basis.x * 0.2, look_dir() * 62.0 + velocity * 0.4, StoryData.RECIPES.sling[4] + power() * 0.25, true, Color(0.75, 0.55, 0.3), 0.0); return
	if weapon == "": G.ui.toast("You need a weapon first"); cool = 0.6; return
	cool = 0.46 if G.story.has("mantis") else 0.54; swing = 0.0; hit_done = false; hands.strike(); G.sfx.play("swing", -4.0, randf_range(0.9, 1.1))

func _strike() -> void:
	hit_done = true; var any := false; var d := look_dir()
	for b: Bug in G.bugs.duplicate():
		if b.dead or b.npc != "" or b.ridden: continue
		var to := b.center() - cam.global_position; var l := to.length()
		if l > 3.2 + b.nose() or d.dot(to / l) < 0.45 and l > b.radius + 0.8: continue
		var sneak: bool = b.foe and not b.angry and not b.k.has("boss")
		if sneak: G.ui.toast("Sneak attack!")
		b.hurt(power() * (2.5 if sneak else 1.0) * randf_range(0.9, 1.15) * (1.5 if velocity.y < -3.0 and not is_on_floor() else 1.0), Vector3(d.x, 0, d.z).normalized()); any = true
	if not any and G.world.cuts.chop(global_position, d, power()): return
	if any:
		shake(0.16); Engine.time_scale = 0.12; await get_tree().create_timer(0.045, true, false, true).timeout; Engine.time_scale = 1.0

func hurt(dmg: float, from: Bug) -> void:
	if dead or G.story.busy > 0 or G.main.god or dodge_t > 0.0: return
	hurt_from = from.center() if from else Vector3.INF
	if block > 0.5 and (weapon != "") and from and look_dir().dot((from.center() - cam.global_position).normalized()) > 0.3:
		if block_t < 0.28: G.sfx.play("parry"); shake(0.25); from.cool = 2.0; from.strike = -1.0; from.hurt(power() * 0.5, look_dir()); G.ui.toast("Perfect block!"); return
		dmg *= 0.3; G.sfx.play("block")
	dmg *= 1.0 - armor(); hp -= dmg; hurt_t = 1.0; shake(0.45); G.sfx.play("hurt", 0.0, randf_range(0.92, 1.08))
	if from: var k := global_position - from.global_position; k.y = 0; velocity += k.normalized() * 9.0 + Vector3(0, 3, 0)
	if mount and dmg > 3.0: G.ui.toast("Dot is getting hit! Fly higher!")
	if hp <= 0.0: die()

func die() -> void:
	if boat: unboard()
	dead = true; hp = 0.0; gliding = false; hook = Vector3.INF; climb = Vector3.ZERO; vault = {}
	if mount: dismount()
	G.sfx.play("die"); await G.ui.fade(1.0, 1.4, "You are small, but you are not finished."); await get_tree().create_timer(1.6).timeout
	for b in G.bugs: if b.k.has("boss") and not b.dead: b.hp = b.max_hp; b.position = b.home; b.angry = false
	var close := safe; var best := INF; var here := global_position
	for n in ["hollow", "shop", "shore", "meadow", "picnic", "gate", "moth", "nest"]:
		if n in G.story.found and here.y > World.NEST_Y * 0.5: var p := G.world.poi(n); if p.distance_to(here) < best: best = p.distance_to(here); close = p + Vector3(0, 1.0, 6.0)
	if here.y < World.NEST_Y * 0.5: close = G.world.room("entry") + Vector3(0, 1.5, 0)
	warp(close); hp = max_hp * 0.75; dead = false; G.ui.fade(0.0, 1.0)

func warp(p: Vector3) -> void:
	if p.y > World.NEST_Y * 0.5: p.y = maxf(p.y, maxf(G.world.ground(p.x, p.z), G.world.water_at(p.x, p.z)) + 0.3)
	velocity = Vector3.ZERO; global_position = p; reset_physics_interpolation(); gliding = false; hook = Vector3.INF; climb = Vector3.ZERO; vault = {}

# ------------------------------------------------------------------ travel tools
func whistle() -> void:
	if mount: dismount(); return
	if not G.story.has("wings"): return
	if G.world.in_nest: G.ui.toast("Dot cannot hear you down here"); return
	if G.world.biome(global_position.x, global_position.z).r > 0.45 and not G.story.has("healed"): G.ui.toast("Dot refuses to fly into the dark forest"); return
	G.sfx.play("whistle"); var d := G.story.npc("dot")
	if d == null: return
	gliding = false; hook = Vector3.INF; mount = d; d.ridden = true; d.visible = true; velocity += Vector3(0, 7, 0); G.sfx.play("wingstart"); G.ui.toast("Mouse steers, W flies, Shift boosts, Space up, Ctrl down, R to land")

func dismount() -> void:
	if mount == null: return
	mount.ridden = false; mount.home = global_position + cam.global_basis.x * 3.0; mount.home.y = G.world.ground(mount.home.x, mount.home.z); mount.position = mount.home; mount.open = 0.4; mount = null

func throw_hook() -> void:
	if not G.story.has("silkline") or mount or dead: return
	if hook != Vector3.INF: hook = Vector3.INF; return
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + look_dir() * 62.0); q.exclude = [get_rid()]; var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty(): G.ui.toast("Too far for the silk line"); G.sfx.play("swing", -8.0, 1.4); return
	hook = h.position; gliding = false; G.sfx.play("hook"); hands.throw()

func board(q: Dictionary) -> void: boat = q; heading = q.n.rotation.y; velocity = Vector3.ZERO; global_position = q.n.position + Vector3(0, 0.4, 0); G.sfx.play("splash", -10.0)
func unboard() -> void: # step to the nearest dry place, or into the water
	var q := boat; boat = {}; var c: Vector3 = q.n.position; q.p = c; q.yaw = q.n.rotation.y; q.thing.p = c + Vector3(0, 0.5, 0); var to := c + Vector3(cos(heading), 0, -sin(heading)) * 4.2
	for r: float in [6.0, 9.0, 12.0]: for i in 12: var a := i * TAU / 12.0; var p := c + Vector3(cos(a) * r, 0, sin(a) * r); if G.world.ground(p.x, p.z) > G.world.water_at(p.x, p.z) + 0.1 and to.distance_to(c) < 5.0: to = Vector3(p.x, G.world.ground(p.x, p.z) + 0.4, p.z)
	velocity = Vector3.ZERO; warp(to); G.story.save()
func _sail(d: float, inp: Vector2) -> void:
	heading -= inp.x * d * 1.5 * clampf(velocity.length() * 0.2 + 0.35, 0.0, 1.0); var f := Vector3(-sin(heading), 0, -cos(heading)); var v := f * -inp.y * (15.0 if key("sprint") else 10.0) * (0.4 if inp.y > 0.0 else 1.0); velocity = velocity.lerp(v, 1.0 - exp(-d * 0.9)); velocity.y = 0.0
	var p: Vector3 = boat.n.position + velocity * d; var ahead := p + velocity.normalized() * 3.5
	if G.world.water_at(ahead.x, ahead.z) < G.world.ground(ahead.x, ahead.z) + 0.6: velocity *= -0.25; p = boat.n.position; if absf(inp.y) > 0.0 and push_t <= 0.0: G.sfx.play("thud", -14.0); push_t = 1.0
	push_t -= d; p.y = lerpf(p.y, G.world.water_at(p.x, p.z), 0.2); var t := Time.get_ticks_msec() * 0.001; boat.n.position = p; boat.n.rotation = Vector3(sin(t * 1.1) * 0.025 + velocity.length() * 0.004, heading, sin(t * 0.8) * 0.03 + inp.x * 0.05)
	global_position = p + Vector3(sin(heading), 0, cos(heading)) * 3.5 + Vector3(0, 1.25 + sin(t * 1.3) * 0.06, 0); air = 0.0; stroke += velocity.length() * d * 0.4; G.story.event("sail", velocity.length() * d)

# ------------------------------------------------------------------ steps, edges, walls
const CLIMB := ["trunk", "dead_tree", "root", "pine", "single", "tree_stump", "rock", "boulder", "bark", "limb", "dry", "stone", "podium", "pachira", "lambis"]
func _fits(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.36; s.height = 1.6; q.shape = s; q.transform = Transform3D(Basis(), at + Vector3(0, 1.0, 0)); q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _ray(a: Vector3, b: Vector3) -> Dictionary: var q := PhysicsRayQueryParameters3D.create(a, b); q.exclude = [get_rid()]; q.hit_back_faces = false; return get_world_3d().direct_space_state.intersect_ray(q)

func _step(dir: Vector3, len: float) -> void: # walk up small edges without stopping
	var c := KinematicCollision3D.new()
	if not test_move(global_transform, dir * maxf(len, 0.1), c) or c.get_normal().y > 0.52: return
	for h: float in [0.5, 0.95, 1.35]:
		var t := global_transform
		if test_move(t, Vector3.UP * h): return
		t.origin.y += h
		if test_move(t, dir * 0.5): continue
		t.origin += dir * 0.5; var k := KinematicCollision3D.new()
		if not test_move(t, Vector3.DOWN * (h + 0.1), k) or k.get_normal().y < 0.5: continue
		var rise := h + k.get_travel().y
		if rise > 0.03: global_position += Vector3.UP * (rise + 0.02) + dir * 0.04; step_y -= rise; velocity.y = maxf(velocity.y, 0.0)
		return

func _ledge(dir: Vector3) -> Vector3: # an edge you can pull yourself onto, or INF
	for f: float in [0.8, 1.3, 1.9]:
		var h := _ray(global_position + dir * f + Vector3.UP * 3.9, global_position + dir * f + Vector3.UP * 0.7)
		if h.is_empty() or h.normal.y < 0.5 or not _fits(h.position + Vector3.UP * 0.12): continue
		if h.collider.has_meta("bounce") or test_move(global_transform, Vector3.UP * (h.position.y - global_position.y + 0.05)): continue
		return h.position + Vector3.UP * 0.08
	return Vector3.INF

func _start_vault(to: Vector3) -> void:
	var rise := to.y - global_position.y; vault = {"from": global_position, "to": to, "t": 0.0, "time": 0.26 + 0.13 * maxf(rise, 0.0)}; climb = Vector3.ZERO; gliding = false; push_t = 0.0; G.sfx.play("land", -12.0, 1.25)

func _against(d: float, wish: Vector3) -> bool: # walking into something: pull up, or grab the wall
	var n := Vector3.ZERO; var o: Object = null
	for i in get_slide_collision_count(): var c := get_slide_collision(i); if c.get_normal().y < 0.52 and wish.dot(-c.get_normal()) > 0.3 * wish.length(): n = c.get_normal(); o = c.get_collider()
	if n == Vector3.ZERO or wish.length() < 0.3 or o == null: push_t = maxf(push_t - d, 0.0); return false
	push_t += d; var dir := Vector3(-n.x, 0, -n.z).normalized()
	if push_t > 0.1 or key("jump") or not is_on_floor():
		var l := _ledge(dir) if Engine.get_physics_frames() % 3 == 0 else Vector3.INF
		if l != Vector3.INF: _start_vault(l); return true
	if (key("jump") or not is_on_floor() and air > 0.12) and velocity.y < 7.0 and CLIMB.any(func(k): return str(o.get_meta("kind", "")).begins_with(k)) and look_dir().dot(dir) > 0.1 and hook == Vector3.INF:
		climb = n; velocity = Vector3.ZERO; dip = 0.2; G.sfx.play("land", -10.0, 1.4); return true
	return false

func _climbing(d: float, inp: Vector2) -> void:
	var h := {}
	for y: float in [1.1, 1.7, 0.4]: if h.is_empty(): h = _ray(global_position + Vector3.UP * y + climb * 0.3, global_position + Vector3.UP * y - climb * 2.2)
	if h.is_empty() or climb.y < -0.75: climb = Vector3.ZERO; launch = 0.1; return
	climb = climb.lerp(h.normal, 1.0 - exp(-d * 9.0)).normalized(); var up := (Vector3.UP - climb * climb.y).normalized(); var side := (-climb).cross(Vector3.UP).normalized(); var fast := key("sprint") and stam > 2.0
	stam = clampf(stam + (-9.0 if fast and inp != Vector2.ZERO else 14.0) * d, 0.0, 100.0)
	var gap: float = (global_position + Vector3.UP * 1.0 - h.position).dot(climb) - 0.62; var v := (up * -inp.y + side * inp.x) * (7.6 if fast else 4.8); velocity = velocity.lerp(v, 1.0 - exp(-d * 10.0)); var push := -climb * gap * 9.0; velocity += push; move_and_slide(); velocity -= push; stroke += velocity.length() * d * 0.9; air = 0.0; last_vy = 0.0
	if int(stroke / PI) != int((stroke - velocity.length() * d * 0.9) / PI): G.sfx.play("step_soft", -9.0, randf_range(0.7, 0.85))
	if inp.y < 0.0 and Engine.get_physics_frames() % 4 == 0:
		var l := _ledge(Vector3(-climb.x, 0, -climb.z).normalized())
		if l != Vector3.INF: _start_vault(l); return
	if auto.get("jump", false) or G.main.playing() and Input.is_action_just_pressed("jump"): velocity = climb * 8.0 + Vector3.UP * 7.0; climb = Vector3.ZERO; launch = 0.25; air = 0.01; G.sfx.play("jump", -10.0)
	elif inp.y > 0.0 and is_on_floor(): climb = Vector3.ZERO

func _vaulting(d: float) -> void:
	vault.t += d / vault.time; var t := clampf(vault.t, 0.0, 1.0); var a: Vector3 = vault.from; var b: Vector3 = vault.to; var y := 1.0 - pow(1.0 - minf(t * 1.35, 1.0), 2.2); var f := smoothstep(0.35, 1.0, t)
	global_position = Vector3(lerpf(a.x, b.x, f), lerpf(a.y, b.y, y), lerpf(a.z, b.z, f))
	if t >= 1.0: var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized(); vault = {}; velocity = dir * WALK * 0.8; air = 0.0; dip = 0.12; launch = 0.0

func free_me() -> void: # moves you to the nearest place where you fit
	if _fits(global_position + Vector3.UP * 0.05) and stuck_t < 1.0: return
	for r in range(1, 16): for i in 12:
		var a := yaw + i * TAU / 12.0; var q := global_position + Vector3(-sin(a), 0, -cos(a)) * r * 0.8; var h := _ray(q + Vector3.UP * 5.0, q + Vector3.DOWN * 6.0)
		if not h.is_empty() and h.normal.y > 0.6 and _fits(h.position + Vector3.UP * 0.12): global_position = h.position + Vector3.UP * 0.1; velocity = Vector3.ZERO; stuck_t = 0.0; reset_physics_interpolation(); return

func _unstick(d: float, wish: Vector3, before: Vector3) -> void: # safety net: nobody stays stuck
	var went := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if wish.length() < 0.5 or went > WALK * d * 0.2: stuck_t = maxf(stuck_t - d * 2.0, 0.0); return
	stuck_t += d
	if stuck_t < 1.1: return
	var shut := 0
	for i in 8: var q := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0) * 0.7; if test_move(global_transform, q) and test_move(global_transform.translated(Vector3.UP * 1.2), q): shut += 1
	if shut >= 6: free_me()
	stuck_t = minf(stuck_t, 1.1)

const AIR := 45.0 # seconds under water
func _breathe(d: float) -> void:
	under = swimming and G.world.dive > 0.5; var had := breath; breath = clampf(breath + (-d / AIR if under else d * 0.7), 0.0, 1.0)
	if under and had > 0.25 and breath <= 0.25: G.ui.toast("You need air! Swim up")
	if under and breath <= 0.0 and Engine.get_physics_frames() % 60 == 0: hurt(9.0, null)

func _swim(d: float, inp: Vector2, wish: Vector3, wy: float) -> void:
	gliding = false; var eyes := global_position.y + EYE; var l := look_dir(); var fast := key("sprint") and stam > 2.0; var dive := key("down") or eyes < wy - 0.25 or inp.y < 0.0 and pitch < -0.5
	stam = clampf(stam + (-11.0 if fast and wish.length() > 0.1 else 18.0) * d, 0.0, 100.0); var sp := (10.5 if fast else 6.4) * (0.45 if slow > 0.0 else 1.0)
	if dive:
		var v := l * -inp.y + cam.global_basis.x * inp.x + Vector3.UP * (float(key("jump")) - float(key("down"))); v = v.limit_length(1.0) * sp
		if v == Vector3.ZERO: v.y = 0.35 # you float up slowly
		if eyes > wy - 0.3 and v.y > 0.0: v.y = minf(v.y, 1.5)
		velocity = velocity.lerp(v, 1.0 - exp(-d * 3.2))
	else:
		velocity.y = lerpf(velocity.y, clampf((wy - 1.18 - global_position.y) * 5.0, -5.0, 6.0), 1.0 - exp(-d * 5.0)); var v := wish * sp; velocity.x = lerpf(velocity.x, v.x, 1.0 - exp(-d * 4.0)); velocity.z = lerpf(velocity.z, v.z, 1.0 - exp(-d * 4.0))
		if key("jump"): velocity.y = 9.0
	var was := stroke; stroke += (0.6 + velocity.length() * 0.42) * d; air = 0.0; move_and_slide(); _walls()
	if int(stroke / PI) != int(was / PI): G.sfx.play("stroke", -15.0 if under else -9.0, randf_range(0.85, 1.1))
	if not dive: _against(d, wish)

func _crouch(on: bool) -> void: # low enough for the gaps under logs and roots; you only stand up where there is room
	if on == crouch or not on and test_move(global_transform, Vector3.UP * (TALL - LOW)): return
	crouch = on; if on and is_on_floor() and Vector2(velocity.x, velocity.z).length() > WALK + 2.0: slide_t = 0.75; velocity.x *= 1.25; velocity.z *= 1.25; G.sfx.play("land", -10.0, 0.8); G.main.puff(global_position, Color(0.42, 0.36, 0.25), 16, 0.8)
	(body.shape as CapsuleShape3D).height = LOW if on else TALL; body.position.y = (LOW if on else TALL) * 0.5

func _physics_process(d: float) -> void:
	if dead or not G.main.started or G.story.busy > 0 and mount == null and is_on_floor(): velocity = Vector3.ZERO if dead else velocity * 0.8; return
	var inp := Vector2(float(key("right")) - float(key("left")), float(key("back")) - float(key("forward"))).limit_length(1.0)
	if G.story.busy > 0: inp = Vector2.ZERO
	_breathe(d); _crouch(key("down") and not (boat or mount or swimming or gliding or climb != Vector3.ZERO or not vault.is_empty()))
	if boat: _sail(d, inp); return
	if not vault.is_empty(): _vaulting(d); return
	if climb != Vector3.ZERO: _climbing(d, inp); return
	slow = move_toward(slow, 0.0, d); var mul := 0.45 if slow > 0.0 else 1.0
	if mount: _fly(d, inp); return
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw)); var right := Vector3(cos(yaw), 0, -sin(yaw)); var wish := (right * inp.x - fwd * inp.y)
	slide_t = 0.0 if not crouch else slide_t - d
	var wy := G.world.water_at(global_position.x, global_position.z) if not G.world.in_nest else -999.0; var was := swimming; swimming = global_position.y < wy - (0.85 if swimming else 1.05)
	if swimming != was: G.sfx.play("splash", 0.0 if absf(velocity.y) > 6.0 else -8.0); G.main.puff(Vector3(global_position.x, wy, global_position.z), Color(0.75, 0.88, 0.9), 24, 1.0)
	if hook != Vector3.INF: # reel yourself in
		var to := hook - (global_position + Vector3(0, 1.0, 0)); velocity = velocity.lerp(to.normalized() * 34.0, 1.0 - exp(-d * 6.0))
		if to.length() < 2.2 or key("jump") and to.length() < 40.0 and air > 0.5 or is_on_wall() and to.length() < 5.0: velocity = to.normalized() * 6.0 + Vector3(0, 11, 0); launch = 0.15; hook = Vector3.INF
		air += d; move_and_slide(); return
	if swimming: _swim(d, inp, wish, wy); return
	launch -= d; var ground := is_on_floor() and launch <= 0.0
	if gliding: _glide(d, inp); return
	var run := key("sprint") and inp.y < 0.0 and stam > 2.0 and block < 0.5 and not crouch
	stam = clampf(stam + (-13.0 if run and wish.length() > 0.1 else 22.0) * d, 0.0, 100.0)
	var speed := (RUN if run else WALK) * mul * (0.5 if block > 0.5 or crouch else 1.0); var v := wish * speed; var a := 1.3 if slide_t > 0.0 else 11.0 if ground else 2.6
	velocity.x = lerpf(velocity.x, v.x, 1.0 - exp(-d * a)); velocity.z = lerpf(velocity.z, v.z, 1.0 - exp(-d * a))
	if dodge_t > 0.0: dodge_t -= d; var q := sin(PI * clampf(dodge_t / DODGE, 0.0, 1.0) * 0.5 + 0.35); velocity.x = dodge_v.x * q; velocity.z = dodge_v.z * q
	if ground:
		if air > 0.35:
			dip = clampf(-last_vy * 0.022, 0.0, 0.5); G.world.thump(global_position, clampf(-last_vy * 0.04, 0.2, 1.2)); if last_vy < -16.0: G.main.puff(global_position, Color(0.42, 0.36, 0.25), 14, 0.9)
			G.sfx.play("land", clampf(-last_vy - 20.0, -14.0, 0.0))
		air = 0.0
		if key("jump"): velocity.y = JUMP; air = 0.01; launch = 0.1; G.sfx.play("jump", -10.0, randf_range(0.95, 1.05))
	else:
		air += d; velocity.y -= GRAV * d * (0.82 if key("jump") and velocity.y > 0.0 else 1.0); velocity.y = maxf(velocity.y, -46.0)
		if air > 0.28 and velocity.y < 1.0 and key("jump") and G.story.has("glider") and not G.world.in_nest: gliding = true; G.sfx.play("glide_open"); return
	last_vy = velocity.y; var before := global_position
	if ground and wish.length() > 0.1: _step(wish.normalized(), Vector2(velocity.x, velocity.z).length() * d)
	move_and_slide(); _bounce(); _walls(); if crouch or not _against(d, wish): _unstick(d, wish, before)

func _bounce() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i); var o := c.get_collider()
		if o == null or not o.has_meta("bounce") or c.get_normal().y < 0.3 or last_vy > -3.0: continue
		var p: float = o.get_meta("bounce"); velocity.y = clampf(-last_vy * 0.75 + 9.0, 15.0, 27.0) * p * (1.18 if key("jump") else 0.85); var n := c.get_normal(); velocity.x += n.x * 4.0; velocity.z += n.z * 4.0
		air = 0.01; launch = 0.15; dip = 0.35; G.sfx.play("bounce", 0.0, randf_range(0.9, 1.15)); G.main.puff(c.get_position(), Color(0.95, 0.88, 0.7), 26, 1.4); G.story.event("bounce", 1.0); return

func face(at: Vector3) -> void: # turn to whoever is talking
	var to := at - cam.global_position; var y := yaw + wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI); var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE); tw.tween_property(self, "yaw", y, 0.5); tw.tween_property(self, "pitch", clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.6), 0.5)

func _walls() -> void:
	for b in G.bugs: # bugs are solid
		if b.dead or b.ridden: continue
		global_position += b.push_out(global_position) * 0.5
	if global_position.y < World.NEST_Y * 0.5: return
	var g := G.world.ground(global_position.x, global_position.z)
	if global_position.y < g - 1.5: global_position.y = g + 0.5; velocity.y = 0.0
	global_position.x = clampf(global_position.x, -738, 738); global_position.z = clampf(global_position.z, -738, 738)

func _glide(d: float, inp: Vector2) -> void:
	if is_on_floor() or not key("jump"): gliding = false; dip = 0.2; return
	var dive := clampf(-pitch, -0.9, 1.0); var fwd := Vector3(-sin(yaw), 0, -cos(yaw)); var spd := 17.0 + dive * 11.0; var sink := -2.7 - maxf(dive, 0.0) * 8.5 + maxf(-dive, 0.0) * 1.6
	var v := fwd * spd + Vector3(cos(yaw), 0, -sin(yaw)) * inp.x * 5.0; velocity.x = lerpf(velocity.x, v.x, 1.0 - exp(-d * 1.3)); velocity.z = lerpf(velocity.z, v.z, 1.0 - exp(-d * 1.3)); velocity.y = lerpf(velocity.y, sink, 1.0 - exp(-d * 2.6))
	var before := global_position; move_and_slide(); _walls(); last_vy = velocity.y; air = 1.0; G.story.event("glide", Vector2(global_position.x - before.x, global_position.z - before.z).length())

func _fly(d: float, inp: Vector2) -> void:
	var f := look_dir(); var fast := key("sprint"); var v := f * -inp.y * (44.0 if fast else 27.0) + cam.global_basis.x * inp.x * 13.0
	v.y += (14.0 if key("jump") else 0.0) - (14.0 if key("down") else 0.0); velocity = velocity.lerp(v, 1.0 - exp(-d * 2.2)); var before := global_position; var floor_h := maxf(G.world.ground(global_position.x, global_position.z), G.world.water_at(global_position.x, global_position.z)) + 2.6
	if global_position.y < floor_h: velocity.y = maxf(velocity.y, (floor_h - global_position.y) * 5.0)
	if global_position.y > 330.0: velocity.y = minf(velocity.y, -4.0)
	if G.world.biome(global_position.x, global_position.z).r > 0.5 and not G.story.has("healed"): # Dot is afraid of the dark
		var out := (global_position - Vector3(-400, 0, -450)); out.y = 0; velocity += out.normalized() * 90.0 * d
		if Engine.get_physics_frames() % 120 == 0: G.ui.toast("Dot turns away: \"Nope. Nope. Nope.\"")
	move_and_slide(); _walls(); G.story.event("fly", global_position.distance_to(before)); air = 0.0

# ------------------------------------------------------------------ every drawn frame: camera, hands, sound
func _process(d: float) -> void:
	var o := get_global_transform_interpolated().origin; var hv := Vector2(velocity.x, velocity.z).length(); var ground := is_on_floor() and not swimming and mount == null
	block = move_toward(block, 1.0 if key("block") and (weapon != "") and held == 1 and swing < 0.0 and not mount else 0.0, d * 9.0); block_t = block_t + d if key("block") else 0.0
	var b0 := bob
	if ground and hv > 1.0: bob += d * hv * 0.62
	if int(b0 / PI) != int(bob / PI): # splashes in shallow water, dust when you run on dry ground
		var sea := G.world.water_at(o.x, o.z) if not G.world.in_nest else -999.0
		if sea > o.y + 0.08: G.main.puff(Vector3(o.x, sea, o.z), Color(0.75, 0.88, 0.9), 12, 0.6)
		elif hv > WALK + 2.0 and G.world.weather.wet < 0.3 and G.world.weather.snow < 0.3: G.main.puff(o, Color(0.4, 0.34, 0.24, 0.5), 5, 0.45)
	if int(b0 / PI) != int(bob / PI): G.world.footprint(o + cam.global_basis.x * (0.3 if int(bob / PI) % 2 == 0 else -0.3)); G.sfx.play("step_soft" if G.world.biome(o.x, o.z).a < 0.6 or G.world.in_nest else "step_wet", -15.0 + hv * 0.35, randf_range(0.85, 1.15))
	var ba := clampf(hv / RUN, 0.0, 1.0) if ground else 0.0; dip = lerpf(dip, 0.0, 1.0 - exp(-d * 9.0)); trauma = move_toward(trauma, 0.0, d * 1.6); hurt_t = move_toward(hurt_t, 0.0, d * 1.4); var t := Time.get_ticks_msec() * 0.001
	var sh := trauma * trauma; var roll := (sin(bob) * 0.006 * ba) + sin(t * 37.0) * sh * 0.05; var tilt := 0.0
	if dodge_t > 0.0: var k := sin(PI * dodge_t / DODGE); roll -= dodge_v.normalized().dot(cam.global_basis.x) * k * 0.09; dip = maxf(dip, k * 0.4)
	if gliding or mount: tilt = -clampf(velocity.dot(cam.global_basis.x) * 0.012, -0.3, 0.3); roll += sin(t * 1.3) * 0.02
	eye = lerpf(eye, EYE - (TALL - LOW if crouch else 0.0), 1.0 - exp(-d * 12.0)); step_y = lerpf(step_y, 0.0, 1.0 - exp(-d * 11.0))
	cam.global_position = o + Vector3(0, eye + step_y - dip + absf(sin(bob)) * 0.07 * ba, 0) + cam.global_basis.x * sin(bob) * 0.035 * ba
	cam.global_basis = Basis.from_euler(Vector3(pitch + sin(t * 31.0) * sh * 0.04, yaw + sin(t * 43.0) * sh * 0.04, 0.0)) * Basis(Vector3.BACK, roll + tilt) * Basis.from_euler(hands.kick)
	if dead: cam.global_position.y = o.y + 0.4; cam.rotate_object_local(Vector3.BACK, 0.7)
	var want := fov + (8.0 if hv > WALK + 1.5 and ground else 0.0) + (clampf(velocity.length() - 15.0, 0.0, 25.0) * 0.6 if gliding or mount or hook != Vector3.INF else 0.0); cam.fov = lerpf(cam.fov, want, 1.0 - exp(-d * 5.0))
	# hands
	cool -= d; sway = sway.lerp(Vector2.ZERO, 1.0 - exp(-d * 9.0)); sway = sway.limit_length(0.12)
	if swing >= 0.0:
		swing += d * (2.9 if held == 1 else 2.1)
		if held == 1 and swing > 0.2 and swing < 0.5: hands.kick = hands.kick.lerp([Vector3(-0.02, 0.05, 0.03), Vector3(-0.015, -0.05, -0.03), Vector3(-0.06, 0, 0)][hands.combo], 1.0 - exp(-d * 14.0))
		if swing > 0.34 and not hit_done: _strike()
		if swing >= 1.0: swing = -1.0
	hands.tick(d, hv, ba, ground); lamp.light_energy = move_toward(lamp.light_energy, (1.5 + sin(t * 9.0) * 0.05) if hands.lantern.visible else 0.0, d * 12.0)
	sail.visible = gliding; sail.position = Vector3(0.32, -0.95, -1.05) + Vector3(sin(t * 2.0) * 0.03, 0, 0); sail.rotation = Vector3(0.28 + sin(t * 1.7) * 0.04, t * 0.12, -tilt * 0.8)
	line.visible = hook != Vector3.INF
	if line.visible: var a := cam.global_position + cam.global_basis * Vector3(-0.3, -0.35, -0.5); line.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (hook - a).normalized())) * Basis.from_scale(Vector3(1, a.distance_to(hook), 1)), (a + hook) / 2.0)
	if mount:
		mount.vel = velocity; mount.global_position = o + Vector3(0, -1.2, 0) + Vector3(-sin(yaw), 0, -cos(yaw)) * 0.9; mount.yaw = yaw; mount.up = Vector3.UP
		mount.basis = Basis.from_euler(Vector3(clampf(pitch, -0.6, 0.5) * 0.55, yaw, tilt * 1.4)); mount.rest = 0.0; cam.global_position += Vector3(0, 1.7, 0) - Vector3(-sin(yaw), 0, -cos(yaw)) * 1.6
	wind.volume_db = lerpf(wind.volume_db, linear_to_db(clampf((velocity.length() - 9.0) / 30.0, 0.0001, 1.0)) - 2.0 if gliding or mount or air > 0.6 else -60.0, 1.0 - exp(-d * 5.0)); hum.volume_db = lerpf(hum.volume_db, -11.0 if mount else -60.0, 1.0 - exp(-d * 5.0)); hum.pitch_scale = 0.62 + velocity.length() * 0.006
	G.world.follow(o, d)
