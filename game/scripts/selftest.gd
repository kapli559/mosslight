extends Node
## Developer check. "-- test" plays the whole story by itself; "-- test=<shots.json>" takes pictures.
var arg := ""
var s: Story
var p: Player
func _ready() -> void:
	if arg == "testtitle": await _title(); return
	if arg.begins_with("testkeys"): await _keys(arg.ends_with("2")); return
	s = G.story; p = G.player; G.main.fast = true; G.main.god = true; Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await G.main.start(true)
	if arg.begins_with("testwalk"): s.main.def = {}; await wait(0.5)
	if arg.begins_with("testfree"): await _free(int(arg.split("@")[1]))
	elif arg.begins_with("testpicks"): await _picks(int(arg.split("@")[1]), arg.begins_with("testpicksfar"))
	elif arg.begins_with("testwalk"): await _walks(int(arg.split("@")[1]))
	elif arg.begins_with("testfight"): await _fight(int(arg.split("@")[1]))
	elif arg == "testsave": await _save()
	elif arg == "testcrouch": await _low()
	elif arg == "testmoves": await _moves()
	elif arg == "testsmooth": await _smooth()
	elif arg == "teststart": await _begin()
	elif arg.begins_with("testclimb"): await _trees(int(arg.get_slice("@", 1)) if "@" in arg else 0, 4 if "@" in arg else 3)
	elif "=" in arg: await _pictures(JSON.parse_string(FileAccess.get_file_as_string(arg.substr(5))))
	else: await _story()
	get_tree().quit()
func wait(t := 0.15) -> void: await get_tree().create_timer(t).timeout
func go(v: Vector3) -> void: if v != Vector3.INF: p.warp(v + Vector3(0, 0.4, 0)); await wait(0.05)

func _story() -> void: # "test@6-12" plays only those quests, so parts can run side by side
	var until := StoryData.MAIN.size()
	if "@" in arg and not arg.begins_with("testside"):
		var r := arg.split("@")[1].split("-"); s.quest = int(r[0]); until = int(r[1]) + 1; s.main.def = StoryData.MAIN[s.quest]
		for i in s.quest: s._reward(StoryData.MAIN[i])
		if s.quest > 1: s.inv.dagger = 1
		if s.quest > 11: s.inv.glider = 1
		if s.quest > 23: s.inv.healed = 1; G.world.healed = 1.0
		s.inv.erase("claw") if s.quest > 14 else null; s.cast(); s._open_sides(); p.warp(G.world.poi("hollow") + Vector3(0, 1, 8)); await wait(0.5)
	var only := arg.get_slice("@", 1) if arg.begins_with("testside") else "" # one side story by itself, after the main story
	if only != "":
		for i in StoryData.MAIN.size(): s._reward(StoryData.MAIN[i])
		s.quest = StoryData.MAIN.size(); s.main.def = {}; s.inv.merge({"dagger": 1, "glider": 1, "healed": 1}, true); p.equip(); G.world.healed = 1.0; s.cast(); s._open_sides()
		for k in s.sides.keys(): if k != only: s.sides.erase(k)
		p.warp(G.world.poi("hollow") + Vector3(0, 1, 8)); await wait(0.5)
	var last := ""; var t0 := Time.get_ticks_msec(); var stuck := 0; var fails := 0
	while (s.quest < until or until == StoryData.MAIN.size() and s.sides.size()) if only == "" else s.sides.has(only):
		var t: Story.Track = s.main if s.quest < StoryData.MAIN.size() else s.sides.values()[0]; var c := s.cur(t); var id := "%s | %d %s" % [t.def.get("name", ""), t.step, c.get("t", "")]
		if id != last: print("%6d  %s" % [Time.get_ticks_msec() - t0, id]); last = id; stuck = 0
		stuck += 1
		if stuck > 40: print("STUCK at ", id, " count ", t.count, " progress ", s.progress(t), " pos ", p.global_position, " goal ", s.target(t)); fails += 1; s.next(t); continue
		if s.busy > 0 or not t.live: await wait(0.05); continue
		var goal := s.target(t)
		if goal != Vector3.INF and (goal.y < World.NEST_Y * 0.5) != G.world.in_nest: push_error("marker level")
		if G.world.in_nest and goal.distance_to(G.world.room("entry")) < 1.0 and not String(c.get("at", "")).begins_with("nest"): await go(goal); await wait(0.3); s.use(); await wait(0.5); continue
		if not G.world.in_nest and goal == G.world.poi("nest") and not (c.t == "go" and c.at == "nest"):
			await go(goal + Vector3(0, 1, 5)); await wait(0.3)
			if s.near.is_empty(): print("no way into the nest")
			s.use(); await wait(0.5); continue
		match c.t:
			"go": await go(goal)
			"talk":
				var b := s.npc(c.who)
				if b == null: print("missing ", c.who); await wait(0.2); continue
				await go(b.position + Vector3(b.radius + 2.0, 0, 0)); await wait(0.2)
				if s.near.is_empty(): print("cannot reach ", c.who, " ", p.global_position, b.position)
				s.use()
			"get":
				if goal == Vector3.INF or c.item in ["chitin", "silk"]:
					var foes := G.bugs.filter(func(b): return b.foe and not b.dead)
					if foes.is_empty(): foes = [Bug.make("ant_red", p.global_position + Vector3(5, 0, 0))]
					await go(foes[0].position); foes[0].hurt(9999, Vector3.UP); await wait(0.3)
				elif c.item == "pearl": p.global_position = goal + Vector3(0, 0.6, 1.5); p.reset_physics_interpolation(); await wait(0.3); s.use()
				else: await go(goal)
			"pick": await go(goal)
			"kill":
				var any := false
				for b in G.bugs.duplicate():
					if not is_instance_valid(b) or b.kind != c.kind or b.dead: continue
					await go(b.position + Vector3(4, 0, 0)); await wait(0.1); any = true
					if is_instance_valid(b): b.hurt(b.max_hp / 6.0 if b.k.has("boss") else b.hp + 1, Vector3.ZERO)
				if not any and not c.has("spawn"): Bug.make(c.kind, p.global_position + Vector3(8, 0, 0))
			"craft": await _need(c.item); s.craft(c.item)
			"do": await _do(c, goal)
		await wait(0.08)
	print("STORY DONE quest ", s.quest, " sides ", s.done.size(), " fails ", fails, " hp ", p.max_hp, " inv ", s.inv)
func _need(r: String) -> void: # collect what is missing for a recipe
	for i in StoryData.RECIPES[r][1]:
		var n := 0
		while s.inv.get(i, 0) < StoryData.RECIPES[r][1][i] and n < 40:
			n += 1; var v := s._source(i)
			if v == Vector3.INF or i in ["chitin", "silk"]: print("   given ", i); s.give(i)
			else: p.warp(v)
			await wait(0.25)
func _build(k: String, at: Vector3) -> void: # craft it, turn around until it fits, put it down
	if s.inv.get(k, 0) == 0: await _need(k); s.craft(k)
	print("   crafted ", k, ": ", s.inv.get(k, 0)); var b := G.world.builder
	for r: float in ([0.0, 8.0, 16.0, 26.0] if k != "boat" else [0.0, 16.0, 32.0, 48.0]):
		for i in 12:
			var a := i * TAU / 12.0
			if i == 0 or r > 0.0: p.warp(at + Vector3(cos(a) * r, 0, sin(a) * r)); await wait(0.15)
			p.yaw = a; b.begin(k); await wait(0.12)
			if b.fits: b.put(); await wait(0.2); print("   put down ", k, " at ", b.placed[-1].p.round(), " from ", p.global_position.round()); return
	b.stop(); print("   no place fits for ", k, " near ", at)
func _do(c: Dictionary, goal: Vector3) -> void:
	match c.ev:
		"cut":
			var l := G.world.cuts.near(p.global_position, 9.0); var n0: int = G.world.cuts.gone.size(); var here := p.global_position
			if l.is_empty(): p.warp(here + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))); await wait(0.3); return
			var g: Dictionary = G.world.groups[l[0][1]]; var at: Vector3 = g.at + G.world.cuts._xf(g, l[0][2]).origin; p.warp(at + Vector3(2.0, 0, 0)); p.yaw = PI * 0.5; await wait(0.1)
			for i in 5: p.cool = 0.0; p.attack(); await wait(0.5)
			print("   cut ", g.kind, ": ", G.world.cuts.gone.size() - n0, " fell")
		"place_tent": await _build("tent", G.world.poi("hollow") + Vector3(20, 0, 20))
		"place_boat": await _build("boat", G.world.poi("shore"))
		"sail":
			var b: Array = G.world.builder.placed.filter(func(q): return q.k == "boat")
			if p.boat.is_empty(): p.board(b[0])
			var a := p.global_position; p.auto = {"forward": true, "sprint": true}; p.auto.left = randf() < 0.3; await wait(2.5); p.auto = {}; print("   sailed %.0f m" % a.distance_to(p.global_position)); if s.progress(s.sides.sail) >= 350: p.unboard()
		"bounce":
			var m: Array = G.world.data.solids.filter(func(x): return x[1] == "bounce" and Vector2(x[5] - goal.x, x[13] - goal.z).length() < 40.0); var q: Array = m.pick_random(); p.warp(s.top(q[5], q[13]) + Vector3(0, 6, 0)); var hi := -99.0; var y0 := p.global_position.y
			for i in 90: await get_tree().physics_frame; hi = maxf(hi, p.global_position.y)
			print("   bounce rose to %.1f above the drop height" % (hi - y0))
		"glide":
			p.warp(G.world.poi("hilltop") + Vector3(0, 6, 0)); p.yaw = PI * 0.95; p.pitch = -0.1; p.auto.jump = true; await wait(0.5); var a := p.global_position
			for i in 1500:
				await get_tree().physics_frame
				if p.is_on_floor(): break
			p.auto.clear(); print("   glided %.0f m, dropped %.0f m" % [Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length(), a.y - p.global_position.y])
		"fly":
			await go(s.npc("dot").position + Vector3(4, 0, 0)); p.whistle(); p.auto = {"forward": true, "sprint": true, "jump": true}; await wait(3.0); print("   flying at height %.0f, speed %.0f, mounted %s" % [p.global_position.y - G.world.ground(p.global_position.x, p.global_position.z), p.velocity.length(), p.mount != null]); p.auto = {"forward": true}; await wait(9.0); p.auto.clear()
			if p.mount: p.dismount()
		_:
			await go(goal + Vector3(3, 0, 3)); await wait(0.3)
			if s.near.is_empty(): print("nothing to use for ", c.ev, " at ", goal, " me ", p.global_position)
			s.use()

func _moves() -> void: # dodging, travelling from the map, sleeping until the morning
	G.main.god = false; s.main.def = {}; p.warp(s.where("hollow") + Vector3(0, 0, 14)); await wait(1.0); var foe := Bug.make("ant_soldier", p.global_position + Vector3(0, 0, -3), {}); foe.set_process(false)
	for dir: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2.ZERO]:
		p.warp(s.where("hollow") + Vector3(0, 0, 14)); p.stam = 100.0; await wait(0.5); var a := p.global_position; var hp := p.hp; p.dodge(dir); await wait(0.15); p.hurt(10.0, foe); var safe := p.hp == hp; await wait(0.5); var v := p.global_position - a; v.y = 0.0; _check("dodge %s goes %.1f, not hurt" % [dir, v.length()], v.length() > 3.0 and v.length() < 9.0 and safe)
	var hp2 := p.hp; p.hurt(10.0, foe); _check("hurt again after the dodge", p.hp < hp2); p.stam = 5.0; p.dodge(Vector2(1, 0)); _check("too tired", p.dodge_t <= 0.0)
	foe.angry = true; s.found["shore"] = true; var at := p.global_position; await s.travel("shore"); _check("no travel in a fight", p.global_position.distance_to(at) < 3.0); foe.queue_free(); await wait(0.2)
	var miss := 0
	for n in Story.PLACES:
		s.found[n] = true; await s.travel(n); await wait(0.4); var l := Vector2(p.global_position.x - s.where(n).x, p.global_position.z - s.where(n).z).length(); var fit := p._fits(p.global_position + Vector3.UP * 0.05)
		if l > 24.0 or not fit or s.busy != 0: miss += 1; print("   travel to ", n, ": ", snappedf(l, 0.1), " away, room ", fit, " busy ", s.busy)
	_check("travel to %d places" % Story.PLACES.size(), miss == 0); var w: Weather = G.world.weather; w.t = Weather.DAY * 0.65; await wait(0.1); _check("night at 0.85 (%.2f)" % w.night, w.night > 0.9); w.morning(); await wait(0.1); _check("morning after sleep (clock %.2f)" % w.clock, w.clock > 0.03 and w.clock < 0.06 and w.night < 0.01)
	p.warp(s.where("hollow") + Vector3(0, 0, 14)); p.yaw = 0.0; await wait(0.5); p.stam = 100.0; p.auto = {"back": true}; await wait(0.7); p.auto = {"forward": true, "sprint": true}; await wait(0.9); var v0 := Vector2(p.velocity.x, p.velocity.z).length(); p.auto["down"] = true; await wait(0.2); var v1 := Vector2(p.velocity.x, p.velocity.z).length(); await wait(1.4); var v2 := Vector2(p.velocity.x, p.velocity.z).length(); p.auto = {}; _check("slide: running %.1f, sliding %.1f, then crouched %.1f" % [v0, v1, v2], v1 > 9.0 and v2 < 5.0); await wait(0.5); _check("stands up again", not p.crouch)
	_check("map dots need fibre first", (func(): s.main.def = {"steps": [{"t": "get", "item": "fiber", "n": 3}]}; s.main.step = 0; return s.wanted() == ["fiber"]).call())
var marks: Array = []
var last := 0
func _process(_d: float) -> void:
	var n := Time.get_ticks_usec()
	if arg == "testsmooth" and last > 0: marks.append([(n - last) / 1000.0, p.global_position.round(), G.bugs.size(), s.picks.filter(func(q): return q.n != null).size(), roundf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)])
	last = n
func _smooth() -> void: # runs along the trails in real time and looks for frames that take too long
	await wait(3.0)
	for r in [["wake", "hollow"], ["hollow", "shop"], ["moth", "gate"]]:
		p.warp(s.where(r[0])); await wait(1.5); marks.clear(); var to := s.where(r[1]); var t := 0.0; p.auto = {"forward": true, "sprint": true, "jump": false}
		while t < 13.0: var v := to - p.global_position; p.yaw = lerp_angle(p.yaw, atan2(-v.x, -v.z), 0.1); await get_tree().process_frame; t += get_process_delta_time(); p.stam = 100.0
		var ms := marks.map(func(m): return m[0]); ms.sort(); print("SMOOTH %s %s: frames %d, middle %.1f ms, 99%% under %.1f, worst %.1f, over 33 ms: %d" % [r[0], r[1], ms.size(), ms[ms.size() / 2], ms[int(ms.size() * 0.99)], ms[-1], ms.filter(func(m): return m > 33.0).size()])
		for i in range(1, marks.size()): if marks[i][0] > 28.0: print("   slow ", snappedf(marks[i][0], 0.1), " at ", marks[i][1], " bugs ", marks[i - 1][2], ">", marks[i][2], " picks ", marks[i - 1][3], ">", marks[i][3], " physics ", marks[i][4])
		p.auto = {}
func _begin() -> void: # the first steps of a new game: does W get you anywhere, in every direction?
	s.main.def = {}; s.sides.clear(); var y0 := deg_to_rad(-55); var spot := G.world.poi("wake") + Vector3(0, 1, 0)
	for i in 12:
		p.warp(spot); p.yaw = y0 + i * TAU / 12.0; await wait(0.4); var a := p.global_position; var log_ := ""; p.auto = {"forward": true}; var by := {}
		for k in 8:
			await wait(0.5); log_ += " %.1f" % Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length()
			for c in p.get_slide_collision_count(): var o: Object = p.get_slide_collision(c).get_collider(); if o and p.get_slide_collision(c).get_normal().y < 0.6: by[o.get_meta("kind", "ground")] = 1
		p.auto = {}; print("START %+4d deg:%s  %s" % [i * 30, log_, by.keys()])

func _trees(part: int, parts: int) -> void: # walk up to trees from a free side, hold jump, see how high you get
	s.main.def = {}; s.sides.clear(); var n := 0; var ok := 0; var all := 0; var pic := DisplayServer.get_name() != "headless"; var out := ProjectSettings.globalize_path("res://").path_join("../logs/s/climb_%d.png")
	for q in G.world.data.solids:
		if not String(q[0]).begins_with("trunk"): continue
		n += 1
		if n % 12 != 1 or (n / 12) % parts != part: continue
		var c := Vector3(q[5], 0, q[13]); var best := {}; var f := Vector3.ZERO
		p.warp(c + Vector3(75, G.world.ground(c.x + 75, c.z) + 2.0, 0)); await wait(0.3)
		for k in 16:
			var g := Vector3(cos(k * 0.4), 0, sin(k * 0.4)); var from := c + g * 75.0; from.y = maxf(G.world.ground(from.x, from.z), G.world.water_at(from.x, from.z))
			for r in range(74, 24, -2): var e := c + g * r; from.y = maxf(from.y, maxf(G.world.ground(e.x, e.z), G.world.water_at(e.x, e.z)))
			from.y += 2.0; var h := p._ray(from, Vector3(c.x, from.y, c.z))
			if h and h.collider.get_meta("kind", "") == q[0] and h.normal.y < 0.45 and h.position.distance_to(from) > 4.0: best = h; f = Vector3(h.normal.x, 0, h.normal.z).normalized(); break
		if best.is_empty(): print("  tree %d no free side" % n); continue
		all += 1; var spot: Vector3 = best.position + f * 3.0; spot.y = maxf(G.world.ground(spot.x, spot.z), G.world.water_at(spot.x, spot.z)) + 0.2
		p.warp(spot); p.yaw = atan2(f.x, f.z); p.pitch = 0.3; await wait(0.3); var y0 := p.global_position.y; p.auto = {"forward": true, "jump": true}; var log_ := ""
		for k in 120: if p.climb == Vector3.ZERO: await get_tree().physics_frame
		var got := p.climb != Vector3.ZERO; p.auto.erase("jump"); var held := 0.0
		for k in 40:
			await wait(0.1); held += 0.1 if p.climb != Vector3.ZERO else 0.0
			if k % 10 == 0: log_ += " | y%+.1f v%.1f %s%s" % [p.global_position.y - y0, p.velocity.length(), "climb n.y %.2f" % p.climb.y if p.climb != Vector3.ZERO else "walk", " vault" if p.vault else ""]
		var up := p.global_position.y - y0; if up > 8.0: ok += 1
		print("  tree %d %s grabbed %s held %.1f of 4.0 s, up %.0f%s" % [n, q[0], got, held, up, log_])
		if pic: await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.resize(640, 360); im.save_png(out % (n / 12))
		p.auto = {}
	print("CLIMB part %d: %d of %d trees" % [part, ok, all])

func _pictures(list: Array) -> void:
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); await wait(0.5)
	for q in list:
		for i in q.get("inv", {}): s.inv[i] = int(q.inv[i])
		if q.has("quest"): s.quest = int(q.quest); s.main.def = StoryData.MAIN[s.quest]; s.main.step = int(q.get("step", 0)); s.main.live = q.get("live", true); s.cast(); s._open_sides()
		G.main.fast = not q.get("talk", false); G.world.weather.fixed = q.get("clock", 0.2)
		if q.has("healed"): G.world.healed = q.healed
		G.ui.cfg.season = int(q.get("season", 1)); G.ui.cfg.rain = 2 if q.has("rain") else 1; G.world.weather.rain = q.get("rain", 0.0); G.world.weather.wet = q.get("rain", 0.0)
		if q.has("depth"): q.up = -1.0
		var v := Vector3(q.p[0], 0, q.p[1]) if q.has("p") else p.global_position
		if q.has("poi"): v = s.where(q.poi) + Vector3(q.get("off", [0, 0])[0], 0, q.get("off", [0, 0])[1])
		if v.y < World.NEST_Y * 0.5: v = G.world._nest_floor(v)
		p.warp(v); p.yaw = deg_to_rad(q.get("yaw", 0)); p.pitch = deg_to_rad(q.get("pitch", 0)); p.held = int(q.get("held", 1)); p.lamp_on = q.get("lamp", false); p.equip(); G.world.gloom = G.world.biome(v.x, v.z).r; var spawned: Array[Bug] = []
		if q.has("up"): p.global_position.y += q.up; p.reset_physics_interpolation()
		if q.has("depth"): p.global_position.y = q.depth; p.reset_physics_interpolation()
		for b in q.get("bugs", []): var f := Vector3(-sin(p.yaw), 0, -cos(p.yaw)); var r := Vector3(cos(p.yaw), 0, -sin(p.yaw)); var x := Bug.make(b[0], p.global_position + f * b[2] + r * b[1], {"gloom": b.size() > 3, "yaw": p.yaw + PI + 0.6}); spawned.append(x); if q.has("freeze"): x._place(1.0, 0.0); x.set_process(false)
		if p.boat: p.unboard(); p.warp(v)
		if q.has("build"): G.world.builder.begin(q.build)
		if q.has("cut"): # stand in front of the nearest plant of this kind
			await wait(0.6); var h: Array = G.world.cuts.near(p.global_position, 9.0, {q.cut: 1}); var tries := 0
			while h.is_empty() and tries < 300: tries += 1; p.warp(v + Vector3(randf_range(-60, 60), 0, randf_range(-60, 60))); h = G.world.cuts.near(p.global_position, 9.0, {q.cut: 1})
			if h.is_empty(): print("no ", q.cut, " here")
			else: var g: Dictionary = G.world.groups[h[0][1]]; var at: Vector3 = g.at + G.world.cuts._xf(g, h[0][2]).origin; p.warp(at + Vector3(2.6, 0, 1.0)); p.yaw = atan2(2.6, 1.0)
		if q.has("auto"): p.auto = q.auto
		if q.has("find"): # look at the nearest pickup of this kind from 6 away
			await wait(0.6); var f: Vector3 = G.story._source(q.find); p.warp(f + Vector3(4.2, 0, 4.2)); p.yaw = PI / 4.0; print("found at ", f)
		if q.has("ride"): p.whistle()
		for k in q.get("keys", []): p.auto[k] = true
		if q.has("say"): s.say(q.say)
		if q.has("open"): G.ui.journal(q.open)
		if q.has("menu"): G.ui.call(q.menu)
		if q.has("full"): get_window().mode = Window.MODE_FULLSCREEN; await wait(1.5)
		if q.has("title"): G.main.touring = true; G.main.started = false; p.set_process(false); G.main.cam.make_current(); G.main.view_t = q.title; G.ui.title()
		if q.has("look"): var l: Vector3 = (s.npc(q.look).center() if s.npcs.has(q.look) else s.where(q.look) + Vector3(0, q.get("lift", 2.0), 0)) - p.global_position - Vector3(0, 1.6, 0); p.yaw = atan2(-l.x, -l.z); p.pitch = atan2(l.y, Vector2(l.x, l.z).length())
		await get_tree().create_timer(q.get("wait", 1.5), true, false, true).timeout
		if q.has("attack") and not q.has("burst"): p.cool = 0; p.attack(); await wait(q.attack)
		if q.has("burst"): # many small pictures of one movement, in slow motion
			if q.has("combo"): p.hands.combo = int(q.combo) + 2; p.cool = 0; p.attack()
			if q.has("call"): p.hands.call(q.call)
			if q.has("sail"): G.world.builder.add("boat", Vector3(p.global_position.x, G.world.water_at(p.global_position.x, p.global_position.z), p.global_position.z), p.yaw); p.board(G.world.builder.placed[-1]); await wait(1.2)
			Engine.time_scale = q.get("slow", 0.2)
			for i in int(q.burst[0]):
				await get_tree().create_timer(q.burst[1], true, false, false).timeout; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.resize(640, 360, Image.INTERPOLATE_BILINEAR); im.save_png(String(q.out).replace(".png", "_%d.png" % i))
			Engine.time_scale = 1.0
		if q.has("watch"): await _watch(q.watch, q.out)
		if q.has("bench"): await _bench(vp, q.bench)
		if q.has("kinds"): await _kinds(vp, q.kinds)
		print(q.name, " gpu ms ", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(vp), 0.1), " cpu ms ", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), " fps ", Engine.get_frames_per_second(), " bugs ", G.bugs.size(), " at ", p.global_position.round()); get_viewport().get_texture().get_image().save_png(q.out)
		for b in spawned: if is_instance_valid(b): b.queue_free()
		p.auto.clear(); if p.mount: p.dismount()
		if p.boat: p.unboard()
		G.world.builder.stop()
		if G.ui.panel: G.ui.close()

# ------------------------------------------------------------------ can you really walk there?
func _walks(n: int) -> void: # along every trail, there and back
	if n == 9: await _nest_walk(); return
	var w: Array = G.world.data.trails[n]
	for back in 2:
		var bad := []; var t := 0.0; p.warp(Vector3(w[0][0], 0, w[0][1]))
		for q in w:
			var g := Vector3(q[0], 0, q[1]); g.y = maxf(G.world.ground(g.x, g.z), G.world.water_at(g.x, g.z)); var k := await _walk(g, 5.0, 12.0, 14.0)
			if k > 900: bad.append([p.global_position.round(), g.round()]); p.warp(g + Vector3(0, 1, 0))
			else: t += k
		print("trail %d %s: %d points in %.0f s, blocked %d %s" % [n, "back" if back else "there", w.size(), t, bad.size(), bad.slice(0, 4)]); w = w.duplicate(); w.reverse()
	if n == 0: await _climb()
	if n == 1: await _lilies()
	if n == 7: await _silk()
func _walk(g: Vector3, r: float, dy := 4.0, limit := 60.0) -> float:
	var t := 0.0; var last := p.global_position; var side := 0.0; var chk := 0.0; var way := 1.0; var stuck := 0.0; var d := 1.0 / 60.0;
	while t < limit:
		var to := g - p.global_position
		if Vector2(to.x, to.z).length() < r and absf(to.y) < dy: p.auto.clear(); return t
		p.yaw = atan2(-to.x, -to.z) + (way * 1.1 if side > 0.0 else 0.0); p.auto = {"forward": true, "sprint": true, "jump": fmod(t, 1.4) < 0.1}; side -= d; chk += d; t += d
		if chk > 1.0: chk = 0.0; if p.global_position.distance_to(last) < 3.0: stuck += 1.0; side = randf_range(0.8, 1.5 + stuck); way = [-1.0, 1.0].pick_random() * randf_range(0.9, 1.8)
		if chk == 0.0: last = p.global_position
		await get_tree().physics_frame
	p.auto.clear(); return 999.0
func _climb() -> void: # bounce up the caps to the stump in the grove
	var best := -99.0; var top_y := s.top(-400, 290).y; var caps: Array = G.world.data.solids.filter(func(x): return x[1] == "bounce" and Vector2(x[5] + 400.0, x[13] - 305.0).length() < 45.0).map(func(x): return s.top(x[5], x[13])); caps.sort_custom(func(a, b): return a.y < b.y); print("caps ", caps.map(func(c): return c.round()), " stump top ", top_y)
	for k in caps.size():
		p.warp(caps[k] + Vector3(0, 5, 0)); p.auto = {"jump": true}; var hi := 0.0
		for i in 60 * 12: await get_tree().physics_frame; var to: Vector3 = caps[k] - p.global_position; p.yaw = atan2(-to.x, -to.z); p.auto = {"jump": true, "forward": Vector2(to.x, to.z).length() > 1.5}; hi = maxf(hi, p.global_position.y - caps[k].y)
		best = maxf(best, hi + caps[k].y); print("  cap %d bounces %.0f high" % [k, hi])
	print("highest reached ", best, " needed ", top_y); p.auto.clear()
func _lilies() -> void:
	p.warp(Vector3(92, 40, 380)); await wait(2.0); print("on a pad: ", p.global_position.round(), " water ", G.world.water_at(92, 380), " swimming ", p.swimming)
	for v in StoryData.MAIN[7].steps[0].at: var t := await _walk(Vector3(v[0], G.world.water_at(v[0], v[1]), v[1]), 3.0); print("  pollen ", v, " ok %.0f" % t if t < 999 else " NOT REACHED %s" % p.global_position)
	var t2 := await _walk(G.world.poi("island"), 5.0); print("  island ", t2)
func _silk() -> void:
	s.inv.silkline = 1; var g := s.top(-610, -650); print("heart stump top ", g)
	for a in [Vector3(-575, 0, -600), Vector3(-640, 0, -600)]:
		p.warp(a); await wait(0.6); var to := Vector3(-610, g.y - 1.5, -650) - p.cam.global_position; p.yaw = atan2(-to.x, -to.z); p.pitch = atan2(to.y, Vector2(to.x, to.z).length()); await wait(0.3); p.throw_hook(); print("  hook ", p.hook.round()); await wait(4.0); print("  ended at ", p.global_position.round())
func _ms(vp: RID, frames := 40) -> float:
	var n := 0.0
	for i in frames:
		await get_tree().process_frame
		if i >= 10: n += RenderingServer.viewport_get_measured_render_time_gpu(vp) / (frames - 10.0)
	return n
func _kinds(vp: RID, pick := []) -> void: # what every plant costs in the picture and in the shadows, found by hiding it
	var rec: Array = G.world.data.scatter; var base := await _ms(vp); var l := []; var ks := {}; var P := func(): return snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, 0.01)
	print("  base %.1f  Mtris %s  draws %d" % [base, P.call(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	for r in rec: ks[r[0]] = 1
	var full: float = P.call()
	for k in ks:
		var own := []; var lit := []
		for i in rec.size():
			if rec[i][0] == k: own.append(G.world.rids[i * 2]); if rec[i][9]: lit.append(G.world.rids[i * 2])
		if pick and not k in pick or not pick and own.size() < 40: continue
		for r in lit: RenderingServer.instance_geometry_set_cast_shadows_setting(r, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		var ts := base - await _ms(vp, 22) if lit else 0.0; var sh: float = full - P.call()
		for r in own: RenderingServer.instance_set_visible(r, false)
		var t := base - await _ms(vp, 22); l.append([snappedf(t, 0.1), k, "of it shadow %.1f" % ts, "Mtris %.2f" % (full - P.call()), "shadow %.2f" % sh])
		for r in own: RenderingServer.instance_set_visible(r, true)
		for r in lit: RenderingServer.instance_geometry_set_cast_shadows_setting(r, RenderingServer.SHADOW_CASTING_SETTING_ON)
	l.sort_custom(func(a, b): return a[0] > b[0]); for q in l.slice(0, 16): print("  ", q)
func _bench(vp: RID, pick := []) -> void:
	var w := G.world; var e := w.env; var every := func(on): for i in range(0, w.rids.size(), 2): RenderingServer.instance_set_visible(w.rids[i], on)
	print("  base %.1f" % await _ms(vp)); var ground := w.get_children().filter(func(c): return c is MeshInstance3D and c.material_override is ShaderMaterial and (c.material_override as ShaderMaterial).shader.resource_path.contains("terrain"))
	var data_flora := []; for i in w.data.scatter.size(): if w.data.scatter[i][9] and not w.data.scatter[i][0] in ["trunk", "canopy", "branchleaf", "prop"]: data_flora.append(w.rids[i * 2])
	var tests := {"crowns": func(on): for c in w.crowns: c.visible = on, "plants": every, "ground": func(on): for g in ground: g.visible = on, "ssil+ssao": func(on): e.ssil_enabled = on; e.ssao_enabled = on, "volfog": func(on): e.volumetric_fog_enabled = on, "sun shadow": func(on): w.sun.shadow_enabled = on, "shadow range": func(on): w.shadow_far = 260.0 if on else 120.0, "shadow 3072": func(on): RenderingServer.directional_shadow_atlas_set_size(4096 if on else 3072, true), "hard sun": func(on): w.sun.light_angular_distance = 0.6 if on else 0.0, "soft low": func(on): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if on else RenderingServer.SHADOW_QUALITY_SOFT_LOW), "fog shadow": func(on): w.sun.light_volumetric_fog_energy = 2.0 if on else 0.0, "patch": func(on): w.fine.visible = on, "flora cast": func(on): for i in data_flora: RenderingServer.instance_geometry_set_cast_shadows_setting(i, 1 if on else 0), "lod 2": func(on): get_viewport().mesh_lod_threshold = 1.0 if on else 2.0, "lod 4": func(on): get_viewport().mesh_lod_threshold = 1.0 if on else 4.0, "ssil": func(on): e.ssil_enabled = on, "shadow 2048": func(on): RenderingServer.directional_shadow_atlas_set_size(4096 if on else 2048, true), "ssr/sdfgi/glow": func(on): e.glow_enabled = on, "half the pixels": func(on): get_viewport().scaling_3d_scale = 1.0 if on else 0.71}
	for k in tests:
		if pick and not k in pick: continue
		tests[k].call(false); var v: float = await _ms(vp); print("  without %s %.1f" % [k, v]); tests[k].call(true)
func _nest_walk() -> void:
	await go(G.world.poi("nest") + Vector3(14, 3, 14)); var up := await _walk(G.world.poi("nest"), 3.0); print("onto the hole: ", up, " ", s.near.get("text", "nothing to press")); s.use(); await wait(1.5); print("inside: ", G.world.in_nest, " ", p.global_position.round())
	for l in World.TUNNELS + World.TUNNELS.map(func(x): return [x[1], x[0], x[2]]):
		p.warp(G.world._nest_floor(G.world.room(l[0])) + Vector3(0, 1, 0)); var t := await _walk(World.NEST_AT + l[2], 4.0, 12.0); var t2 := await _walk(G.world.room(l[1]), 5.0, 9.0); print("  nest %s -> %s  %s" % [l[0], l[1], "ok %.0f s" % (t + t2) if t + t2 < 999 else "NOT REACHED at %s" % p.global_position.round()])
	p.warp(G.world.room("entry") + Vector3(0, 1, 0))
	await wait(0.4); print("exit: ", s.near.get("text", "nothing to press")); s.use(); await wait(1.5); print("outside: ", not G.world.in_nest)
func _black() -> float: # share of pure black pixels: broken (NaN) pixels come out as exactly 0
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var d := im.get_data(); var n := 0; var c := 0
	for i in range(0, d.size() - 2, 3 * 97): c += 1; if d[i] + d[i + 1] + d[i + 2] == 0: n += 1
	return snappedf(100.0 * n / c, 0.1)
func _watch(sec: float, out: String) -> void: # looks for black (broken) areas during a live fight and keeps the worst picture
	var worst := -1.0; var line := []; var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		await get_tree().create_timer(0.2).timeout; var x := _black(); line.append(roundi(x))
		if x > worst: worst = x; get_viewport().get_texture().get_image().save_png(out.replace(".png", "_worst.png"))
	print("  black % over time ", line)

# ------------------------------------------------------------------ fights without cheats, played by a slow and clumsy bot
func _fight(n: int) -> void:
	var list := []; for i in StoryData.MAIN.size(): for j in StoryData.MAIN[i].steps.size(): if StoryData.MAIN[i].steps[j].t == "kill": list.append([i, j])
	var q: int = list[n][0]; var st: int = list[n][1]; var gear := []
	for i in q + 1: for j in StoryData.MAIN[i].steps.size(): var c: Dictionary = StoryData.MAIN[i].steps[j]; if c.t == "craft" and (i < q or j < st): s.inv[c.item] = 1; gear.append(c.item)
	for i in q: s._reward(StoryData.MAIN[i])
	s.inv.berry = 6; s.inv.dew = 3; s.inv.tonic = mini(s.inv.get("tonic", 0), 2); p.hp = p.max_hp; G.main.god = false; s.quest = q; s.main.def = StoryData.MAIN[q]; s.main.step = st; s.main.live = false; s.cast(); var at := s.where(StoryData.MAIN[q].steps[st].spawn[2])
	p.warp((G.world._nest_floor(at) if at.y < World.NEST_Y * 0.5 else at + Vector3(0, 0, 16)) + Vector3(0, 0.5, 0)); p.equip(); var t := 0.0; var lost := 0.0; var hp0 := p.hp; var deaths := 0; var drinks := 0; var most := 0.0; var react := 0.0; var guard := false; var d := 1.0 / 60.0
	while t < 240.0 and s.quest == q and s.main.step == st and deaths < 3:
		await get_tree().physics_frame; t += d; if p.hp < hp0: lost += hp0 - p.hp; most = maxf(most, hp0 - p.hp)
		hp0 = p.hp
		if p.dead: deaths += 1; print("   died after %.0f s" % t); while p.dead: await get_tree().physics_frame
		var foes := G.bugs.filter(func(b): return b.foe and not b.dead and b.npc == ""); if foes.is_empty(): p.auto.clear(); continue
		foes.sort_custom(func(a, b): return a.position.distance_squared_to(p.position) < b.position.distance_squared_to(p.position)); var b: Bug = foes[0]; var to: Vector3 = b.center() - p.cam.global_position; var l := to.length()
		p.yaw = rotate_toward(p.yaw, atan2(-to.x, -to.z), 4.5 * d); p.pitch = move_toward(p.pitch, atan2(to.y, Vector2(to.x, to.z).length()), 3.0 * d); react -= d
		if b.strike >= 0.0 and react <= 0.0: react = 0.9; guard = randf() < 0.5 # notices only half of the attacks
		p.auto = {"forward": l > b.nose() + 2.2, "back": l < b.nose() + 1.0, "block": guard and b.strike > 0.1 and b.strike < 0.6, "left": sin(t * 0.7) > 0.6}
		if l < b.nose() + 2.8 and not p.auto.block and randf() < 0.12: p.attack()
		if p.hp < p.max_hp * 0.4 and randf() < 0.02: s.heal(); drinks += 1
	print("%-13s gear %s | %s in %.0f s, lost %.0f of %.0f hp, biggest hit %.0f, healed %d times, died %d times" % [StoryData.MAIN[q].steps[st].kind, gear, "WON" if s.main.step != st or s.quest != q else "NOT WON", t, lost, p.max_hp, most, drinks, deaths])

func _save() -> void: # save, change everything, continue, compare
	if FileAccess.file_exists(Story.SAVE): print("a save exists already, not touching it"); return
	G.main.god = false; G.main.fast = false; for i in 6: s._reward(StoryData.MAIN[i])
	s.quest = 6; s.main.def = StoryData.MAIN[6]; s.main.step = 1; s.main.live = false; s.inv.dagger = 1; s.inv.berry = 7; s.cast(); s._open_sides(); p.warp(G.world.poi("shore") + Vector3(3, 1, 3)); p.yaw = 1.0; p.hp = 55.0; await wait(1.0)
	while s.busy > 0: G.ui.skip = true; await wait(0.05)
	G.world.builder.add("tent", p.global_position + Vector3(9, 0, 0), 0.7); G.world.builder.add("lamp", p.global_position + Vector3(-5, 0, 0), 0.0); G.world.weather.t = 1234.0
	s.save(); var a := [s.quest, s.main.step, s.inv.duplicate(), s.done.duplicate(), s.sides.keys(), roundi(p.hp), p.global_position.round()]
	var was := p.global_position.round(); p.hurt(500.0, null); print("hit: dead %s at %s" % [p.dead, was]); await wait(7.0); print("after dying: alive %s hp %.0f at %s" % [not p.dead, p.hp, p.global_position.round()])
	s.quest = 0; s.main.def = StoryData.MAIN[0]; s.main.step = 0; s.inv = {}; s.done.clear(); s.sides.clear(); p.warp(Vector3(500, 50, 500)); for q in G.world.builder.placed: q.n.queue_free(); q.body.queue_free(); s.things.erase(q.thing)
	G.world.builder.placed.clear(); s.inv = {}; G.world.weather.t = 0.0; await wait(0.5); await G.main.start(false); await wait(0.3)
	var b := [s.quest, s.main.step, s.inv.duplicate(), s.done.duplicate(), s.sides.keys(), roundi(p.hp), p.global_position.round()]; a[4].sort(); b[4].sort(); print("built again: ", G.world.builder.placed.map(func(q): return q.k), " season clock ", roundi(G.world.weather.t), " (1234)"); print("saved     ", a); print("continued ", b); print("same: ", a[0] == b[0] and a[1] == b[1] and JSON.stringify(a[2]) == JSON.stringify(b[2]) and str(a.slice(3, 6)) == str(b.slice(3, 6)) and a[6].distance_to(b[6]) < 3.0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Story.SAVE))

# ---- plays with real key presses and mouse clicks, first from "New game", then (@2) from "Continue"
var ok := 0
var bad := 0
func _check(what: String, good: bool) -> void:
	if good: ok += 1
	else: bad += 1
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
func _key(k: Key, t := 0.08) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); await wait(t if down else 0.12)
func _mouse(at: Vector2, b := MOUSE_BUTTON_LEFT) -> void:
	var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at; Input.parse_input_event(m); await wait(0.06)
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = b; e.position = at; e.global_position = at; e.pressed = down; Input.parse_input_event(e); await wait(0.08)
func _press(t: String) -> void: # click the button that shows this text
	for b: Button in G.ui.find_children("*", "Button", true, false):
		if b.text.begins_with(t) and b.is_visible_in_tree() and not b.is_queued_for_deletion(): await _mouse(get_viewport().get_screen_transform() * (b.get_global_transform_with_canvas() * (b.size / 2.0))); return
	_check("button '%s' is on screen" % t, false)
func _talk() -> void: # press E until nobody has spoken for a moment
	var quiet := 0.0
	while quiet < 0.8:
		if s.busy > 0: quiet = 0.0; await _key(KEY_E)
		else: quiet += 0.1; await wait(0.1)
func _title() -> void: # does every click on the title buttons work, also while the picture behind them changes?
	var ui := G.ui; p = G.player; s = G.story; ui.title(); await ui.fade(0.0, 0.5); var good := 0; var moved := 0
	for i in 60:
		var m0 := DisplayServer.mouse_get_position(); await _press("Settings"); await wait(0.1); var a: bool = ui.kind == "settings"
		if a: await _press("Back"); await wait(0.1)
		var b: bool = ui.kind == "title"; var m: bool = DisplayServer.mouse_get_position() != m0; good += int(a) + int(b); moved += int(m)
		if not (a and b): print("  click ", i, " missed: settings ", a, " back ", b, " real mouse moved ", m, " view ", snappedf(fmod(G.main.view_t, G.main.VIEW_TIME), 0.1)); ui.title(); await wait(0.1)
		await wait(0.02)
	print("TITLE clicks ok %d of 120, real mouse moved in %d rounds" % [good, moved]); get_tree().quit()

func _keys(again: bool) -> void:
	s = G.story; p = G.player; var ui := G.ui; var had := FileAccess.file_exists(Story.SAVE)
	if had != again: print("save file is not as expected, stopping"); get_tree().quit(); return
	var q0: int = ui.cfg.quality; ui.title(); await ui.fade(0.0, 0.5); await wait(0.3 if again else 7.0); # wait long: the title camera once dragged the hero away
	await _press("Continue" if again else "New game"); var t := 0.0
	while not (G.main.started and s.busy == 0) and t < 40.0: await _key(KEY_E); t += 0.2
	_check("game starts from the title (%.0f s)" % t, G.main.playing()); print("  quest %d step %d at %s hp %.0f" % [s.quest, s.main.step, p.global_position.round(), p.hp])
	if again:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Story.SAVE)); print("KEYS 2 ok %d fail %d" % [ok, bad]); get_tree().quit(); return
	_check("you start in the mushroom ring (%.1f away)" % p.global_position.distance_to(G.world.poi("wake")), p.global_position.distance_to(G.world.poi("wake")) < 8.0)
	print("  first second: busy ", s.busy, " fps ", Engine.get_frames_per_second(), " playing ", G.main.playing()); var f0 := Engine.get_frames_drawn(); var ph := Engine.get_physics_frames(); var t1 := Time.get_ticks_msec()
	var a := p.global_position; var y := p.yaw; await _key(KEY_W, 1.0); print("  after: busy ", s.busy, " frames ", Engine.get_frames_drawn() - f0, " physics ", Engine.get_physics_frames() - ph, " in ", Time.get_ticks_msec() - t1, " ms, speed ", p.velocity, " near ", s.near.get("text", "")); var walk := a.distance_to(p.global_position); _check("W walks (%.1f)" % walk, walk > 2.0); await _talk()
	y = p.yaw; var m := InputEventMouseMotion.new(); m.relative = Vector2(300, 0); Input.parse_input_event(m); await wait(0.1); _check("mouse turns the view", absf(p.yaw - y) > 0.1)
	a = p.global_position; await _key(KEY_SPACE, 0.2); _check("Space jumps (%.1f)" % (p.global_position.y - a.y), p.global_position.y - a.y > 0.3); await wait(1.0)
	await _key(KEY_TAB); _check("Tab opens the journal", ui.kind == "journal"); await _press("Craft"); _check("journal tab changes", ui.tab == "Craft"); await _key(KEY_TAB); _check("Tab closes it", ui.panel == null)
	await _key(KEY_M); _check("M opens the map", ui.kind == "journal" and ui.tab == "Map"); await _key(KEY_ESCAPE); _check("Esc closes it", ui.panel == null)
	await _key(KEY_M); var mp: Control = ui.find_children("*", "Control", true, false).filter(func(c): return c.custom_minimum_size == Vector2(1300, 750) and not c.is_queued_for_deletion())[0]; var wk := G.world.poi("wake"); await wait(0.2)
	await _mouse(get_viewport().get_screen_transform() * (mp.get_global_transform_with_canvas() * (Vector2(275, 0) + Vector2(wk.x + 768.0, wk.z + 768.0) / 1536.0 * 750.0))); await wait(0.2); _check("click on the map starts the journey (hover '%s')" % ui.hover, ui.panel == null and s.busy > 0); await wait(3.0); _check("arrived near the ring (%.1f), free to move" % p.global_position.distance_to(wk), p.global_position.distance_to(wk) < 16.0 and G.main.playing())
	a = p.global_position; await _key(KEY_Q); await wait(0.5); _check("Q dodges (%.1f)" % a.distance_to(p.global_position), a.distance_to(p.global_position) > 2.5)
	await _key(KEY_ESCAPE); _check("Esc pauses", ui.kind == "pause" and get_tree().paused); await _press("Settings"); _check("settings open", ui.kind == "settings"); await _press("Graphics"); _check("graphics changes", ui.cfg.quality != q0); ui.cfg.quality = q0; await _press("Season"); _check("season changes", ui.cfg.season == 1); ui.cfg.season = 0; await _press("Rain"); _check("rain changes", ui.cfg.rain == 1); ui.cfg.rain = 0; ui.apply()
	await _press("Back"); await _press("Resume"); _check("resume", ui.panel == null and not get_tree().paused)
	a = p.global_position; await _key(KEY_ESCAPE); await _press("I am stuck"); await wait(0.3); _check("I am stuck puts you somewhere free, close by (%.1f)" % a.distance_to(p.global_position), ui.panel == null and p._fits(p.global_position + Vector3.UP * 0.05) and a.distance_to(p.global_position) < 15.0)
	_key(KEY_CTRL, 0.7); await wait(0.4); _check("Ctrl crouches (floor %s, busy %d, swims %s, climbs %s)" % [p.is_on_floor(), s.busy, p.swimming, p.climb], p.crouch); await wait(0.8); _check("let go and you stand", not p.crouch)
	s.inv["tent"] = 1; await _key(KEY_B); _check("B shows the tent", G.world.builder.holding == "tent"); await _key(KEY_B); _check("B again puts it away", G.world.builder.holding == ""); s.inv.erase("tent")
	t = 0.0; var q := s.quest; var st: int = s.main.step # walk to the first goal by hand and talk
	while (s.quest == q and s.main.step < st + 2) and t < 65.0:
		var g: Vector3 = s.target(s.main); var d := g - p.global_position; p.yaw = atan2(-d.x, -d.z); await _key(KEY_W, 0.3); await _key(KEY_E); await _key(KEY_SPACE); t += 0.7
	_check("story moves on with real keys (quest %d step %d, %.0f s)" % [s.quest, s.main.step, t], s.quest > q or s.main.step > st)
	while s.busy > 0 and t < 80.0: await _key(KEY_E); t += 0.2
	await _key(KEY_ESCAPE); print("  leaving at quest %d step %d %s" % [s.quest, s.main.step, p.global_position.round()]); print("KEYS 1 ok %d fail %d" % [ok, bad]); await _press("Save and quit"); await wait(1.0); print("  FAIL did not quit")

func _low() -> void: # a floor in the sky with a wall that leaves a gap of 1.3 at the bottom
	s.main.def = {}; s.sides.clear(); var at := Vector3(0, 220, 0)
	for b in [[Vector3(60, 1, 60), Vector3(0, -0.5, 0)], [Vector3(60, 12, 6), Vector3(0, 7.3, -10)]]:
		var o := StaticBody3D.new(); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = b[0]; c.shape = x; o.add_child(c); o.position = at + b[1]; G.world.add_child(o)
	await wait(0.3); p.warp(at + Vector3(0, 0.1, 0)); p.yaw = 0.0; await wait(0.3)
	p.auto = {"forward": true}; await wait(2.0); _check("standing: the wall stops you (z %.1f)" % p.global_position.z, p.global_position.z > -7.2 and not p.crouch)
	p.auto = {"forward": true, "down": true, "sprint": true}; await wait(0.7); _check("crouching: under the wall, slower (speed %.1f, eyes %.2f)" % [p.velocity.length(), p.cam.global_position.y - p.global_position.y], p.crouch and p.global_position.z < -7.5 and p.velocity.length() < Player.WALK * 0.6 and p.cam.global_position.y - p.global_position.y < 1.0)
	p.auto = {}; await wait(0.5); _check("Ctrl let go under the wall: you stay down", p.crouch)
	p.auto = {"jump": true}; await wait(0.5); p.auto = {}; await wait(0.4); _check("jumping under the wall does not push you into it (y %.2f)" % (p.global_position.y - at.y), p.crouch and absf(p.global_position.y - at.y) < 0.3)
	p.auto = {"forward": true}; await wait(2.5); _check("out on the other side you stand up (z %.1f, eyes %.2f)" % [p.global_position.z, p.cam.global_position.y - p.global_position.y], not p.crouch and p.global_position.z < -14.0 and p.cam.global_position.y - p.global_position.y > 1.4); p.auto = {}
	print("CROUCH ok %d fail %d" % [ok, bad])

func _picks(part: int, far: bool) -> void: # can you really take every pickup? walks to it from up to 6 sides
	s.main.def = {}; s.sides.clear(); await wait(0.3); var n := 0; var bad := []; var all_ := 0; var free_ := 0; var sides_ := 3 if far else 6; var P := G.world.data.pickups as Array
	for i in P.size():
		if i % 8 != part or (Vector2(P[i][1] + 505.0, P[i][3] - 352.0).length() < 260.0) == far: continue
		n += 1; var q: Dictionary = s.picks[i]; var good := 0; var why := {}
		for side in sides_:
			var a := side * TAU / sides_ + 0.3; var x: float = q.p.x + sin(a) * 8.0; var z: float = q.p.z + cos(a) * 8.0
			p.warp(Vector3(x, G.world.ground(x, z), z)); p.stuck_t = 0.0; await wait(0.12); p.free_me(); q.t = 0.0; p.auto = {"forward": true}
			for k in 28:
				p.yaw = atan2(p.global_position.x - q.p.x, p.global_position.z - q.p.z); await wait(0.1)
				if q.t > 0.0 or q.get("pull", false): break
			p.auto = {}
			if q.t > 0.0 or q.get("pull", false): good += 1; await wait(0.3); q.pull = false; q.t = 0.0; continue
			for c in p.get_slide_collision_count(): var o := p.get_slide_collision(c).get_collider(); if o and o.has_meta("kind"): why[o.get_meta("kind")] = 1
		all_ += sides_; free_ += good
		if good < (2 if far else 4): bad.append("%d sides  %s %.1f %.1f %.1f by %s" % [good, P[i][0], q.p.x, q.p.y, q.p.z, why.keys()])
	for b in bad: print("  blocked ", b)
	print("PICKS part %d: %d tried, %d hard to reach, sides that work %d of %d" % [part, n, bad.size(), free_, all_])

func _free(part: int) -> void: # holds only W from random places: how often does something stop you?
	s.main.def = {}; s.sides.clear(); await wait(0.3); var r := RandomNumberGenerator.new(); r.seed = 100 + part; var n := 0; var slow_n := 0; var stuck := 0; var inside := 0; var why := {}
	while n < 40:
		var x := r.randf_range(-640, 640); var z := r.randf_range(-640, 640)
		if G.world.water_at(x, z) > -900.0 or G.world.normal(x, z).y < 0.86: continue
		n += 1; p.warp(Vector3(x, G.world.ground(x, z), z)); p.yaw = r.randf() * TAU; await wait(0.3); var a := p.global_position; p.auto = {"forward": true}; await wait(4.0); p.auto = {}
		var go_ := Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length(); if go_ < 3.0: stuck += 1
		if go_ < 18.0:
			slow_n += 1
			for i in p.get_slide_collision_count(): var o := p.get_slide_collision(i).get_collider(); var k: String = o.get_meta("kind", "ground") if o else "?"; why[k] = why.get(k, 0) + 1
	print("FREE part %d: %d walks, held up %d, stuck %d, by %s" % [part, n, slow_n, stuck, why])
