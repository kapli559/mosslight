class_name Cuts extends Node3D
## Chopping plants: the plant falls over, leaves something useful, and slowly grows back.

const KINDS := {  # what it drops, how many good chops it takes, how close the stem has to be
	"grass_medium_01": [{"stem": 1, "fiber": 1}, 1, 3.2], "grass_medium_02": [{"stem": 1}, 1, 3.4], "bermuda": [{"stem": 1}, 1, 2.6], "shrub_sorrel_01": [{"stem": 1}, 1, 2.4], "weed_plant_02": [{"bigleaf": 1}, 1, 3.4],
	"nettle_plant": [{"fiber": 2, "stem": 1}, 2, 3.4], "periwinkle_plant": [{"bigleaf": 1, "petal": 1}, 2, 4.0], "fern_02": [{"bigleaf": 1, "stem": 2}, 2, 4.4], "calathea_orbifolia_01": [{"bigleaf": 2}, 2, 4.4], "anthurium_botany_01": [{"bigleaf": 2, "stem": 1}, 2, 4.4],
	"broadleaf": [{"bigleaf": 3, "stem": 2}, 3, 4.4], "celandine_01": [{"petal": 2}, 1, 3.2], "dandelion_01": [{"petal": 1, "stem": 1}, 1, 3.4], "flower_empodium": [{"petal": 2}, 1, 3.2], "flower_gazania": [{"petal": 2}, 1, 3.4],
	"starflower": [{"petal": 1, "glowsap": 1}, 1, 3.0], "lanternbell": [{"glowsap": 2, "stem": 1}, 2, 3.0], "orbs": [{"glowsap": 1}, 1, 2.8], "curlfan": [{"glowsap": 1, "petal": 1}, 1, 3.0], "fiddle": [{"stem": 1, "glowsap": 1}, 2, 3.2], "glowtuft": [{"glowsap": 1}, 1, 2.0],
	"pachira_bark": [{"bark": 3, "stem": 3, "bigleaf": 3}, 5, 4.6], "pachira_aquatica_01": [{}, 99, 0.0], "kelp": [{"stem": 1, "fiber": 1}, 1, 3.0], "seagrass": [{"fiber": 1}, 1, 2.4]}
const BACK := 420.0              # seconds until it has grown again
var gone := {}                   # "group/number" -> what was cut and when
var hurt := {}
var tick := 0.0

func _xf(g: Dictionary, i: int) -> Transform3D:
	var b := G.world.buf; var o: int = g.off + i * 12
	return Transform3D(Basis(Vector3(b[o], b[o + 4], b[o + 8]), Vector3(b[o + 1], b[o + 5], b[o + 9]), Vector3(b[o + 2], b[o + 6], b[o + 10])), Vector3(b[o + 3], b[o + 7], b[o + 11]))

func near(p: Vector3, reach: float, kinds := KINDS) -> Array: # plants whose stem is close to p, nearest first
	var l := []; var b := G.world.buf
	for gi in G.world.groups.size():
		var g := G.world.groups[gi]
		if not kinds.has(g.kind): continue
		if not g.has("r"): var m := 0.0; for i in g.n: var o: int = g.off + i * 12; m = maxf(m, b[o + 3] * b[o + 3] + b[o + 11] * b[o + 11]); g.r = sqrt(m)
		var dx: float = p.x - g.at.x; var dz: float = p.z - g.at.z; var rr: float = g.r + 5.0
		if dx * dx + dz * dz > rr * rr: continue
		var far := minf(KINDS[g.kind][2], reach)
		for i in g.n:
			var o: int = g.off + i * 12; var x := b[o + 3] - dx; var z := b[o + 11] - dz; var q := x * x + z * z
			if q < far * far and absf(b[o + 7] + g.at.y - p.y) < 6.0 and not gone.has("%d/%d" % [gi, i]): l.append([q, gi, i])
	l.sort_custom(func(a, c): return a[0] < c[0]); return l

func chop(from: Vector3, dir: Vector3, power: float) -> bool:
	var flat := Vector3(dir.x, 0, dir.z).normalized(); var p := from + flat * 1.5; var n := 0; var got := {}
	for h in near(p, 9.0).slice(0, 4):
		var g := G.world.groups[h[1]]; var k: Array = KINDS[g.kind]
		if k[1] > 90: continue
		var key := "%d/%d" % [h[1], h[2]]; hurt[key] = hurt.get(key, 0.0) + (0.7 if power < 10.0 else 1.0 if power < 30.0 else 1.8); n += 1
		var at: Vector3 = g.at + _xf(g, h[2]).origin
		if hurt[key] < k[1]: G.main.puff(at.lerp(from, 0.3) + Vector3(0, 0.8, 0), Color(0.45, 0.6, 0.2), 8, 0.4); continue
		hurt.erase(key); _fell(h[1], h[2], flat)
		for i in k[0]: got[i] = got.get(i, 0) + k[0][i]
		if g.kind == "pachira_bark": # the crown belongs to the trunk
			for t in near(at, 1.0, {"pachira_aquatica_01": 1}): _fell(t[1], t[2], flat)
			_body(at, false)
		G.story.event("cut", 1)
	if n: G.sfx.play("cut", -4.0, randf_range(0.88, 1.15)); G.world.thump(p + Vector3(0, 1, 0), 0.8); G.player.shake(0.05)
	for i in got: for j in mini(got[i], 4): G.story.drop(i, p + flat * randf_range(0.4, 1.6) + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2)))
	return n > 0

func _body(at: Vector3, on: bool) -> void: # a small tree is solid only while it stands
	for b in G.world.get_children(): if b is StaticBody3D and String(b.get_meta("kind", "")).begins_with("pachira") and b.position.distance_to(at) < 1.0: b.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED; (b as StaticBody3D).collision_layer = 1 if on else 0

func _fell(gi: int, i: int, dir: Vector3) -> void:
	var g := G.world.groups[gi]; var t := _xf(g, i); var tall: float = (World.meshes[g.mesh] as Mesh).get_aabb().end.y * t.basis.y.length(); var under: bool = G.world.water_at(g.at.x + t.origin.x, g.at.z + t.origin.z) > g.at.y + t.origin.y + 1.0
	gone["%d/%d" % [gi, i]] = {"g": gi, "i": i, "t": BACK}; _grow(g, i, t, 0.14)
	var n := MeshInstance3D.new(); n.mesh = World.meshes[g.mesh]; n.material_override = g.mat; n.transform = Transform3D(t.basis, g.at + t.origin); add_child(n)
	var ax := dir.cross(Vector3.UP).normalized() * -1.0; var start := n.transform; var time := clampf(0.34 + tall * 0.022, 0.4, 1.9); var tw := create_tween(); var top := randf_range(1.42, 1.56)
	tw.tween_method(func(a: float): n.transform = Transform3D(Basis(ax, a) * start.basis, start.origin + Vector3(0, minf(a, 0.3) * (0.6 if not under else 3.0), 0)), 0.0, top, time * (2.5 if under else 1.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if tall > 14.0 and not under: tw.tween_callback(func(): G.sfx.at("thud", start.origin + dir * tall * 0.5, minf(tall * 0.12 - 8.0, 2.0), 1.3 - tall * 0.006); G.world.thump(start.origin + dir * tall * 0.4, 1.0); G.main.puff(start.origin + dir * tall * 0.5, Color(0.4, 0.42, 0.25), 24, 1.6))
	tw.tween_method(func(a: float): n.transform = Transform3D(Basis(ax, a) * start.basis, n.position), top, top - 0.09, 0.12); tw.tween_method(func(a: float): n.transform = Transform3D(Basis(ax, a) * start.basis, n.position), top - 0.09, top, 0.14)
	tw.tween_interval(3.0 + tall * 0.08); tw.tween_method(func(s: float): n.transform = Transform3D(Basis(ax, top) * start.basis * s, start.origin), 1.0, 0.02, 1.2); tw.tween_callback(n.queue_free)

func _grow(g: Dictionary, i: int, t: Transform3D, s: float) -> void: RenderingServer.multimesh_instance_set_transform(g.mm, i, Transform3D(t.basis * s, t.origin))

func _process(d: float) -> void:
	tick -= d
	if tick > 0.0: return
	tick = 0.25
	for k in gone.keys():
		var c: Dictionary = gone[k]; c.t -= 0.25
		if c.t > 12.0: continue
		var g := G.world.groups[c.g]; _grow(g, c.i, _xf(g, c.i), lerpf(1.0, 0.14, clampf(c.t / 12.0, 0.0, 1.0)))
		if c.t <= 0.0: gone.erase(k); if g.kind == "pachira_bark": _body(g.at + _xf(g, c.i).origin, true)
