class_name Weather extends Node3D
## Rain, snow, falling leaves and petals, and the slow turn of the seasons.

const NAMES := ["Summer", "Autumn", "Winter", "Spring"]
const DAY := 720.0               # seconds from one morning to the next
const DUSK := 0.7                # the part of it with the sun in the sky
const LONG := 1440.0             # seconds one season lasts
const TURN := 70.0               # seconds it takes to change into the next
var t := 0.0                     # seconds since the start of a summer, saved with the game
var w := [1.0, 0.0, 0.0, 0.0]    # how much of each season there is right now
var rain := 0.0                  # how hard it falls
var wet := 0.0
var snow := 0.0
var want := 0.0
var clock := 0.2                 # 0 sunrise, 0.7 sunset, then the night
var fixed := -1.0                # self-test: stops the clock here
var night := 0.0
var low := 0.0                   # how close the sun is to the ground
var light := 1.0                 # sun or moon, dims to nothing while they change places
var next := 150.0                # seconds until the weather changes
var shown := -1
var rng := RandomNumberGenerator.new()
var drops: GPUParticles3D
var beads: GPUParticles3D
var flakes: GPUParticles3D
var leaves: GPUParticles3D
var petals: GPUParticles3D
var splash: GPUParticles3D
var sound: AudioStreamPlayer
var thunder := 40.0
var bolt := 0.0                  # the light of a lightning flash

func _ready() -> void:
	rng.randomize(); var up := Vector3(0, -1, 0)
	drops = _fall(1500, Vector3(26, 1, 26), 0.55, up, 62.0, _quad(Vector2(0.045, 1.7), _mat(Color(0.78, 0.88, 0.95, 0.2))), true)
	beads = _fall(46, Vector3(14, 1, 14), 0.8, up, 40.0, _bead(), true) # you are tiny, so a raindrop is as big as your head
	flakes = _fall(1100, Vector3(32, 9, 32), 8.0, up, 2.6, _quad(Vector2(0.34, 0.34), _mat(Color(1, 1, 1, 0.92), _flake())), false)
	var lm := StandardMaterial3D.new(); lm.albedo_texture = World.tex("periwinkle_plant_a.png"); lm.albedo_color = Color(1.9, 0.95, 0.3); lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; lm.cull_mode = BaseMaterial3D.CULL_DISABLED; lm.backlight_enabled = true; lm.backlight = Color(0.6, 0.3, 0.08); lm.vertex_color_use_as_albedo = false
	leaves = _fall(34, Vector3(55, 10, 55), 11.0, up, 3.6, World.meshes["leaf_d"], false); leaves.material_override = lm
	petals = _fall(70, Vector3(45, 8, 45), 11.0, up, 2.4, World.meshes["i_petal"], false); petals.material_override = World.mat("prop")
	for p in [flakes, leaves, petals]: _swirl(p)
	(leaves.process_material as ParticleProcessMaterial).scale_min = 0.6; (leaves.process_material as ParticleProcessMaterial).scale_max = 1.1; (petals.process_material as ParticleProcessMaterial).scale_min = 0.3; (petals.process_material as ParticleProcessMaterial).scale_max = 0.7
	splash = GPUParticles3D.new(); splash.amount = 900; splash.lifetime = 0.32; splash.local_coords = false; splash.visibility_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 400, 800)); splash.top_level = true; var sm := ParticleProcessMaterial.new(); sm.gravity = Vector3(0, -26, 0); splash.process_material = sm; splash.draw_pass_1 = _quad(Vector2(0.07, 0.07), _mat(Color(0.85, 0.93, 1.0, 0.55), World._dot())); add_child(splash); splash.emitting = false
	sound = G.sfx.loop("rain", -60.0)

func _mat(c: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = c; m.roughness = 0.3; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if tex else BaseMaterial3D.BILLBOARD_DISABLED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.emission_enabled = true; m.emission = Color(c.r, c.g, c.b) * 0.14; m.billboard_keep_scale = true; m.disable_receive_shadows = true; m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 1.5; m.distance_fade_max_distance = 7.0 # no thick bars right before your eyes
	if tex: m.albedo_texture = tex
	return m
func _quad(s: Vector2, m: Material) -> QuadMesh: var q := QuadMesh.new(); q.size = s; q.material = m; return q
func _bead() -> Mesh:
	var s := SphereMesh.new(); s.radius = 0.2; s.height = 0.62; s.radial_segments = 12; s.rings = 7; var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.8, 0.9, 1.0, 0.28); m.roughness = 0.02; m.metallic_specular = 1.0; m.rim_enabled = true; m.rim = 1.0; m.refraction_enabled = true; m.refraction_scale = 0.06; s.material = m; return s
func _flake() -> Texture2D: # a six-armed star
	var n := 96; var i := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n: for x in n:
		var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE; var r := p.length(); var a := fposmod(p.angle() + PI / 6.0, PI / 3.0) - PI / 6.0; var q := Vector2(cos(a), absf(sin(a))) * r; var v := smoothstep(0.075, 0.02, q.y) * float(r < 0.9)
		for b: float in [0.3, 0.5, 0.7]: var e := q - Vector2(b, 0); var along := e.dot(Vector2(0.5, 0.866)); v = maxf(v, smoothstep(0.06, 0.015, absf(e.dot(Vector2(-0.866, 0.5)))) * float(along > 0.0 and along < (1.0 - b) * 0.45))
		i.set_pixel(x, y, Color(1, 1, 1, clampf(maxf(v, smoothstep(0.2, 0.08, r)) + 0.16 * smoothstep(1.0, 0.0, r), 0.0, 1.0)))
	i.generate_mipmaps(); return ImageTexture.create_from_image(i)
func _fall(n: int, box: Vector3, life: float, dir: Vector3, speed: float, mesh: Mesh, line: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.local_coords = false; p.visibility_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120)); p.randomness = 1.0; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.direction = dir; m.spread = 2.0 if line else 25.0; m.gravity = Vector3.ZERO; m.initial_velocity_min = speed * 0.85; m.initial_velocity_max = speed * 1.15; p.process_material = m; p.draw_pass_1 = mesh
	if line: p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.emitting = false; p.visible = false; add_child(p); return p
func _swirl(p: GPUParticles3D) -> void:
	var m: ParticleProcessMaterial = p.process_material; m.turbulence_enabled = true; m.turbulence_noise_strength = 1.6; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = 0.04; m.turbulence_influence_max = 0.1; m.angle_min = -180; m.angle_max = 180; m.angular_velocity_min = -60; m.angular_velocity_max = 60; m.scale_min = 0.45; m.scale_max = 1.25
	if p == flakes: return
	m.particle_flag_rotate_y = true
	var c := Curve.new(); c.add_point(Vector2(0, 0)); c.add_point(Vector2(0.1, 1)); c.add_point(Vector2(0.9, 1)); c.add_point(Vector2(1, 0)); var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct

func now() -> int: return w.find(w.max())
func _weights() -> void:
	var fixed := int(G.ui.cfg.season)
	if fixed > 0: for i in 4: w[i] = 1.0 if i == fixed - 1 else 0.0
	else:
		var q := fposmod(t, LONG * 4.0); var i := int(q / LONG) % 4; var k := smoothstep(LONG - TURN, LONG, fposmod(q, LONG)); w = [0.0, 0.0, 0.0, 0.0]; w[i] = 1.0 - k; w[(i + 1) % 4] = k

func _turn() -> void: # moves the sun, and later the moon, across the sky
	var pick := int(G.ui.cfg.clock); clock = fixed if fixed >= 0.0 else [0.0, 0.3, 0.655, 0.85][pick] if pick > 0 else fposmod(t / DAY + 0.2, 1.0)
	night = smoothstep(0.67, 0.74, clock) * (1.0 - smoothstep(0.95, 1.0, clock)); var moon := clock > 0.722 and clock < 0.985; var h := 7.0 + 55.0 * sin(PI * clampf(clock / DUSK, 0.0, 1.0))
	low = (1.0 - smoothstep(9.0, 36.0, h)) * (1.0 - night); light = smoothstep(0.73, 0.77, clock) * (1.0 - smoothstep(0.94, 0.98, clock)) if moon else (1.0 - smoothstep(0.675, 0.715, clock)) * smoothstep(0.0, 0.035, clock) if clock < 0.722 else 0.0
	G.world.sun.rotation_degrees = Vector3(-38.0 - 14.0 * sin((clock - 0.72) * 11.0), 40.0 + (clock - 0.72) * 90.0, 0) if moon else Vector3(-h, -150.0 + 70.0 * clampf(clock / DUSK, 0.0, 1.0), 0)
func strike() -> void: # first the light, then the sound
	var far := rng.randf_range(0.3, 2.2); var tw := create_tween(); tw.tween_property(self, "bolt", 1.0, 0.04); tw.tween_property(self, "bolt", 0.15, 0.09); tw.tween_property(self, "bolt", 0.8, 0.05); tw.tween_property(self, "bolt", 0.0, 0.45)
	await get_tree().create_timer(far).timeout; G.sfx.play("thunder", -3.0 - far * 4.0, rng.randf_range(0.8, 1.1))
func morning() -> void: t += fposmod(0.04 - (t / DAY + 0.2), 1.0) * DAY

func _process(d: float) -> void:
	if not G.player: return
	if G.main.started: t += d
	_turn()
	_weights(); next -= d
	if next <= 0.0: want = 0.0 if want > 0.0 else rng.randf_range(0.55, 1.0); next = rng.randf_range(60, 130) if want > 0.0 else rng.randf_range(150, 330)
	var mode := int(G.ui.cfg.rain); var goal := 0.0 if mode == 1 else 0.9 if mode == 2 else want
	rain = move_toward(rain, goal, d * 0.09); var cold: float = smoothstep(0.35, 0.65, w[2]); var pour := rain * (1.0 - cold)
	wet = move_toward(wet, pour, d * (0.08 if pour > wet else 0.025)); snow = move_toward(snow, cold, d * 0.03) if G.main.started and not G.main.fast else cold
	for g in [["wetness", wet], ["snow", snow * (1.0 - G.world.dive)], ["autumn", w[1]], ["spring", w[3]]]: RenderingServer.global_shader_parameter_set(g[0], g[1])
	var c: Vector3 = G.player.cam.global_position if not G.main.touring else G.main.cam.global_position; var out: bool = not G.world.in_nest and G.world.dive < 0.5; var v := G.player.velocity * 0.25
	_run(drops, pour if out else 0.0, c + Vector3(v.x, 17, v.z)); _run(beads, pour if out else 0.0, c + Vector3(v.x, 15, v.z)); _run(flakes, (0.35 + 0.65 * rain) * cold if out else 0.0, c + Vector3(v.x, 8, v.z)); _run(leaves, w[1] if out else 0.0, c + Vector3(0, 18, 0)); _run(petals, w[3] * 0.8 if out else 0.0, c + Vector3(0, 13, 0))
	if out and pour > 0.05:
		for i in int(pour * d * 520.0 + rng.randf()):
			var a := rng.randf() * TAU; var r := sqrt(rng.randf()) * 17.0; var p := Vector3(c.x + cos(a) * r, 0, c.z + sin(a) * r); p.y = maxf(G.world.ground(p.x, p.z), G.world.water_at(p.x, p.z)) + 0.05
			for j in 4: var b := rng.randf() * TAU; splash.emit_particle(Transform3D(Basis(), p), Vector3(cos(b) * 2.0, rng.randf_range(2.0, 4.6), sin(b) * 2.0), Color.WHITE, Color.WHITE, GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)
		thunder -= d
		if thunder < 0.0 and rain > 0.6: thunder = rng.randf_range(18, 50); strike()
	sound.volume_db = lerpf(sound.volume_db, linear_to_db(maxf(pour * (0.75 if out else 0.12), 0.0001)), 1.0 - exp(-d * 2.0))
	if G.main.started and now() != shown:
		if shown >= 0: G.ui.banner("The season changes", NAMES[now()], ["Warm light and tall grass.", "The leaves turn to gold.", "Snow covers the forest.", "Everything grows again."][now()])
		shown = now()
func _run(p: GPUParticles3D, amount: float, at: Vector3) -> void:
	p.global_position = at; var on := amount > 0.02
	if on: p.amount_ratio = clampf(amount, 0.0, 1.0); p.visible = true
	if p.emitting != on: p.emitting = on
