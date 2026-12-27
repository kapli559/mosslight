class_name Life extends Node3D
## Small life that is only there to be looked at: fish, floating glow seeds, bubbles.

const MIDDLE := Vector3(235, 0, 335)
var fish: Array[Dictionary] = []
var seeds: GPUParticles3D
var bubbles: GPUParticles3D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 8; var mats := {}
	for k in {"fish_a": 2.6, "fish_b": 1.5, "fish_c": 5.5}: mats[k] = World.shader_mat("fish", {"grain": World.noise_tex(false, 0.02), "len": {"fish_a": 2.6, "fish_b": 1.5, "fish_c": 5.5}[k]})
	for s in 13:
		var kind: String = "fish_c" if s % 5 == 4 else "fish_b" if s % 2 else "fish_a"; var a := rng.randf() * TAU; var r := rng.randf_range(10, 125); var home := MIDDLE + Vector3(cos(a) * r, 0, sin(a) * r); var bed := G.world.ground(home.x, home.z)
		if bed > -7.0: continue
		home.y = lerpf(bed + 2.5, -3.0, rng.randf_range(0.1, 0.8))
		for i in {"fish_a": 7, "fish_b": 16, "fish_c": 1}[kind]:
			var n := MeshInstance3D.new(); n.mesh = World.meshes[kind]; n.material_override = mats[kind]; n.scale = Vector3.ONE * rng.randf_range(0.75, 1.25); n.visibility_range_end = 150.0; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(n)
			var off := Vector3(rng.randfn(), rng.randfn() * 0.5, rng.randfn()) * (3.6 if kind == "fish_a" else 2.6); fish.append({"n": n, "home": home, "off": off, "s": s, "r": rng.randf_range(9, 20) if i == 0 else fish[-1].r, "p": home + off, "v": Vector3(1, 0, 0), "ph": rng.randf() * 6.0, "k": kind}); n.position = home + off
	seeds = _float(26, Vector3(42, 13, 42), 15.0, World.meshes["drifter"], World.mat("drifter"), 0.5); bubbles = _float(60, Vector3(20, 12, 20), 6.0, _bubble(), null, 1.6)

func _bubble() -> Mesh: var s := SphereMesh.new(); s.radius = 0.09; s.height = 0.18; s.radial_segments = 10; s.rings = 6; var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.7, 0.95, 1.0, 0.16); m.roughness = 0.0; m.rim_enabled = true; m.rim = 1.0; m.rim_tint = 0.0; s.material = m; return s
func _float(n: int, box: Vector3, life: float, mesh: Mesh, mat: Material, up: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.preprocess = life; p.local_coords = false; p.visibility_aabb = AABB(-box * 2, box * 4); p.randomness = 1.0; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.gravity = Vector3.ZERO; m.direction = Vector3.UP; m.spread = 30; m.initial_velocity_min = up * 0.5; m.initial_velocity_max = up * 1.5; m.turbulence_enabled = true; m.turbulence_noise_strength = 0.6; m.turbulence_noise_scale = 5.0; m.turbulence_influence_min = 0.02; m.turbulence_influence_max = 0.06; m.scale_min = 0.4; m.scale_max = 1.0
	var c := Curve.new(); c.add_point(Vector2(0, 0)); c.add_point(Vector2(0.15, 1)); c.add_point(Vector2(0.85, 1)); c.add_point(Vector2(1, 0)); var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct; p.process_material = m; p.draw_pass_1 = mesh; p.material_override = mat; add_child(p); return p

func _process(d: float) -> void:
	if not G.player: return
	var p := G.player.global_position; var w := G.world
	seeds.global_position = p + Vector3(0, 8, 0); seeds.amount_ratio = clampf(w.dark * (1.0 - w.dive), 0.0, 1.0); seeds.visible = w.dark > 0.05 and not w.in_nest; bubbles.global_position = p; bubbles.visible = w.dive > 0.3
	if p.distance_to(MIDDLE) > 290.0: return
	var t := Time.get_ticks_msec() * 0.001; d = minf(d, 0.05)
	for f in fish: # follow the school in a lazy loop, dart away from the hero
		var a: float = t * 0.16 * (1.0 if f.s % 2 else -1.0) + f.s; var goal: Vector3 = f.home + Vector3(cos(a) * f.r, sin(a * 1.7) * 1.6, sin(a * 2.0) * f.r * 0.6) + f.off; var v: Vector3 = (goal - f.p) * 0.6; var away: Vector3 = f.p - p; var l := away.length()
		if l < 6.0 and w.dive > 0.1: v += away / maxf(l, 0.1) * (6.0 - l) * 4.0
		v = v.limit_length(11.0); f.v = f.v.lerp(v, 1.0 - exp(-d * 2.5)); f.p += f.v * d; f.p.y = clampf(f.p.y, w.ground(f.p.x, f.p.z) + 0.8, -1.0); var s: float = f.v.length(); f.ph += d * (2.0 + s * 2.2)
		var n: MeshInstance3D = f.n; n.position = f.p; n.set_instance_shader_parameter("phase", f.ph); n.set_instance_shader_parameter("speed", clampf(0.5 + s * 0.12, 0.5, 1.6))
		if s > 0.05: var sc := n.scale; n.quaternion = n.quaternion.slerp(Basis.looking_at(f.v / s, Vector3.UP if absf(f.v.y / s) < 0.95 else Vector3.RIGHT).get_rotation_quaternion(), 1.0 - exp(-d * 4.0)); n.scale = sc
