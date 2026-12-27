extends Node
## Starts the game, owns the title camera, sparks and flying shots.

const KEYS := {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "jump": KEY_SPACE, "sprint": KEY_SHIFT, "down": KEY_CTRL, "interact": KEY_E, "journal": KEY_TAB, "map": KEY_M, "lamp": KEY_F, "heal": KEY_H, "whistle": KEY_R, "hook": KEY_G, "weapon1": KEY_1, "weapon2": KEY_2, "build": KEY_B, "dodge": KEY_Q, "pause": KEY_ESCAPE}
const VIEWS := [[-440, 452, 3.0, 40, 2], [150, 400, 5.0, -50, -3], [-565, 535, 2.4, 20, 12], [-400, 310, 4.0, 10, 6], [-420, -430, 4.0, 60, 4], [486, -470, 9.0, 130, -12]]
const HOURS := [0.2, 0.66, 0.85, 0.05, 0.3, 0.655] # morning, evening or night behind the title
const VIEW_TIME := 13.0

var world: World
var started := false
var god := false                # used by the self-test
var fast := false               # self-test: no waiting for talk or fades
var windowed := false
var quiet := false              # self-test: window off the screen, leaves the mouse alone
var cam := Camera3D.new()
var touring := true             # the title camera is flying around
var view_t := 0.0
var shots: Array[Dictionary] = []
var puffs: Array[GPUParticles3D] = []
var puff_i := 0
var ball: SphereMesh

func _ready() -> void:
	G.main = self; get_tree().auto_accept_quit = false; var args := OS.get_cmdline_user_args(); windowed = args.size() > 0
	if windowed: Story.SAVE = "user://test_save_%s.json" % (args[1] if args.size() > 1 else str(OS.get_process_id()))
	if windowed: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1600, 900)
	quiet = windowed and (args[0].begins_with("test=") or args[0] in ["testsmooth", "quiet"] or args[0].begins_with("testkeys"))
	if quiet: get_window().unfocusable = true; get_window().borderless = true; get_window().position = DisplayServer.screen_get_size() + Vector2i(40, 40)
	for a in KEYS: InputMap.add_action(a); var e := InputEventKey.new(); e.physical_keycode = KEYS[a]; InputMap.action_add_event(a, e)
	for b in [["attack", MOUSE_BUTTON_LEFT], ["block", MOUSE_BUTTON_RIGHT]]: InputMap.add_action(b[0]); var e := InputEventMouseButton.new(); e.button_index = b[1]; InputMap.action_add_event(b[0], e)
	G.sfx = Sfx.new(); add_child(G.sfx); G.ui = UI.new(); add_child(G.ui); world = World.new(); G.world = world; await G.ui.loading(0.0, "Shrinking you"); add_child(world); await world.build(G.ui.loading)
	G.player = Player.new(); G.story = Story.new(); add_child(G.story); add_child(G.player); G.player.set_process(false); G.player.global_position = world.poi("wake"); G.ui.apply()
	cam.far = 2800; cam.near = 0.1; cam.fov = 62; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var at := CameraAttributesPractical.new(); at.dof_blur_far_enabled = true; at.dof_blur_far_distance = 70; at.dof_blur_far_transition = 120; at.dof_blur_amount = 0.05; cam.attributes = at; add_child(cam); cam.make_current()
	for i in 12: puffs.append(_make_puff())
	ball = SphereMesh.new(); ball.radius = 0.28; ball.height = 0.56; ball.radial_segments = 12; ball.rings = 6
	await G.ui.make_icons(); await get_tree().physics_frame; G.story.cast()
	for a in args:
		if not a.begins_with("test"): continue
		var c: GDScript = load("res://scripts/selftest.gd")
		if c == null or not c.can_instantiate(): get_tree().quit(1); return
		var t: Node = c.new(); t.arg = a; add_child(t); return
	DisplayServer.window_set_title("Mosslight"); G.ui.title(); await G.ui.fade(0.0, 1.5)

func playing() -> bool: return started and G.ui.panel == null and G.story.busy == 0
func start(fresh: bool) -> void:
	G.ui.close(); var s := Story.peek(); G.story.busy += 1
	await G.ui.fade(1.0, 1.0, "You only wanted to pick a mushroom." if fresh or s.is_empty() else "")
	touring = false; world.weather.fixed = -1.0; G.player.cam.make_current()
	for b in G.bugs.duplicate(): if b.npc == "": b.queue_free()
	if fresh or s.is_empty(): G.player.yaw = deg_to_rad(-55); G.player.warp(world.poi("wake") + Vector3(0, 1, 0)); G.player.safe = world.poi("wake"); await get_tree().create_timer(0.05 if fast else 2.6).timeout
	else: G.player.safe = world.poi("hollow") + Vector3(0, 1, 6); G.story.restore(s)
	started = true; G.player.set_process(true); G.player.cam.make_current(); world.gloom = world.biome(G.player.global_position.x, G.player.global_position.z).r; G.story.busy -= 1; await G.ui.fade(0.0, 2.0)
func quit() -> void: G.story.save(); get_tree().quit()
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST:
		if G.story: G.story.save()
		get_tree().quit()
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and started and playing() and not windowed: G.ui.pause()

func _process(d: float) -> void:
	if touring and G.player: # slow camera through pretty places behind the title
		var i := int(view_t / VIEW_TIME) % VIEWS.size(); view_t += d; var j := int(view_t / VIEW_TIME) % VIEWS.size(); var v: Array = VIEWS[j]; world.weather.fixed = HOURS[j]; var f := fmod(view_t, VIEW_TIME); var y := deg_to_rad(v[3] + f * 0.7); var p := Vector3(v[0], 0, v[1]) + Vector3(-sin(y), 0, -cos(y)).rotated(Vector3.UP, -1.2) * f * 0.35; p.y = maxf(world.ground(p.x, p.z), world.water_at(p.x, p.z)) + v[2]
		cam.position = p; cam.rotation = Vector3(deg_to_rad(v[4]), y, 0); G.player.global_position = p; world.follow(p, 1.0 if i != j else d)
		if G.ui.kind in ["title", "settings"]: G.ui.black.color.a = maxf(smoothstep(VIEW_TIME - 1.2, VIEW_TIME - 0.1, f), 1.0 - smoothstep(0.0, 1.4, f)); G.ui.black_l.text = ""

func _physics_process(d: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s := shots[i]; var a: Vector3 = s.n.position; s.v.y -= (9.0 if s.mine else 12.0) * d; var b: Vector3 = a + s.v * d; s.t += d; var end: bool = s.t > 4.0; s.n.position = b
		if s.mine: for g: Bug in G.bugs: if not g.dead and g.npc == "" and not g.ridden and Geometry3D.get_closest_point_to_segment(g.center(), a, b).distance_to(g.center()) < g.radius + 0.35: g.hurt(s.dmg, s.v.normalized() * 0.5); end = true; break
		if not s.mine and Geometry3D.get_closest_point_to_segment(G.player.global_position + Vector3(0, 0.9, 0), a, b).distance_to(G.player.global_position + Vector3(0, 0.9, 0)) < 1.1: G.player.hurt(s.dmg, null); G.player.slow = maxf(G.player.slow, s.slow); end = true
		if not end: var q := PhysicsRayQueryParameters3D.create(a, b); q.exclude = [G.player.get_rid()]; end = not world.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		if end: puff(b, s.c, 10, 0.6); s.n.queue_free(); shots.remove_at(i)

func shot(from: Vector3, vel: Vector3, dmg: float, mine: bool, c: Color, slow: float) -> void:
	var n := MeshInstance3D.new(); n.mesh = ball; n.scale = Vector3.ONE * (0.6 if mine else 1.6); var m := StandardMaterial3D.new(); m.albedo_color = c; m.emission_enabled = not mine; m.emission = c; m.emission_energy_multiplier = 2.0; n.material_override = m; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; n.position = from; add_child(n); shots.append({"n": n, "v": vel, "dmg": dmg, "mine": mine, "c": c, "slow": slow, "t": 0.0})

func _make_puff() -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = 48; p.one_shot = true; p.emitting = false; p.explosiveness = 0.95; p.lifetime = 0.9; p.visibility_aabb = AABB(Vector3(-12, -8, -12), Vector3(24, 20, 24)); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 0.4; m.direction = Vector3.UP; m.spread = 80; m.initial_velocity_min = 2; m.initial_velocity_max = 8; m.gravity = Vector3(0, -9, 0); m.damping_min = 2; m.damping_max = 5; m.scale_min = 0.4; m.scale_max = 1.3
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt; p.process_material = m; var q := QuadMesh.new(); q.size = Vector2(0.3, 0.3); var s := StandardMaterial3D.new(); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.vertex_color_use_as_albedo = true; s.albedo_texture = World._dot(); s.roughness = 1.0; s.emission_enabled = true; s.emission = Color(0.12, 0.12, 0.12); q.material = s; p.draw_pass_1 = q; add_child(p); return p
func puff(at: Vector3, c: Color, n: int, size: float) -> void:
	var p := puffs[puff_i]; puff_i = (puff_i + 1) % puffs.size(); p.global_position = at; p.amount_ratio = clampf(n / 48.0, 0.05, 1.0); var m: ParticleProcessMaterial = p.process_material; m.color = c; m.emission_sphere_radius = 0.4 * size; m.initial_velocity_max = 8.0 * sqrt(size); m.scale_max = 1.3 * size; p.restart()
