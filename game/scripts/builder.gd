class_name Builder extends Node3D
## Things made from cut plants: choose a place, put it down, use it.

const THINGS := ["tent", "boat", "lamp"]
var holding := ""                # what you are about to put down
var ghost: MeshInstance3D
var fits := false
var placed: Array[Dictionary] = []

func _ready() -> void:
	ghost = MeshInstance3D.new(); var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.rim_enabled = true; ghost.material_override = m; ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ghost.visible = false; ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(ghost)

func begin(k: String) -> void: holding = k; ghost.mesh = World.meshes[k]; ghost.visible = true; G.sfx.play("click")
func stop() -> void: holding = ""; ghost.visible = false
func cycle() -> void: # B: the next thing in the bag, or put it away again
	var own := THINGS.filter(func(k): return G.story.inv.get(k, 0) > 0); var i := own.find(holding) + 1
	if own.is_empty(): G.ui.toast("Nothing to build. Cut plants, then craft a tent, a boat or a lamp (Tab)"); return
	if i >= own.size() and holding != "": stop()
	else: begin(own[i])

func _process(_d: float) -> void:
	if holding == "": return
	if G.player.dead or G.player.mount or G.world.in_nest or G.player.boat: stop(); return
	var c := G.player.cam.global_position; var l := G.player.look_dir(); var far := 13.0 if holding != "lamp" else 7.0; var flat := Vector3(l.x, 0, l.z).normalized(); var p := G.player.global_position + flat * far; var w := G.world.water_at(p.x, p.z); var g := G.world.ground(p.x, p.z)
	var h := G.player._ray(p + Vector3.UP * 5.0, p + Vector3.DOWN * 9.0)
	if holding == "boat": p.y = maxf(w, g); fits = w > g + 1.3
	else: p = h.position if not h.is_empty() else Vector3(p.x, g, p.z); fits = not h.is_empty() and h.normal.y > 0.72 and w < p.y
	fits = fits and not placed.any(func(q): return q.p.distance_to(p) < (3.0 if holding == "lamp" else 8.0)); ghost.global_transform = Transform3D(Basis(Vector3.UP, G.player.yaw), p); ghost.material_override.albedo_color = Color(0.45, 1.0, 0.65, 0.3) if fits else Color(1.0, 0.3, 0.2, 0.3)
	if c.distance_to(p) > 40.0: fits = false

func put() -> void:
	if not fits: G.ui.toast("A boat needs deeper water" if holding == "boat" else "It does not fit here"); return
	var k := holding; G.story.inv[k] -= 1; stop(); add(k, ghost.global_position, G.player.yaw); G.sfx.play("craft"); G.main.puff(ghost.global_position + Vector3(0, 1, 0), Color(0.6, 0.65, 0.4), 30, 1.6); G.story.event("place_" + k, 1); G.story.save()

func add(k: String, p: Vector3, yaw: float) -> void:
	var n := World.prop(k); n.position = p; n.rotation.y = yaw; G.world.add_child(n); var q := {"k": k, "p": p, "yaw": yaw, "n": n}
	if k == "lamp": var l := OmniLight3D.new(); l.light_color = Color(0.45, 1.0, 0.9); l.omni_range = 24; l.light_energy = 3.2; l.position = Vector3(1.32, 2.85, 0); l.shadow_enabled = false; l.light_volumetric_fog_energy = 0.7; n.add_child(l)
	if k != "boat": q.body = G.world.solid(k, "mesh", n.transform)
	q.thing = {"p": p + Vector3(0, 0.5, 0), "r": 6.5 if k != "lamp" else 3.4, "text": {"tent": "Leaf tent", "boat": "Leaf boat", "lamp": "Pick up the lamp"}[k], "f": use.bind(q)}; G.story.things.append(q.thing); placed.append(q)

func use(q: Dictionary) -> void:
	if q.k == "lamp": _pack(q); return
	var c: int = await G.ui.ask({"tent": "The leaves smell of rain and summer.", "boat": "It floats. Mostly."}[q.k], {"tent": ["Sleep until the morning", "Pack it up", "Leave it"], "boat": ["Sail", "Pack it up", "Leave it"]}[q.k])
	if c == 1: _pack(q)
	elif c == 0 and q.k == "boat": G.player.board(q)
	elif c == 0:
		G.story.busy += 1; await G.ui.fade(1.0, 1.2, "You sleep like a seed."); G.world.weather.morning(); G.player.hp = G.player.max_hp; G.player.safe = q.p + Vector3(0, 1.0, 0); G.world.weather.want = 0.0; G.world.weather.rain = 0.0; G.world.weather.next = 200.0; await get_tree().create_timer(0.05 if G.main.fast else 1.4).timeout; G.story.busy -= 1; G.story.event("rest", 1); G.story.save(); await G.ui.fade(0.0, 1.2); G.ui.toast("You will wake up here if something goes wrong")

func _pack(q: Dictionary) -> void:
	q.n.queue_free(); if q.has("body"): q.body.queue_free()
	G.story.things.erase(q.thing); placed.erase(q); G.story.give(q.k); G.sfx.play("pickup"); G.story.save()
func list() -> Array: return placed.map(func(q): return [q.k, q.n.position.x, q.n.position.y, q.n.position.z, q.n.rotation.y])
