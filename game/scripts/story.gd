class_name Story extends Node
## Runs the quests, the bag, crafting, the story characters, pickups and the wildlife.

static var SAVE := "user://save.json"
const PLACES := {"wake": "The Pale Ring", "hollow": "The Hollow", "shop": "The Old Stump", "bounce": "Redcap Grove", "dot": "Sticky Bank", "shore": "Mirror Lake", "island": "Lily Island", "picnic": "The Lost Picnic", "meadow": "Sunfall Meadow", "wasps": "The Paper Nest", "hilltop": "Windcrest Hill", "mantis": "The Green Court", "nest": "The Great Mound", "brood": "Edge of the Dark", "gate": "The Root Gate", "moth": "Luna's Rest", "stone1": "First Stone", "stone2": "Second Stone", "stone3": "Third Stone", "stone4": "Fourth Stone", "weaver": "The Weaver's Lair", "heart": "The Heart Stump", "gus": "Gus's Lunch"}
const SAFE := ["wake", "hollow", "shop", "gus", "moth", "bounce"]
const CHAT := {
	"barnaby": ["If I squash you by accident, I am very sorry in advance.", "Eat your dew. Small people dry out fast.", "The trail lights lead to everything worth seeing. Mostly.", "I had a hat once. It was an acorn. I miss it."], "sela": ["Take your time, darling. I will.", "I left home this morning. I am almost at the door.", "Browse with your eyes. I can feel fingerprints."],
	"dot": ["If anyone asks, I was never stuck in resin.", "Seven spots. One for each time I was right.", "I can see your bald spot from up there. Kidding. Mostly."], "gus": ["Nom.", "Is it lunch? It feels like lunch.", "Leaves again. I love leaves again."],
	"thistle": ["At ease, corporal! No, more at ease than that!", "I counted the flowers. All present.", "A soldier always lands on both feet. Or all six."], "ambra": ["My house is your house. Please do not eat my house.", "Eleven thousand birthdays a year. Imagine the singing."],
	"luna": ["The dark is not evil. It is only lost.", "I fly to lights. It is not a hobby. It is a problem."], "rook": ["The sun is warm. I had forgotten that it does that.", "Barney kept my bed for me. It is a hole. It is a wonderful hole."]}
const LOST := {"coin": "A coin the size of a round table.", "pencil": "A pencil. It could be a tree. It smells like school.", "button": "A blue button from somebody's coat. It would make a good boat.", "cap": "A bottle cap. A bath, if you are brave.", "matchbox": "A matchbox. A whole bedroom, with a drawer for a bed.", "key": "A house key. Somebody is still standing outside a door.", "spool": "A spool of thread. A rope for a hundred lives.", "pin": "Another pin. The forest is full of swords."}
const TINT := {"dew": Color(0.6, 0.9, 1), "berry": Color(1, 0.35, 0.4), "resin": Color(1, 0.65, 0.2), "nectar": Color(1, 0.85, 0.3), "spore": Color(0.3, 1, 1), "heartspore": Color(0.3, 1, 1), "silk": Color(0.9, 0.95, 1), "jelly": Color(1, 0.8, 0.9)}

class Track:
	var id := "main"
	var def := {}
	var step := 0
	var count := 0.0
	var live := false

var inv := {}
var quest := 0
var main := Track.new()
var sides := {}
var done := {}
var taken := {}
var found := {}
var npcs := {}
var busy := 0
var picks: Array[Dictionary] = []
var things: Array[Dictionary] = []
var near := {}
var follow := "main"               # the quest the marker leads to
var goal := Vector3.INF          # where the marker points
var time := 0.0
var t_tick := 0.0
var t_wild := 0.0
var t_save := 60.0
var stones := {}
var spark: Mesh
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	main.def = StoryData.MAIN[0]
	for p in G.world.data.pickups: picks.append({"k": p[0], "p": Vector3(p[1], p[2], p[3]), "n": null, "t": 0.0})
	rng.seed = 3
	for i in 14: var a := rng.randf() * TAU; var r := rng.randf_range(4, 15); picks.append({"k": "spore", "p": G.world._nest_floor(G.world.room("farm") + Vector3(cos(a) * r, 0, sin(a) * r)), "n": null, "t": 0.0})
	var q := QuadMesh.new(); q.size = Vector2(1.1, 1.1); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_texture = World._dot(); m.albedo_color = Color(1, 0.9, 0.6, 0.35); m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 70; m.distance_fade_max_distance = 40; q.material = m; spark = q
	_dress()

func _fit(n: String, r: float) -> float: return r / (World.meshes[n].get_aabb().size.x * 0.5)
func _dress() -> void: # the things you can use with E
	var w := G.world; var h := World.prop("anthole"); h.position = w.poi("nest"); w.add_child(h); w.solid("anthole", "mesh", h.transform); var dd := World.prop("darkdisc"); dd.position = h.position + Vector3(0, 0.25, 0); dd.scale = Vector3.ONE * _fit("darkdisc", 5.2); w.add_child(dd); var wn := World.prop("waspnest"); wn.position = w.poi("wasps") - Vector3(0, 1.6, 0); w.add_child(wn); w.solid("waspnest", "mesh", wn.transform); things.append({"p": w.poi("nest"), "r": 7.0, "text": "Climb into the ant nest", "f": enter_nest}); things.append({"p": w.room("entry"), "r": 7.0, "text": "Climb back to the surface", "f": leave_nest})
	for i in range(1, 5):
		var p := w.poi("stone%d" % i); var s := World.prop("mosstone"); s.position = p - Vector3(0, 0.3, 0); s.scale = Vector3.ONE * 2.2; w.add_child(s); w.solid("mosstone", "mesh", Transform3D(Basis.from_scale(s.scale), s.position)); var l := OmniLight3D.new(); l.light_color = Color(0.35, 1, 0.9); l.omni_range = 45; l.light_energy = 0; l.position = p + Vector3(0, 9, 0); w.add_child(l); var sm: ShaderMaterial = World.mat("prop").duplicate(); sm.set_shader_parameter("glow", 0.25); s.material_override = sm; l.set_meta("m", sm); stones["stone:%d" % i] = l; things.append({"p": p, "r": 10.0, "text": "Wake the Mosslight stone", "f": wake_stone.bind(i), "key": "stone:%d" % i})
	for i in w.data.lost.size(): var s: Array = w.data.lost[i]; _lost_thing(String(s[0]), Vector3(s[1], s[2], s[3]), i); things.append({"p": Vector3(s[1], s[2], s[3]), "r": 6.0, "text": "Look at the lost " + String(s[0]), "f": see_lost.bind(i), "key": "lost:%d" % i})
	for i in w.data.pages.size(): var s: Array = w.data.pages[i]; var n := World.prop("page"); n.position = Vector3(s[0], s[1] + 0.12, s[2]); n.rotation.y = i * 1.7; w.add_child(n); var q := MeshInstance3D.new(); q.mesh = spark; q.scale = Vector3.ONE * 2.6; q.position.y = 0.6; n.add_child(q); things.append({"p": n.position, "r": 5.5, "text": "Read the page", "f": read_page.bind(i), "key": "page:%d" % i, "node": n})
	for i in w.data.clams.size():
		var s: Array = w.data.clams[i]; var n := World.prop("clam"); n.position = Vector3(s[0], s[1] + 0.9, s[2]); n.rotation.y = s[3]; w.add_child(n); var q := World.prop("i_pearl"); q.position = Vector3(0, 0.1, 0.4); q.scale = Vector3.ONE * 0.9; n.add_child(q); var gl := OmniLight3D.new(); gl.light_color = Color(0.8, 0.95, 1.0); gl.omni_range = 7; gl.light_energy = 1.2; gl.position.y = 1.2; q.add_child(gl)
		things.append({"p": n.position, "r": 5.0, "text": "Take the pearl", "f": take_pearl.bind(i), "key": "pearl:%d" % i, "node": q})
	for i in w.data.lookouts.size(): var s: Array = w.data.lookouts[i]; things.append({"p": Vector3(s[0], s[1] + 1.0, s[2]), "r": 8.0, "text": "Look out over the forest", "f": look_out.bind(i), "key": "look:%d" % i})
	for c in [["weaver", 9, 26.0], ["brood", 4, 15.0]]: # webs and wrapped-up prey
		for i in c[1]:
			var a: float = i * TAU / c[1] + 0.4; var p := w.poi(c[0]) + Vector3(cos(a), 0, sin(a)) * float(c[2]); p.y = w.ground(p.x, p.z); var n := World.prop("cocoon" if i % 2 else "web"); n.position = p + Vector3(0, 0.0 if i % 2 else 5.0, 0); n.rotation.y = -a + PI / 2; n.scale = Vector3.ONE * rng.randf_range(1.5, 2.4); w.add_child(n)

func _lost_thing(k: String, p: Vector3, i: int) -> void: # version 1 forgot to show them
	var n := World.prop(k); n.position = p; n.rotation.y = i * 2.1; var b: AABB = World.meshes[k].get_aabb(); n.position.y -= minf(b.position.y, 0.0) + 0.3; G.world.add_child(n); G.world.solid(k, "mesh", n.transform)
func take_pearl(i: int) -> void: taken["pearl:%d" % i] = true; give("pearl"); G.sfx.play("pickup"); _hide_taken(); save()
func look_out(i: int) -> void:
	taken["look:%d" % i] = true; G.sfx.play("quest", -6.0); give("glowsap", 2); G.ui.banner("Lookout", "%d of %d" % [progress_of("look:"), G.world.data.lookouts.size()], "The whole forest lies below you."); save()

# ------------------------------------------------------------------ bag
func has(i: String) -> bool:
	if i == "wings": return quest > 13 or quest == 13 and main.step >= 2
	return inv.get(i, 0) > 0
func give(i: String, n := 1, quiet := false) -> void:
	inv[i] = inv.get(i, 0) + n
	if not quiet: G.ui.got(i, n)
func drop(i: String, at: Vector3) -> void: at.y = (G.world._nest_floor(at).y if at.y < World.NEST_Y * 0.5 else maxf(G.world.ground(at.x, at.z), G.world.water_at(at.x, at.z))) + 0.1; picks.append({"k": i, "p": at, "n": null, "t": 0.0, "life": 150.0})
func can_craft(r: String) -> bool:
	var d: Array = StoryData.RECIPES[r]
	return chapter() >= d[2] and (d[3] in ["item", "build"] or not has(r)) and d[1].keys().all(func(i): return inv.get(i, 0) >= d[1][i])
func craft(r: String) -> void:
	if not can_craft(r): return
	var d: Array = StoryData.RECIPES[r]
	for i in d[1]: inv[i] -= d[1][i]
	give(r); G.sfx.play("craft"); G.player.equip(); save()
	if d[3] == "build" and not G.main.fast: G.ui.close(); G.world.builder.begin(r)
func heal() -> void:
	var p := G.player
	if p.dead or p.hp >= p.max_hp: G.ui.toast("You feel fine"); return
	var best := ""
	for i in ["tonic", "dew", "berry"]: if has(i) and (best == "" or i == "dew" and p.max_hp - p.hp < 45.0): best = i
	if best == "": G.ui.toast("Nothing to heal with. Find dewdrops!"); return
	inv[best] -= 1; p.hp = minf(p.max_hp, p.hp + {"tonic": 60.0, "dew": 28.0, "berry": 16.0}[best]); G.sfx.play("drink"); p.hands.drink()
func chapter() -> int: return StoryData.MAIN[mini(quest, StoryData.MAIN.size() - 1)].ch

# ------------------------------------------------------------------ quests
func cur(t: Track) -> Dictionary: return t.def.steps[t.step] if t.def.has("steps") and t.step < t.def.steps.size() else {}
func tracks() -> Array: return [main] + sides.values()

func progress(t: Track) -> float:
	var s := cur(t)
	match s.get("t", ""):
		"get": return mini(inv.get(s.item, 0), int(s.n))
		"do": if s.ev in ["stone", "lost", "page", "look"]: return taken.keys().filter(func(k): return k.begins_with(s.ev + ":")).size()
		"pick": return taken.keys().filter(func(k): return k.begins_with(_pick_key(t))).size()
	return t.count
func _pick_key(t: Track) -> String: return "%s/%s/%d/" % [t.id, t.def.name, t.step]

func _watch(t: Track) -> void:
	var s := cur(t)
	if s.is_empty(): return
	if not t.live: t.live = true; _enter(t, s); return
	match s.t:
		"go": var w := where(s.at); var p := G.player.global_position; if Vector2(w.x - p.x, w.z - p.z).length() < s.r and absf(w.y - p.y) < 60.0: next(t)
		"get", "pick": if progress(t) >= s.n: next(t)
		"do": if s.ev == "enter_nest" and G.world.in_nest or progress(t) >= s.n: next(t)
		"craft": if has(s.item): next(t)
		"kill":
			if t.count >= s.n: next(t)
			elif s.has("spawn"): # keep enough of them alive
				var live := G.bugs.filter(func(b): return b.kind == s.kind and b.quest and not b.dead).size()
				for i in int(s.n - t.count) - live: Bug.make(s.kind, spot(where(s.spawn[2]), 8.0, 17.0), {"quest": true, "gloom": s.get("gloom", s.has("boss") and s.kind != "boss_mantis")})
		"talk": if s.has("take") and t.step > 0 and t.def.steps[t.step - 1].t == "get" and s.take.keys().any(func(i): return inv.get(i, 0) < s.take[i]): t.step -= 1; t.live = false

func _enter(t: Track, s: Dictionary) -> void:
	match s.t:
		"say": await say(s.say); next(t)
		"tool": give(s.item, 1); G.player.equip(); if s.has("say"): await say(s.say)
		"pick":
			for i in s.at.size():
				var key := _pick_key(t) + str(i)
				if not taken.has(key): var x: float = s.at[i][0]; var z: float = s.at[i][1]; picks.append({"k": s.item, "p": top(x, z) + Vector3(0, s.get("up", 0.3) * 0.5, 0), "n": null, "t": 0.0, "key": key})
		"heal": await _heal_forest(); next(t)
		"choice": await _ending(); next(t)
	if s.t == "tool": next(t)

func next(t: Track) -> void:
	var s := cur(t)
	if t.def.get("early", false) and s.t == "kill": _reward(t.def)
	t.step += 1; t.count = 0.0; t.live = false
	if t.step >= t.def.steps.size(): _finish(t)
	else: G.sfx.play("click", -6.0, 1.3); G.ui.pulse = 1.0
	cast(); save()

func _reward(def: Dictionary) -> void: for i in def.get("reward", {}): give(i, def.reward[i])

func _finish(t: Track) -> void:
	if not t.def.get("early", false): _reward(t.def)
	if t.def.has("hp"): G.player.max_hp += t.def.hp; G.player.hp = G.player.max_hp
	G.sfx.play("quest"); G.ui.banner("Quest complete", t.def.name, "+%d health" % t.def.hp if t.def.has("hp") else "")
	if t.id != "main": sides.erase(t.id); done[t.id] = true; return
	var ch := chapter(); quest += 1; t.step = 0; t.def = StoryData.MAIN[quest] if quest < StoryData.MAIN.size() else {}
	if quest >= StoryData.MAIN.size(): G.ui.banner("", "The forest is yours", "Keep exploring as long as you like.")
	elif chapter() != ch: G.ui.banner("Chapter %d" % chapter(), StoryData.CHAPTERS[chapter()], StoryData.TIPS[chapter()])
	_open_sides()

func _open_sides() -> void:
	for id in StoryData.SIDE:
		if quest >= StoryData.SIDE[id].from and not sides.has(id) and not done.has(id): var t := Track.new(); t.id = id; t.def = StoryData.SIDE[id]; sides[id] = t; G.ui.toast("New side story: " + t.def.name)

func event(ev: String, n: float) -> void: for t in tracks(): var s := cur(t); if s.get("t", "") == "do" and s.ev == ev: t.count += n
func killed(kind: String) -> void: for t in tracks(): var s := cur(t); if s.get("t", "") == "kill" and s.kind == kind: t.count += 1

func say(lines: Array) -> void:
	busy += 1
	for l in lines: var n: String = StoryData.NPCS[l[0]][1] if StoryData.NPCS.has(l[0]) else StoryData.WHO[l[0]]; await G.ui.say(n, l[1], l[0])
	G.ui.hush(); busy -= 1

func talk(n: String) -> void:
	var b := npc(n); G.player.face(b.center())
	for t in tracks():
		var s := cur(t)
		if s.get("t", "") == "talk" and s.who == n:
			await say(s.say)
			for i in s.get("take", {}): inv[i] = maxi(0, inv.get(i, 0) - s.take[i])
			next(t); return
	await say([[n, CHAT[n].pick_random()]])

func npc(n: String) -> Bug: return npcs.get(n)
func cast() -> void: # put every character where the story needs them
	for n in StoryData.NPCS:
		var d: Array = StoryData.NPCS[n]; var kind: String = d[0]; var at: String = d[2]; var off: Vector3 = d[3]; var on := true
		if n == "dot" and quest > 5: at = "hollow"; off = Vector3(9, 0, -3)
		if n == "rook": on = has("healed"); if quest > 23: at = "hollow"; off = Vector3(-17, 0, 7)
		if n == "gus": var s: int = sides.gus.step if sides.has("gus") else 9 if done.has("gus") else 0; kind = "cocoon" if s == 3 else "butterfly" if s > 3 else kind
		var key := kind + at; var old: Node3D = npcs.get(n)
		if old and (not on or old.get_meta("key") != key):
			if old is Bug and old.ridden: continue
			old.queue_free(); npcs.erase(n); old = null
		if not on or old: continue
		var p := where(at) + off; if at.begins_with("nest:"): p = G.world._nest_floor(p)
		else: p.y = G.world.ground(p.x, p.z)
		if kind == "cocoon": var c := World.prop("cocoon"); c.position = p; c.scale = Vector3.ONE * 1.5; c.set_meta("key", key); G.world.add_child(c); npcs[n] = c; continue
		var b := Bug.make(kind, p, {"npc": n, "scale": d[4] if n != "rook" or quest <= 23 else 2.8, "tint": d[5]}); b.set_meta("key", key); npcs[n] = b

# ------------------------------------------------------------------ places and markers
func where(at: String) -> Vector3:
	if at.begins_with("nest:"): return G.world.room(at.substr(5))
	if at in ["stones", "lost", "pages", "clams", "lookouts"]:
		var pre: String = {"stones": "stone:", "lost": "lost:", "pages": "page:", "clams": "pearl:", "lookouts": "look:"}[at]; return _closest(things.filter(func(t): return t.get("key", "").begins_with(pre) and not taken.has(t.key)).map(func(t): return t.p))
	return G.world.poi(at)
func _closest(l: Array) -> Vector3:
	var best := Vector3.INF; var p := G.player.global_position
	for v in l: if best == Vector3.INF or p.distance_squared_to(v) < p.distance_squared_to(best): best = v
	return best
func _source(i: String, key := "") -> Vector3: # nearest place to get an item
	var v := _closest(picks.filter(func(q): return q.k == i and q.t <= 0.0 and (key == "" or q.get("key", "").begins_with(key)) and (q.p.y < World.NEST_Y * 0.5) == G.world.in_nest).map(func(q): return q.p))
	if v == Vector3.INF and i in ["chitin", "silk", "stinger"]: v = _closest(G.bugs.filter(func(b): return b.foe and not b.dead).map(func(b): return b.position))
	return v
func wanted() -> Array: # what the quest you follow needs, shown on the round map
	var s := cur(sides.get(follow, main))
	match s.get("t", ""):
		"get", "pick": return [s.item]
		"craft": return StoryData.RECIPES[s.item][1].keys().filter(func(i): return inv.get(i, 0) < StoryData.RECIPES[s.item][1][i])
	return []
func travel(n: String) -> void: # from the map to a place you have already found
	var p := G.player
	if G.world.in_nest: G.ui.toast("You have to climb out of the nest first"); return
	if G.bugs.any(func(b): return b.angry and not b.dead and b.position.distance_to(p.global_position) < 60.0): G.ui.toast("Not while something is hunting you"); return
	if p.dead or busy > 0: return
	busy += 1; await G.ui.fade(1.0, 0.6, PLACES[n])
	if p.mount: p.dismount()
	if p.boat: p.unboard()
	var c := G.world.poi(n); p.warp(spot(c, 5.0, 10.0)); await get_tree().physics_frame; p.stuck_t = 0.0; p.free_me(); var to := c - p.global_position; p.yaw = atan2(-to.x, -to.z); p.pitch = 0.0
	G.world.gloom = G.world.biome(p.global_position.x, p.global_position.z).r; await get_tree().create_timer(0.05 if G.main.fast else 0.9).timeout; busy -= 1; save(); await G.ui.fade(0.0, 0.9)
func target(t: Track) -> Vector3:
	var s := cur(t); var v := Vector3.INF
	match s.get("t", ""):
		"go", "do": v = where(s.at) if s.has("at") else Vector3.INF
		"talk": var b: Node3D = npcs.get(s.who); v = b.position if b else Vector3.INF
		"pick": v = _source(s.item, _pick_key(t))
		"get": v = where(s.near) if s.has("near") and not G.world.in_nest else _source(s.item)
		"craft": for i in StoryData.RECIPES[s.item][1]: if inv.get(i, 0) < StoryData.RECIPES[s.item][1][i]: v = _source(i); break
		"kill": v = _closest(G.bugs.filter(func(b): return b.kind == s.kind and not b.dead).map(func(b): return b.position)); if v == Vector3.INF: v = where(s.spawn[2] if s.has("spawn") else "weaver")
	if v == Vector3.INF: return v
	var low := v.y < World.NEST_Y * 0.5
	if low != G.world.in_nest: return G.world.poi("nest") if low else G.world.room("entry")
	return v
func top(x: float, z: float) -> Vector3: # the highest solid thing at this spot
	var g := maxf(G.world.ground(x, z), G.world.water_at(x, z)); var h := G.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, g + 45, z), Vector3(x, g - 2, z))); return Vector3(x, maxf(g, h.position.y if h else g), z)
func spot(c: Vector3, r0: float, r1: float) -> Vector3: # a dry place around a point
	var p := c
	for i in 12:
		var a := randf() * TAU; var r := randf_range(r0, r1); p = c + Vector3(cos(a) * r, 0, sin(a) * r)
		if c.y < World.NEST_Y * 0.5:
			p = G.world._nest_floor(c + Vector3(cos(a) * r, 0, sin(a) * r) * 0.7)
			if absf(p.y - c.y) < 6.0: return p
		elif G.world.water_at(p.x, p.z) < G.world.ground(p.x, p.z) + 0.2: p.y = G.world.ground(p.x, p.z); return p
	return p

# ------------------------------------------------------------------ things to use
func _find_near() -> void:
	near = {}; var p := G.player.global_position; var best := INF
	if G.player.boat: near = {"text": "Leave the boat", "f": G.player.unboard}; return
	if busy > 0 or G.player.dead or G.player.mount: return
	for n in npcs:
		if not npcs[n] is Bug: continue
		var b: Bug = npcs[n]; var to := b.position - p; var l := Vector2(to.x, to.z).length() - b.radius + (100.0 if absf(to.y) > 11.0 else 0.0)
		if l < 4.5 and l < best:
			var wants := tracks().any(func(t): var s := cur(t); return s.get("t", "") == "talk" and s.who == n); best = l
			near = {"text": "Ride Dot", "f": G.player.whistle} if n == "dot" and has("wings") and not wants else {"text": "Talk to " + StoryData.NPCS[n][1], "f": talk.bind(n)}
	for t in things: if not taken.has(t.get("key", "")): var l: float = t.p.distance_to(p); if l < t.r and l < best: best = l; near = t
func use() -> void: if not near.is_empty(): var f: Callable = near.f; near = {}; G.player.hands.take(); f.call()

func enter_nest() -> void:
	busy += 1; await G.ui.fade(1.0, 0.7); G.player.warp(G.world._nest_floor(G.world.room("entry") + Vector3(4, 0, 4)) + Vector3(0, 0.5, 0)); G.world.set_mood(0, 0, true); event("enter_nest", 1); await get_tree().create_timer(0.3).timeout; busy -= 1; await G.ui.fade(0.0, 0.9)
func leave_nest() -> void:
	busy += 1; await G.ui.fade(1.0, 0.7); G.player.warp(G.world.poi("nest") + Vector3(0, 1, 9)); G.world.set_mood(0, 0, false); await get_tree().create_timer(0.3).timeout; busy -= 1; await G.ui.fade(0.0, 0.9)
func wake_stone(i: int) -> void:
	if quest < 20: G.ui.toast("The stone is cold. You do not know what to do with it yet."); return
	taken["stone:%d" % i] = true; G.sfx.play("stone"); G.main.puff(G.world.poi("stone%d" % i) + Vector3(0, 5, 0), Color(0.3, 1, 0.9), 40, 2.5); G.player.shake(0.4); _hide_taken(); G.world.healed = maxf(G.world.healed, 0.07 * progress_of("stone:")); save()
	for j in 2 + i % 2: var b := Bug.make("spider" if j == 0 else "ant_red", spot(G.world.poi("stone%d" % i), 18.0, 28.0), {"gloom": true}); b.angry = true
	G.ui.toast("The stone wakes up... and something heard it")
func progress_of(pre: String) -> int: return taken.keys().filter(func(k): return k.begins_with(pre)).size()
func see_lost(i: int) -> void:
	taken["lost:%d" % i] = true; G.sfx.play("pickup"); await say([["you", LOST.get(G.world.data.lost[i][0], "Something a giant dropped.")]]); give("tonic"); G.ui.toast("Lost things found: %d / 8" % progress_of("lost:")); save()
func read_page(i: int) -> void:
	var k := progress_of("page:"); taken["page:%d" % i] = true; G.sfx.play("pickup"); _hide_taken(); await say([["you", "\"" + StoryData.PAGES[mini(k, 11)] + "\""]]); G.ui.toast("Journal pages: %d / 12" % (k + 1)); save()
func _hide_taken() -> void:
	for t in things: if t.has("node"): t.node.visible = not taken.has(t.key)
	for s in stones: stones[s].light_energy = 7.0 if taken.has(s) else 0.0; stones[s].get_meta("m").set_shader_parameter("glow", 1.5 if taken.has(s) else 0.25)

func _heal_forest() -> void:
	busy += 1; G.sfx.play("stone"); G.sfx.play("quest"); await G.ui.fade(1.0, 1.5, "The light comes back.", Color(0.85, 1.0, 0.95)); inv.healed = 1; G.world.healed = 1.0
	for b in G.bugs.duplicate(): if b.gloomed and b.npc == "": b.queue_free()
	cast(); await get_tree().create_timer(2.0).timeout; await G.ui.fade(0.0, 2.0); busy -= 1
func _ending() -> void:
	busy += 1; var c: int = await G.ui.ask("The pale ring hums. One touch, and you are big again.", ["Go home", "Stay small"]); inv.ending = c + 1; G.sfx.play("stone")
	await G.ui.fade(1.0, 2.5, "", Color(0.9, 1.0, 0.94) if c == 0 else Color.BLACK)
	await G.ui.credits(["You wake up on a picnic blanket. The sun is going down. Your friends are shouting your name.", "In your pocket there is a dandelion seed, a thorn, and a dewdrop that never dries.", "You walk home slowly, and you look where you put your feet.", "Next summer, somebody leaves a tiny hat, made from an acorn, by the hollow log."] if c == 0 else ["You take your hand off the ring. The light sinks back into the ground, and the forest breathes in.", "Barnaby pretends that he has something in his eye. All of his eyes.", "They build you a house in an empty snail shell. Dot says the roof needs more spots.", "And every spring, you plant one more pale mushroom. In case somebody else wakes up small."])
	await G.ui.fade(0.0, 2.0); busy -= 1

# ------------------------------------------------------------------ every moment
func _process(d: float) -> void:
	_drift(d)
	if G.main.started: time += d
	t_tick -= d
	if t_tick > 0.0: return
	t_tick = 0.12; t_wild -= 0.12; _pickups(0.12)
	if t_wild <= 0.0: t_wild = 0.5; _wildlife()
	if not G.main.started or G.player.dead: near = {}; return
	_find_near()
	if busy == 0: for t in tracks(): if busy == 0: _watch(t)
	goal = target(sides.get(follow, main)); t_save -= 0.12
	if t_save <= 0.0 and busy == 0: t_save = 60.0; save()
	for n in PLACES: if not found.has(n) and G.player.global_position.distance_to(G.world.poi(n)) < 30.0: found[n] = true; G.ui.place(PLACES[n])

func _drift(d: float) -> void: # nearby pickups fly into your hands
	var p := G.player.global_position + Vector3(0, 0.8, 0)
	for i in range(picks.size() - 1, -1, -1):
		var q := picks[i]
		if q.n == null or not q.get("pull", false): continue
		q.n.position = q.n.position.move_toward(p, d * 16.0)
		if q.n.position.distance_to(p) > 0.7: continue
		q.n.queue_free(); q.n = null; q.pull = false; give(q.k); G.sfx.play("pickup", -9.0, randf_range(0.95, 1.12))
		if q.has("key"): taken[q.key] = true
		if q.has("key") or q.has("life"): picks.remove_at(i)
		else: q.t = 260.0
func _pickups(d: float) -> void:
	var p := G.player.global_position; var fresh := false
	for i in range(picks.size() - 1, -1, -1):
		var q := picks[i]; var l: float = q.p.distance_squared_to(p)
		if q.t > 0.0: q.t -= d; continue
		if q.has("life"):
			q.life -= d
			if q.life <= 0.0:
				if q.n: q.n.queue_free()
				picks.remove_at(i); continue
		if q.n == null and l < 8100.0:
			if l > 900.0 and not (q.has("ok") or q.has("key") or q.has("life")): # finding an open spot takes a moment, so the far ones come one by one
				if fresh: continue
				fresh = true
			_show(q)
		elif q.n and l > 10000.0: q.n.queue_free(); q.n = null
		if q.n and l < 11.0 and G.main.started and not G.player.dead: q.pull = true
func _open_at(v: Vector3) -> bool: # can you stand here and walk up to it from most sides? (logs are hollow, so look from outside too)
	var at := Vector3(v.x, G.world.ground(v.x, v.z), v.z); var shut := 0
	if G.world.water_at(v.x, v.z) > at.y + 0.5 or not G.player._fits(at): return false
	for i in 8:
		var o := Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0)); var a := at + o * 7.0; var b := at + o * 2.4; a.y = G.world.ground(a.x, a.z) + 1.4; b.y = G.world.ground(b.x, b.z) + 1.4
		for h in [G.player._ray(a, b), G.player._ray(b, a)]: if h and h.collider.has_meta("kind"): shut += 1; break
	return shut <= 2
func _clear(at: Vector3) -> Vector3: # a pickup under a log or behind a root moves to the nearest open spot
	for r: float in [0.0, 2.0, 4.0, 6.0, 9.0, 12.0, 16.0]: for i in (1 if r == 0.0 else 8):
		var v := at + Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0)) * r
		if _open_at(v): return Vector3(v.x, G.world.ground(v.x, v.z), v.z)
	return at
func _show(q: Dictionary) -> void:
	if not (q.has("key") or q.has("life") or q.has("ok") or q.p.y < World.NEST_Y * 0.5): q.p = _clear(q.p); q.ok = true
	var it: Array = StoryData.ITEMS[q.k]; var m := World.prop(StoryData.MESH.get(q.k, q.k)); m.position = q.p; m.scale = Vector3.ONE * it[2]; m.rotation.y = q.p.x * 7.0; G.world.add_child(m); q.n = m
	var s := MeshInstance3D.new(); s.mesh = spark; s.position.y = 0.45 / it[2]; s.scale = Vector3.ONE * (2.4 if q.has("key") else 1.0) / it[2]; m.add_child(s)
	if TINT.has(q.k): var c: Color = TINT[q.k]; var mm: StandardMaterial3D = spark.material.duplicate(); mm.albedo_color = Color(c.r, c.g, c.b, 0.4); s.material_override = _tint(q.k, mm)
	if q.has("key"): var l := OmniLight3D.new(); l.light_color = Color(1, 0.85, 0.5); l.omni_range = 9; l.light_energy = 2.0; l.position.y = 1.5 / it[2]; m.add_child(l)
var _tints := {}
func _tint(k: String, m: Material) -> Material:
	if not _tints.has(k): _tints[k] = m
	return _tints[k]

func _wildlife() -> void:
	var p := G.player.global_position; var wild := G.bugs.filter(func(b): return b.npc == "" and not b.quest); var w := G.world
	for b in wild: if b.global_position.distance_to(p) > 150.0 or b.nest != w.in_nest: b.queue_free()
	if wild.size() > (10 if w.in_nest else 17): return
	var ch := chapter(); var kinds: Array
	if w.in_nest:
		var rn: String = w.nest_rooms.keys().pick_random()
		if w.room(rn).distance_to(p) > 22.0: Bug.make("ant_black", spot(w.room(rn), 2.0, w.nest_rooms[rn][3] * 0.8))
		return
	var a := randf() * TAU; var r := randf_range(62.0, 115.0); var at := p + Vector3(cos(a) * r, 0, sin(a) * r)
	if absf(at.x) > 715.0 or absf(at.z) > 715.0: return
	at.y = w.ground(at.x, at.z); var wet := w.water_at(at.x, at.z) - at.y; var b := w.biome(at.x, at.z); var foes := wild.filter(func(x): return x.foe).size(); var calm: bool = SAFE.any(func(s): return w.poi(s).distance_to(at) < 60.0); var healed := has("healed")
	if wet > 0.8: kinds = ["strider", "strider", "dragonfly"]
	elif b.r > 0.5:
		kinds = ["moth", "moth", "snail"]
		if not calm and foes < (1 if healed else 2 + ch / 2): kinds = ["spider", "ant_red"] if not healed else ["spider"]
	elif b.g > 0.5:
		kinds = ["butterfly", "butterfly", "hopper", "ladybug", "dragonfly"]
		if ch >= 3 and not calm and foes < 2 and randf() < 0.5: kinds = ["wasp"]
	else:
		kinds = ["ant_black", "ant_black", "caterpillar", "hopper", "butterfly", "ladybug", "snail", "stag"]
		if ch >= 2 and not calm and foes < ch - 1 and randf() < 0.4: kinds = ["ant_red"] if ch < 4 or w.poi("nest").distance_to(at) > 200.0 else ["ant_soldier", "ant_red"]
	if w.weather.night > 0.5 and wet <= 0.8: kinds = kinds.map(func(x): return "moth" if x in ["butterfly", "dragonfly"] else x) # butterflies sleep at night
	var k: String = kinds.pick_random(); var n := 3 if k == "ant_black" else 1
	for i in n: Bug.make(k, spot(at, 0.0, 6.0) if wet <= 0.8 else at, {"gloom": Bug.KINDS[k].foe and k != "spider" and not healed})

# ------------------------------------------------------------------ saving
func save() -> void:
	if not G.main.started or G.main.fast: return
	var sd := {}; for i in sides: sd[i] = [sides[i].step, sides[i].count]
	var p := G.player.global_position
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null: G.ui.toast("Could not save the game"); return
	f.store_string(JSON.stringify({"v": 1, "inv": inv, "quest": quest, "step": main.step, "count": main.count, "sides": sd, "done": done, "taken": taken, "found": found, "pos": [p.x, p.y, p.z], "yaw": G.player.yaw, "hp": G.player.hp, "max_hp": G.player.max_hp, "healed": G.world.healed, "time": time, "built": G.world.builder.list(), "year": G.world.weather.t})); f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE + ".tmp"), ProjectSettings.globalize_path(SAVE))
static func peek() -> Dictionary: # the saved game, or {} when there is none
	if not FileAccess.file_exists(SAVE): return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE)); return d if d is Dictionary and d.has("quest") and d.has("pos") else {}
func restore(d: Dictionary) -> void:
	for i in d.inv: inv[i] = int(d.inv[i])
	quest = int(d.quest); main.def = StoryData.MAIN[quest] if quest < StoryData.MAIN.size() else {}; main.step = int(d.step); main.count = d.count; done = d.done; taken = d.taken; found = d.found; time = d.time
	for i in d.sides: var t := Track.new(); t.id = i; t.def = StoryData.SIDE[i]; t.step = int(d.sides[i][0]); t.count = d.sides[i][1]; sides[i] = t
	for b in d.get("built", []): G.world.builder.add(b[0], Vector3(b[1], b[2], b[3]), b[4])
	G.world.weather.t = d.get("year", 0.0); G.world.healed = d.healed; G.player.max_hp = d.max_hp; G.player.hp = maxf(d.hp, 20.0); G.player.yaw = d.yaw; var at := Vector3(d.pos[0], d.pos[1] + 0.5, d.pos[2]); if quest == 0 and at.distance_to(G.world.poi("wake")) > 250.0: at = G.world.poi("wake") + Vector3(0, 1, 0) # saves from version 1 could begin in the wrong place
	G.player.warp(at); G.player.free_me(); cast(); _hide_taken(); _open_sides(); G.player.equip()
