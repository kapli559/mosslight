class_name UI extends CanvasLayer
## Everything drawn on the glass: minimap, quest text, talking, journal, menus.

const GOLD := Color(0.95, 0.8, 0.48)
const INK := Color(0.97, 0.96, 0.91)
const DIM := Color(0.97, 0.96, 0.91, 0.6)
const RED := Color(0.86, 0.24, 0.18)
const KEYS := [["W A S D", "Walk"], ["Shift", "Run"], ["Space", "Jump. Hold it to bounce higher"], ["Hold Space in the air", "Glide with the dandelion"], ["E", "Talk, take, open"], ["Left mouse", "Attack. Also cuts plants"], ["Jump at a tree", "Climb. W up, S down, Space to let go"], ["Ctrl", "Crouch: bugs notice you late. While running: slide. In water: dive"], ["B", "Build your tent, boat or lamp"], ["Right mouse", "Block. Just in time = perfect block"], ["1 / 2", "Blade / slingshot"], ["Q", "Dodge. Nothing can hit you for a moment"], ["H", "Drink dew or tonic to heal"], ["F", "Lantern"], ["R", "Call Dot the ladybug, or land"], ["G", "Silk line"], ["Tab", "Journal: quests, craft, bag"], ["M", "Map. Click a place you found to travel there"], ["Esc", "Pause"]]
const QUALITY := ["Low", "Medium", "High", "Ultra"]
const MAP_R := 118.0
const MAP_M := 130.0

var serif := _sys(["Palatino Linotype", "Book Antiqua", "Georgia"], 400)
var serif_b := _sys(["Palatino Linotype", "Book Antiqua", "Georgia"], 700)
var sans := _sys(["Segoe UI", "Arial"], 400)
var sans_b := _sys(["Segoe UI Semibold", "Segoe UI", "Arial"], 600)
var hud := Control.new()
var mini_map := ColorRect.new()
var fx := ColorRect.new()
var black := ColorRect.new()
var black_l: Label
var bar: ColorRect
var talk_box: PanelContainer
var talk_name: Label
var talk_text: Label
var panel: Control
var kind := ""
var tab := "Quests"
var skip := false
var answer := -1
var pulse := 0.0
var feed: Array[Dictionary] = []
var note := ""
var hit_t := 0.0                 # you just hit something
var hit_dead := false
var hover := ""                  # the place under the mouse on the big map
var note_t := 0.0
var bans: Array[Dictionary] = []
var icons := {}
var cfg := {"quality": 2, "sens": 1.0, "fov": 78.0, "sound": 0.85, "music": 0.6, "full": true, "season": 0, "rain": 0, "clock": 0}
var shade := GradientTexture2D.new()    # soft dark patch behind the quest text

static func _sys(names: Array, w: int) -> SystemFont: var f := SystemFont.new(); f.font_names = PackedStringArray(names); f.font_weight = w; f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY; return f
static func _box(c: Color, pad := 0.0, line := Color.TRANSPARENT, radius := 3) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_content_margin_all(pad); s.set_corner_radius_all(radius); s.border_color = line; s.set_border_width_all(1 if line.a > 0.0 else 0); return s

func _ready() -> void:
	var sg := Gradient.new(); sg.set_color(0, Color(0, 0, 0, 0.62)); sg.set_color(1, Color(0, 0, 0, 0)); shade.gradient = sg; shade.fill = GradientTexture2D.FILL_RADIAL; shade.fill_from = Vector2(1.0, 0.1); shade.fill_to = Vector2(0.1, 0.1); shade.width = 256; shade.height = 256
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS; var th := Theme.new(); th.default_font = sans; th.default_font_size = 23
	for s in ["normal", "hover", "pressed", "disabled", "focus"]: th.set_stylebox(s, "Button", _box(Color(1, 1, 1, {"normal": 0.0, "hover": 0.1, "pressed": 0.18, "disabled": 0.0, "focus": 0.0}[s]), 10, GOLD if s == "focus" else Color.TRANSPARENT))
	th.set_color("font_color", "Button", INK); th.set_color("font_hover_color", "Button", GOLD); th.set_color("font_focus_color", "Button", GOLD); th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.28)); th.set_color("font_color", "Label", INK)
	th.set_stylebox("slider", "HSlider", _box(Color(1, 1, 1, 0.16), 3)); th.set_stylebox("grabber_area", "HSlider", _box(GOLD, 3)); th.set_stylebox("grabber_area_highlight", "HSlider", _box(GOLD, 3)); th.set_stylebox("panel", "PanelContainer", _box(Color(0.02, 0.028, 0.022, 0.8), 26, Color(0.95, 0.8, 0.48, 0.2)))
	child_entered_tree.connect(func(n): if n is Control: n.theme = th) # a CanvasLayer does not hand the window theme down
	fx.material = _shader("shader_type canvas_item; uniform float hurt; uniform float low; uniform float wet; uniform sampler2D scr : hint_screen_texture, filter_linear; void fragment(){ vec2 p = UV * 2.0 - 1.0; float r = dot(p, p); vec2 uv = SCREEN_UV; if (wet > 0.01) uv += vec2(sin(UV.y * 24.0 + TIME * 2.0), cos(UV.x * 20.0 + TIME * 1.7)) * 0.003 * wet; vec3 c = texture(scr, uv).rgb; c.r = mix(c.r, texture(scr, uv - p * 0.0011 * r).r, 0.8); c.b = mix(c.b, texture(scr, uv + p * 0.0011 * r).b, 0.8); c *= 1.0 - 0.3 * smoothstep(0.45, 2.0, r); c = mix(c, vec3(0.5, 0.02, 0.0), clamp((hurt * 0.75 + low * (0.45 + 0.15 * sin(TIME * 5.0))) * smoothstep(0.25, 1.9, r), 0.0, 0.85)); c = mix(c, c * vec3(0.55, 0.85, 0.95), wet); COLOR = vec4(c, 1.0); }")
	mini_map.material = _shader("shader_type canvas_item; uniform sampler2D map : filter_linear_mipmap, repeat_disable; uniform vec2 at; uniform float ang; uniform float zoom; uniform float nest; void fragment(){ vec2 p = UV * 2.0 - 1.0; float r = length(p); float c = cos(ang), s = sin(ang); vec2 q = vec2(c * p.x + s * p.y, -s * p.x + c * p.y); vec3 col = texture(map, at + q * zoom).rgb; col = mix(vec3(dot(col, vec3(0.33))), col, 0.75) * 0.82; col = mix(col, vec3(0.055, 0.04, 0.03), nest); col *= 1.0 - 0.5 * smoothstep(0.55, 1.0, r); COLOR = vec4(col, (1.0 - smoothstep(0.975, 1.0, r)) * 0.94); }")
	(mini_map.material as ShaderMaterial).set_shader_parameter("map", load("res://assets/map.png"))
	for c in [fx, mini_map, hud]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c)
	for c in [fx, hud]: c.set_anchors_preset(Control.PRESET_FULL_RECT)
	mini_map.size = Vector2.ONE * MAP_R * 2; hud.draw.connect(_draw_hud)
	talk_box = PanelContainer.new(); talk_box.add_theme_stylebox_override("panel", _box(Color(0.015, 0.02, 0.016, 0.86), 30, Color(0.95, 0.8, 0.48, 0.28))); var v := VBoxContainer.new(); talk_name = _label("", 26, GOLD, serif_b); talk_text = _label("", 28, INK, serif); talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; talk_text.custom_minimum_size = Vector2(980, 84); v.add_child(talk_name); v.add_child(talk_text); var nx := _label("E  continue", 18, DIM); nx.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.add_child(nx); talk_box.add_child(v); add_child(talk_box); talk_box.visible = false
	black.color = Color.BLACK; black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(black); black_l = _label("", 34, INK, serif); black_l.set_anchors_preset(Control.PRESET_FULL_RECT); black_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; black_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; black_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; black.add_child(black_l)
	bar = ColorRect.new(); bar.color = GOLD; bar.size = Vector2(0, 2); black.add_child(bar); _load_cfg()

func _shader(code: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = code; return m
func _label(t: String, s: int, c := INK, f: Font = null) -> Label: var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", c); l.add_theme_font_override("font", f if f else sans); return l
func _button(t: String, f: Callable, s := 24) -> Button: var b := Button.new(); b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS; b.text = t; b.add_theme_font_size_override("font_size", s); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.pressed.connect(func(): G.sfx.play("click"); f.call()); b.mouse_entered.connect(func(): if not b.disabled: G.sfx.play("click", -16.0, 1.6)); return b
func view() -> Vector2: return hud.get_viewport_rect().size

# ------------------------------------------------------------------ loading and fades
func loading(f: float, t: String) -> void:
	black.color.a = 1.0; black_l.text = "MOSSLIGHT\n\n" + t; var w := view(); bar.position = Vector2(w.x / 2 - 220, w.y / 2 + 96); bar.size = Vector2(440 * f, 2); bar.visible = f < 0.99; await get_tree().process_frame; await get_tree().process_frame
func fade(to: float, secs: float, text := "", c := Color.BLACK) -> void:
	bar.visible = false
	if G.main.fast: secs = 0.02
	if to > 0.5: black.color = Color(c.r, c.g, c.b, black.color.a); black_l.text = text; black_l.add_theme_color_override("font_color", INK if c.v < 0.5 else Color(0.1, 0.14, 0.12)); black_l.modulate.a = 0.0
	var tw := create_tween().set_parallel(); tw.tween_property(black, "color:a", to, secs); tw.tween_property(black_l, "modulate:a", to, secs); await tw.finished
func credits(lines: Array) -> void:
	for l in lines + ["MOSSLIGHT\n\nA very small adventure\n\nThank you for playing"]:
		black_l.text = l; black_l.add_theme_color_override("font_color", INK if black.color.v < 0.5 else Color(0.1, 0.14, 0.12)); var tw := create_tween(); tw.tween_property(black_l, "modulate:a", 1.0, 0.02 if G.main.fast else 1.2); tw.tween_interval(0.02 if G.main.fast else 5.0); tw.tween_property(black_l, "modulate:a", 0.0, 0.02 if G.main.fast else 1.0); await tw.finished

# ------------------------------------------------------------------ messages
func toast(t: String) -> void: note = t; note_t = 3.2
func got(i: String, n: int) -> void:
	for f in feed: if f.i == i and f.t > 0.4: f.n += n; f.t = 3.0; return
	feed.append({"i": i, "n": n, "t": 3.0})
func banner(a: String, b: String, c := "") -> void: bans.append({"a": a, "b": b, "c": c, "t": 0.0})
func place(n: String) -> void: banner("", n)

func say(who: String, text: String, id: String) -> void:
	if G.main.fast: return
	talk_box.visible = true; talk_name.text = who; talk_text.text = text; talk_text.visible_characters = 0; var n := 0.0; var last := 0; skip = false; var vo: Array = {"barnaby": [0, 0.8], "rook": [0, 0.7], "warden": [1, 0.5], "sela": [1, 1.0], "dot": [2, 1.2], "gus": [3, 0.8], "thistle": [4, 0.9], "ambra": [3, 0.7], "luna": [2, 0.7], "knight": [4, 0.5], "you": [3, 1.3]}.get(id, [3, 1.0])
	while n < text.length() and not skip:
		await get_tree().process_frame
		if panel: continue
		n += get_process_delta_time() * 46.0; talk_text.visible_characters = int(n)
		if int(n) - last >= 4: last = int(n); G.sfx.play("talk%d" % vo[0], -13.0, vo[1] * randf_range(0.88, 1.14))
	talk_text.visible_characters = -1; skip = false
	while not skip: await get_tree().process_frame
	skip = false; G.sfx.play("click", -10.0)
func hush() -> void: talk_box.visible = false
func ask(q: String, opts: Array) -> int:
	if G.main.fast: return 0
	answer = -1; var v := _open("ask", 640); var l := _label(q, 30, INK, serif); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	for i in opts.size(): v.add_child(_button(opts[i], func(): answer = i, 28))
	while answer < 0: await get_tree().process_frame
	close(); return answer

# ------------------------------------------------------------------ input
func _input(e: InputEvent) -> void:
	if talk_box.visible and panel == null and (e.is_action_pressed("interact") or e.is_action_pressed("jump") or e.is_action_pressed("attack") or e.is_action_pressed("ui_accept")): skip = true; get_viewport().set_input_as_handled(); return
	if not G.main.started or kind in ["ask", "title"]: 
		if e.is_action_pressed("pause") and kind == "settings": title()
		return
	if e.is_action_pressed("pause"): (close if panel else pause).call(); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("journal") or e.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		if kind == "journal": close()
		elif panel == null and G.story.busy == 0: journal("Map" if e.is_action_pressed("map") else tab if tab != "Map" else "Quests")
	elif e.is_action_pressed("interact") and G.main.playing(): G.story.use()

func close() -> void:
	if panel: panel.queue_free()
	panel = null; kind = ""; get_tree().paused = false; if not G.main.quiet: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _open(k: String, w: float, dark := 0.45) -> VBoxContainer: # a menu on a darkened screen
	if panel: panel.queue_free()
	kind = k; panel = Control.new(); panel.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(panel); move_child(panel, black.get_index()); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; get_tree().paused = k != "title" and not (k == "settings" and not G.main.started)
	var r := ColorRect.new(); r.color = Color(0, 0.01, 0.005, dark); r.set_anchors_preset(Control.PRESET_FULL_RECT); panel.add_child(r); var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); panel.add_child(c); var b := PanelContainer.new(); b.custom_minimum_size.x = w; c.add_child(b); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); b.add_child(v); return v

# ------------------------------------------------------------------ menus
func title() -> void:
	if panel: panel.queue_free()
	kind = "title"; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; panel = Control.new(); panel.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(panel); move_child(panel, black.get_index())
	var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0, 0.015, 0.01, 0.82)); gr.set_color(1, Color(0, 0, 0, 0)); gt.gradient = gr; gt.fill_to = Vector2(0.62, 0); g.texture = gt; g.set_anchors_preset(Control.PRESET_FULL_RECT); g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; panel.add_child(g)
	var v := VBoxContainer.new(); v.position = Vector2(130, 250); v.custom_minimum_size.x = 520; v.add_theme_constant_override("separation", 6); panel.add_child(v); var big := FontVariation.new(); big.base_font = serif; big.spacing_glyph = 12
	v.add_child(_label("MOSSLIGHT", 104, INK, big)); v.add_child(_label("A very small adventure", 30, GOLD, serif)); var gap := Control.new(); gap.custom_minimum_size.y = 70; v.add_child(gap); var s := Story.peek()
	if not s.is_empty(): var q := int(s.quest); v.add_child(_button("Continue", G.main.start.bind(false), 34)); v.add_child(_label("   " + (StoryData.MAIN[q].name if q < StoryData.MAIN.size() else "The forest is yours") + "   %d h %02d min" % [int(s.time) / 3600, int(s.time) / 60 % 60], 19, DIM))
	v.add_child(_button("New game", (func(): G.main.start(true)) if s.is_empty() else _sure, 34)); v.add_child(_button("Settings", settings, 34)); v.add_child(_button("Quit", get_tree().quit, 34))
func _sure() -> void:
	var v := _open("title", 560); v.add_child(_label("Start again?", 34, GOLD, serif)); v.add_child(_label("Your saved game will be replaced.", 23)); v.add_child(_button("Yes, start a new game", G.main.start.bind(true))); v.add_child(_button("No, go back", title))
func pause() -> void:
	var v := _open("pause", 460); v.add_child(_label("Paused", 44, GOLD, serif))
	for b in [["Resume", close], ["Journal", journal.bind("Quests")], ["Controls", journal.bind("Controls")], ["Settings", settings], ["I am stuck", _unstuck], ["Save and quit", G.main.quit]]: v.add_child(_button(b[0], b[1], 28))
func _unstuck() -> void: # the way out if you ever get caught somewhere
	var p := G.player; close(); if p.mount: p.dismount()
	if p.boat: p.unboard(); return
	p.climb = Vector3.ZERO; p.vault = {}; p.stuck_t = 2.0; p.free_me()
	if p.stuck_t > 1.0: p.warp(p.safe) # no free place near you: back to your last safe spot
func _pick(v: Control, name_: String, key: String, names: Array) -> void: # a button that goes through a list
	var b := _button("", func(): pass); b.text = name_ + ": " + names[int(cfg[key])]; b.pressed.connect(func(): cfg[key] = (int(cfg[key]) + 1) % names.size(); b.text = name_ + ": " + names[int(cfg[key])]; apply()); v.add_child(b)
func settings() -> void:
	var v := _open("settings", 720); v.add_child(_label("Settings", 44, GOLD, serif)); var q := _button("", func(): pass); q.text = "Graphics: " + QUALITY[cfg.quality]; q.pressed.connect(func(): cfg.quality = (int(cfg.quality) + 1) % 4; q.text = "Graphics: " + QUALITY[cfg.quality]; apply()); v.add_child(q)
	var f := _button("", func(): pass); f.text = "Full screen: " + ("On" if cfg.full else "Off"); f.pressed.connect(func(): cfg.full = not cfg.full; f.text = "Full screen: " + ("On" if cfg.full else "Off"); apply()); v.add_child(f)
	_pick(v, "Season", "season", ["Changes by itself", "Summer", "Autumn", "Winter", "Spring"]); _pick(v, "Rain", "rain", ["Sometimes", "Never", "Always"]); _pick(v, "Time of day", "clock", ["Changes by itself", "Day", "Evening", "Night"])
	for r in [["Mouse speed", "sens", 0.2, 3.0], ["Field of view", "fov", 60.0, 105.0], ["Sound", "sound", 0.0, 1.0], ["Music", "music", 0.0, 1.0]]:
		var h := HBoxContainer.new(); var l := _label("  " + r[0], 23); l.custom_minimum_size.x = 260; h.add_child(l); var s := HSlider.new(); s.min_value = r[2]; s.max_value = r[3]; s.step = 0.01; s.value = cfg[r[1]]; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.value_changed.connect(func(x): cfg[r[1]] = x; apply()); h.add_child(s); v.add_child(h)
	v.add_child(_button("Back", func(): if G.main.started: pause() else: title(), 26))

func _load_cfg() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK: for k in cfg: cfg[k] = c.get_value("game", k, cfg[k])
	cfg.quality = clampi(int(cfg.quality), 0, 3)
func apply() -> void:
	var c := ConfigFile.new(); for k in cfg: c.set_value("game", k, cfg[k])
	if not G.main.windowed: c.save("user://settings.cfg") # tests leave the player's settings alone
	var vp := get_viewport(); var q: int = cfg.quality; var e := G.world.env
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; vp.scaling_3d_scale = [0.59, 0.72, 0.85, 1.0][q]; vp.fsr_sharpness = 0.25; vp.texture_mipmap_bias = [-0.2, -0.4, -0.6, -0.6][q]; vp.mesh_lod_threshold = [4.0, 3.0, 2.0, 1.0][q]; RenderingServer.directional_soft_shadow_filter_set_quality([1, 2, 2, 4][q])
	e.ssil_enabled = q >= 2; e.ssao_enabled = q >= 1; RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096, 8192][q], true); G.world.shadow_far = [110.0, 160.0, 210.0, 330.0][q]
	RenderingServer.environment_set_volumetric_fog_volume_size(64 if q < 2 else 96, 64 if q < 2 else 96); G.player.sens = 0.0022 * cfg.sens; G.player.fov = cfg.fov
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sound"), linear_to_db(maxf(cfg.sound, 0.0001))); AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(cfg.music, 0.0001)))
	if not G.main.windowed: get_window().mode = Window.MODE_FULLSCREEN if cfg.full else Window.MODE_MAXIMIZED

func journal(t: String) -> void:
	tab = t; var v := _open("journal", 1360, 0.62); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); v.add_child(h)
	for n in ["Quests", "Craft", "Bag", "Map", "Pages", "Controls"]: var b := _button(n, journal.bind(n), 28); b.add_theme_font_override("font", serif_b if n == t else serif); b.add_theme_color_override("font_color", GOLD if n == t else INK); h.add_child(b)
	v.add_child(HSeparator.new()); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(1300, 760); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 12); sc.add_child(l); var st := G.story
	match t:
		"Quests":
			for q in st.tracks():
				if q.def.is_empty(): continue
				var hd := HBoxContainer.new(); var nm := _label(q.def.name, 30, GOLD, serif_b); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hd.add_child(nm); hd.add_child(_button("Following" if st.follow == q.id or q.id == "main" and not st.sides.has(st.follow) else "Follow", func(): st.follow = q.id; journal("Quests"), 21)); l.add_child(hd); l.add_child(_label(("Chapter %d: %s" % [st.chapter(), StoryData.CHAPTERS[st.chapter()]]) if q.id == "main" else "Side story", 18, DIM))
				for i in q.step + 1: if i < q.def.steps.size() and q.def.steps[i].get("text", "") != "": l.add_child(_label(("      done   " if i < q.step else "      now    ") + q.def.steps[i].text, 22, DIM if i < q.step else INK))
			l.add_child(_label("Main quests finished: %d / %d      Side stories: %d / %d      Lost things: %d / 8      Pages: %d / 12" % [st.quest, StoryData.MAIN.size(), st.done.size(), StoryData.SIDE.size(), st.progress_of("lost:"), st.progress_of("page:")], 19, DIM))
		"Craft":
			for r in StoryData.RECIPES:
				var d: Array = StoryData.RECIPES[r]
				if st.chapter() < d[2]: continue
				var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 18); row.add_child(_icon(r, 74)); var c := VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.add_child(_label(d[0], 25, INK, serif_b)); c.add_child(_label(d[5], 19, DIM)); var need := HBoxContainer.new(); need.add_theme_constant_override("separation", 20)
				for i in d[1]: var have: int = st.inv.get(i, 0); need.add_child(_label("%s %d/%d" % [StoryData.ITEMS[i][0], have, d[1][i]], 19, Color(0.62, 0.9, 0.55) if have >= d[1][i] else Color(1, 0.6, 0.45)))
				c.add_child(need); row.add_child(c); var b := _button("Owned" if not d[3] in ["item", "build"] and st.has(r) else "Craft", func(): st.craft(r); journal("Craft"), 25); b.disabled = not st.can_craft(r); b.custom_minimum_size = Vector2(150, 60); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; if not b.disabled: b.add_theme_stylebox_override("normal", _box(Color(0.95, 0.8, 0.48, 0.2), 10, GOLD))
				row.add_child(b); l.add_child(row)
		"Bag":
			var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 26); g.add_theme_constant_override("v_separation", 18); l.add_child(g)
			for i in st.inv:
				if st.inv[i] <= 0 or not (StoryData.ITEMS.has(i) or StoryData.RECIPES.has(i)): continue
				var row := HBoxContainer.new(); row.custom_minimum_size.x = 400; row.add_child(_icon(i, 84)); var c := VBoxContainer.new(); c.add_child(_label("%s  x%d" % [item_name(i), st.inv[i]], 23, INK, serif_b)); var ds := _label(StoryData.ITEMS[i][1] if StoryData.ITEMS.has(i) else StoryData.RECIPES[i][5], 17, DIM); ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ds.custom_minimum_size.x = 290; c.add_child(ds); row.add_child(c); g.add_child(row)
			if g.get_child_count() == 0: l.add_child(_label("Your bag is empty. Walk over shiny things to pick them up.", 23, DIM))
		"Map": var m := Control.new(); m.custom_minimum_size = Vector2(1300, 750); m.draw.connect(_draw_map.bind(m)); m.gui_input.connect(_map_input.bind(m)); hover = ""; l.add_child(m)
		"Pages":
			var n := st.progress_of("page:")
			for i in n: var p := _label(StoryData.PAGES[i], 25, INK, serif); p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_child(p)
			l.add_child(_label("%d of 12 pages found. They glow a little." % n, 20, DIM))
		"Controls":
			for k in KEYS: var row := HBoxContainer.new(); var a := _label(k[0], 23, GOLD); a.custom_minimum_size.x = 330; row.add_child(a); row.add_child(_label(k[1], 23)); l.add_child(row)

func item_name(i: String) -> String: return "Dandelion glider" if i == "glider" else StoryData.ITEMS[i][0] if StoryData.ITEMS.has(i) else StoryData.RECIPES[i][0] if StoryData.RECIPES.has(i) else i
func _icon(i: String, s: float) -> TextureRect: var t := TextureRect.new(); t.texture = icons.get(i); t.custom_minimum_size = Vector2(s, s); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; return t
func make_icons() -> void: # photograph every item once
	if DisplayServer.get_name() == "headless": return
	var vp := SubViewport.new(); vp.size = Vector2i(160, 160); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color(0, 0, 0, 0); ev.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; ev.ambient_light_color = Color(0.8, 0.85, 0.9); ev.ambient_light_energy = 0.7; ev.tonemap_mode = Environment.TONE_MAPPER_ACES; c.environment = ev; vp.add_child(c); c.look_at_from_position(Vector3(4, 3.2, 5), Vector3.ZERO); var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, -20, 0); l.light_energy = 2.6; vp.add_child(l)
	var want := {}; for i in StoryData.ITEMS: want[i] = StoryData.MESH.get(i, i)
	want.merge({"dagger": "w_dagger", "pinsword": "w_pin", "mantis": "w_mantis", "mossblade": "w_moss", "sling": "w_sling", "lantern": "lantern", "vest": "bark", "shell": "chitin", "royal": "jelly", "silkline": "silk", "glider": "glider", "tent": "tent", "boat": "boat", "lamp": "lamp"})
	var im := StandardMaterial3D.new(); im.vertex_color_use_as_albedo = true; im.vertex_color_is_srgb = true; im.roughness = 0.45; im.cull_mode = BaseMaterial3D.CULL_DISABLED; im.rim_enabled = true; im.rim = 0.4
	for i in want:
		if not World.meshes.has(want[i]): push_error("no picture for " + i); continue
		var m := World.prop(want[i]); m.material_override = im; vp.add_child(m); var b := m.get_aabb(); m.position = -b.get_center(); c.size = b.size.length() * 0.92; await get_tree().process_frame; await RenderingServer.frame_post_draw; icons[i] = ImageTexture.create_from_image(vp.get_texture().get_image()); m.queue_free()
	vp.queue_free()

func _map_input(e: InputEvent, m: Control) -> void:
	if e is InputEventMouseMotion:
		var was := hover; hover = ""
		for n in G.story.found: if Story.PLACES.has(n): var p := G.world.poi(n); if (Vector2(275, 0) + Vector2(p.x + 768.0, p.z + 768.0) / 1536.0 * 750.0).distance_to(e.position) < 17.0: hover = n
		m.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover != "" else Control.CURSOR_ARROW
		if was != hover: m.queue_redraw(); if hover != "": G.sfx.play("click", -16.0, 1.6)
	elif hover != "" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: G.sfx.play("click"); close(); G.story.travel(hover)
func _draw_map(m: Control) -> void:
	var s := 750.0; var o := Vector2(275, 0); m.draw_texture_rect(load("res://assets/map.png"), Rect2(o, Vector2(s, s)), false, Color(0.9, 0.88, 0.82)); m.draw_rect(Rect2(o, Vector2(s, s)), Color(GOLD, 0.5), false, 1.5); var at := func(p: Vector3) -> Vector2: return o + Vector2(p.x + 768.0, p.z + 768.0) / 1536.0 * s
	for n in G.story.found: if Story.PLACES.has(n): var p: Vector2 = at.call(G.world.poi(n)); m.draw_circle(p, 8 if n == hover else 4, GOLD); _t(m, p + Vector2(0, -12 if n == hover else -9), Story.PLACES[n], 19 if n == hover else 15, GOLD if n == hover else INK, 1, serif_b)
	var pp := G.world.poi("nest") if G.world.in_nest else G.player.global_position; var g: Vector3 = G.story.goal
	if g != Vector3.INF: if g.y < World.NEST_Y * 0.5: g = G.world.poi("nest")
	if g != Vector3.INF: _gem(m, at.call(g), 10, GOLD)
	var c: Vector2 = at.call(pp); var f := Vector2(-sin(G.player.yaw), -cos(G.player.yaw)); var r := Vector2(-f.y, f.x); m.draw_colored_polygon(PackedVector2Array([c + f * 15, c - f * 9 + r * 9, c - f * 4, c - f * 9 - r * 9]), Color.WHITE); _t(m, Vector2(1060, 40), "You", 20, INK, 0); m.draw_circle(Vector2(1048, 33), 5, Color.WHITE); _t(m, Vector2(1060, 72), "Next goal", 20, INK, 0); _gem(m, Vector2(1048, 65), 7, GOLD); _t(m, Vector2(1048, 120), "%d of %d places found" % [G.story.found.size(), Story.PLACES.size()], 18, DIM, 0); _t(m, Vector2(1048, 160), "Click a gold place", 18, GOLD, 0); _t(m, Vector2(1048, 184), "to travel there", 18, GOLD, 0)

# ------------------------------------------------------------------ the HUD
func _t(c: Control, p: Vector2, s: String, size: int, col: Color, align := 0, f: Font = null) -> void: # align 0 left, 1 centre, 2 right
	if f == null: f = sans
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x; p.x -= w * align * 0.5; c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.42 * col.a)); c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
func _gem(c: Control, p: Vector2, r: float, col: Color) -> void: c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 2), p + Vector2(r + 2, 0), p + Vector2(0, r + 2), p + Vector2(-r - 2, 0)]), Color(0, 0, 0, 0.55 * col.a)); c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), col)
func _key(c: Control, p: Vector2, k: String, t: String, col := INK) -> float: # a key cap and what it does, returns its width
	var w := maxf(sans_b.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18, 32); c.draw_style_box(_box(Color(0.02, 0.03, 0.025, 0.7), 0, Color(1, 1, 1, 0.45), 5), Rect2(p + Vector2(0, -23), Vector2(w, 31))); _t(c, p + Vector2(w / 2, 0), k, 19, col, 1, sans_b); _t(c, p + Vector2(w + 10, 0), t, 21, col); return w + 34 + sans.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x

func _process(d: float) -> void:
	var on: bool = G.main.started and kind in ["", "pause"]; hud.visible = on; mini_map.visible = on; pulse = move_toward(pulse, 0.0, d * 0.8); note_t -= d; hit_t = move_toward(hit_t, 0.0, d * 3.6); var w := view()
	for i in range(feed.size() - 1, -1, -1): feed[i].t -= d; if feed[i].t <= 0.0: feed.remove_at(i)
	if bans.size() and not talk_box.visible: bans[0].t += d; if bans[0].t > (2.6 if bans[0].a == "" else 4.2): bans.pop_front()
	if talk_box.visible: talk_box.position = Vector2((w.x - talk_box.size.x) / 2, w.y - talk_box.size.y - 70)
	if G.player: var p := G.player; var m: ShaderMaterial = fx.material; m.set_shader_parameter("hurt", p.hurt_t); m.set_shader_parameter("low", smoothstep(0.35, 0.1, p.hp / p.max_hp) if G.main.started else 0.0); m.set_shader_parameter("wet", 1.0 if G.main.started and not G.world.in_nest and p.cam.global_position.y < G.world.water_at(p.cam.global_position.x, p.cam.global_position.z) - 0.05 else 0.0)
	if not on: return
	var pp := G.player.global_position; mini_map.position = Vector2(54, w.y - MAP_R * 2 - 54); var mm: ShaderMaterial = mini_map.material; mm.set_shader_parameter("at", Vector2(pp.x + 768.0, pp.z + 768.0) / 1536.0); mm.set_shader_parameter("ang", G.player.yaw); mm.set_shader_parameter("zoom", MAP_M / 1536.0); mm.set_shader_parameter("nest", 1.0 if G.world.in_nest else 0.0); hud.queue_redraw()

func _on_map(c: Vector2, p: Vector3, clamp_it := false) -> Vector2:
	var q := Vector2(p.x - G.player.global_position.x, p.z - G.player.global_position.z) / MAP_M; var a := G.player.yaw; var v := Vector2(cos(a) * q.x - sin(a) * q.y, sin(a) * q.x + cos(a) * q.y)
	if v.length() > 0.93: if not clamp_it: return Vector2.INF
	return c + v.limit_length(0.93) * MAP_R

func _draw_hud() -> void:
	if not G.main.started: return
	var w := view(); var h := hud; var p := G.player; var st := G.story; var c := Vector2(54 + MAP_R, w.y - 54 - MAP_R)
	# round map with health (left) and stamina (right) around it
	if G.world.in_nest:
		for l in World.TUNNELS: h.draw_polyline(PackedVector2Array([_on_map(c, G.world.room(l[0]), true), _on_map(c, World.NEST_AT + l[2], true), _on_map(c, G.world.room(l[1]), true)]), Color(1, 0.8, 0.5, 0.28), 6.0, true)
	if G.world.in_nest: for r in G.world.nest_rooms.values(): var v := _on_map(c, World.NEST_AT + Vector3(r[0], r[1], r[2])); if v != Vector2.INF: h.draw_arc(v, r[3] / MAP_M * MAP_R, 0, TAU, 28, Color(1, 0.8, 0.5, 0.5), 2.0, true)
	for b in G.bugs: if not b.dead and not b.ridden and (b.npc != "" or b.angry): var v := _on_map(c, b.position); if v != Vector2.INF: h.draw_circle(v, 4.5, Color(0, 0, 0, 0.5)); h.draw_circle(v, 3.4, RED if b.angry else Color(0.55, 0.9, 1.0))
	var miss: Array = st.wanted()
	if miss.size(): for q in st.picks: if q.n != null and q.k in miss: var v := _on_map(c, q.p); if v != Vector2.INF: h.draw_circle(v, 4.6, Color(0, 0, 0, 0.5)); h.draw_circle(v, 3.2, Color(0.62, 1.0, 0.5))
	if st.goal != Vector3.INF: _gem(h, _on_map(c, st.goal, true), 7, GOLD)
	if not G.world.in_nest: # sun or moon over the map
		var o := c + Vector2(MAP_R + 34, -MAP_R + 4); var we := G.world.weather
		if we.clock < 0.71:
			h.draw_circle(o, 7.5, GOLD)
			for k in 8: var r := Vector2.from_angle(k * TAU / 8.0); h.draw_line(o + r * 11.0, o + r * 15.0, GOLD, 2.0, true)
		else:
			var pts := PackedVector2Array()
			for k in 13: pts.append(o + Vector2.from_angle(lerpf(-2.0, 2.0, k / 12.0) + PI) * 11.0)
			for k in range(11, 0, -1): pts.append(o + Vector2(5.0, 0) + Vector2.from_angle(lerpf(-1.75, 1.75, k / 12.0) + PI) * 9.6)
			h.draw_colored_polygon(pts, Color(0.8, 0.9, 1.0))
	h.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10), c + Vector2(7, 7), c + Vector2(0, 3), c + Vector2(-7, 7)]), Color.WHITE); var n := _on_map(c, p.global_position + Vector3(0, 0, -9999), true); _t(h, c + (n - c) * 1.0 + Vector2(0, 6), "N", 16, INK, 1, sans_b)
	for a in [[PI * 0.56, PI * 1.44, p.hp / p.max_hp, RED if p.hp / p.max_hp < 0.35 else Color(0.93, 0.9, 0.82)], [PI * 0.44, -PI * 0.44, p.stam / 100.0, Color(0.95, 0.8, 0.48)]]: h.draw_arc(c, MAP_R + 11, a[0], a[1], 48, Color(0, 0, 0, 0.5), 11, true); h.draw_arc(c, MAP_R + 11, a[0], lerpf(a[0], a[1], clampf(a[2], 0.001, 1.0)), 48, a[3], 6, true)
	_t(h, c + Vector2(-MAP_R - 2, MAP_R + 34), "%d" % ceili(p.hp), 19, DIM, 0, sans_b)
	# quest text, top right
	var y := 84.0; var x := w.x - 54.0
	h.draw_texture_rect(shade, Rect2(w.x - 820, 0, 820, 460), false)
	for t in [st.main] + ([st.sides[st.follow]] if st.sides.has(st.follow) else st.sides.values().slice(-1)):
		var s := st.cur(t)
		if s.is_empty() or s.get("text", "") == "" or y > 420: continue
		var mainq: bool = t.id == "main"; var al := 1.0 if mainq else 0.7; _t(h, Vector2(x, y), t.def.name, 27 if mainq else 19, Color(GOLD.lerp(Color.WHITE, pulse if mainq else 0.0), al), 2, serif_b); y += 31 if mainq else 25; var txt: String = s.text
		if s.has("n") and s.n > 1: txt += "   %d / %d" % [mini(int(st.progress(t)), int(s.n)), int(s.n)]
		_t(h, Vector2(x, y), txt, 21 if mainq else 17, Color(INK, al), 2); y += 27
		if s.t == "craft" and mainq: for i in StoryData.RECIPES[s.item][1]: var need: int = StoryData.RECIPES[s.item][1][i]; var have: int = st.inv.get(i, 0); _t(h, Vector2(x, y), "%s %d / %d" % [StoryData.ITEMS[i][0], have, need], 18, Color(0.65, 0.92, 0.58) if have >= need else Color(1, 0.72, 0.55), 2); y += 24
		y += 20 if mainq else 12
	# goal marker in the world
	if st.goal != Vector3.INF and st.busy == 0 and not p.dead:
		var g: Vector3 = st.goal + Vector3(0, 3.4, 0); var dist := p.global_position.distance_to(st.goal); var s := p.cam.unproject_position(g)
		if p.cam.is_position_behind(g): s = Vector2(w.x - s.x, w.y)
		var e := Vector2(clampf(s.x, 90, w.x - 90), clampf(s.y, 130, w.y - 330)); _gem(h, e, 8, Color(GOLD, clampf(dist / 9.0 - 0.3, 0.0, 0.95))); if dist > 12.0: _t(h, e + Vector2(0, 32), "%d m" % dist, 17, Color(INK, 0.85), 1)
	# health over hurt bugs, the big bar for a boss
	var boss: Bug = null
	for b in G.bugs:
		if b.dead or b.npc != "": continue
		if b.k.has("boss"): boss = b if b.angry else boss
		elif b.hp < b.max_hp and b.seen < 6.0 and not p.cam.is_position_behind(b.global_position): var s := p.cam.unproject_position(b.center() + Vector3(0, b.radius + 0.7, 0)); h.draw_rect(Rect2(s - Vector2(37, 4), Vector2(74, 8)), Color(0, 0, 0, 0.6)); h.draw_rect(Rect2(s - Vector2(35, 2), Vector2(70 * b.hp / b.max_hp, 4)), RED)
	if boss: var r := Rect2(w.x / 2 - 380, 74, 760, 9); _t(h, Vector2(w.x / 2, 62), boss.k.boss, 29, INK, 1, serif_b); h.draw_rect(r.grow(3), Color(0, 0, 0, 0.6)); h.draw_rect(Rect2(r.position, Vector2(760 * maxf(boss.hp, 0) / boss.max_hp, 9)), RED)
	# what you just picked up
	var fy := c.y - MAP_R - 46
	for f in feed:
		var al := clampf(f.t * 2.0, 0.0, 1.0)
		if icons.has(f.i): h.draw_texture_rect(icons[f.i], Rect2(54, fy - 30, 44, 44), false, Color(1, 1, 1, al))
		_t(h, Vector2(108, fy), "+%d  %s" % [f.n, item_name(f.i)], 21, Color(INK, al)); _t(h, Vector2(370, fy), "%d" % st.inv.get(f.i, 0), 18, Color(DIM, al * 0.6)); fy -= 42
	if note_t > 0.0: _t(h, Vector2(w.x / 2, w.y * 0.72), note, 25, Color(INK, clampf(note_t * 2.0, 0.0, 1.0)), 1, serif)
	if not st.near.is_empty(): var tw := sans.get_string_size(st.near.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x; _key(h, Vector2(w.x / 2 - tw / 2 - 20, w.y * 0.64), "E", st.near.text)
	if p.breath < 0.995: # air left, as bubbles
		for i in 10: var o := Vector2(w.x / 2 + (i - 4.5) * 27.0, w.y - 96); var full := clampf(p.breath * 10.0 - i, 0.0, 1.0); h.draw_circle(o, 9.5, Color(0, 0, 0, 0.35)); h.draw_circle(o, 8.0 * full, Color(0.62, 0.92, 1.0, 0.85) if p.breath > 0.25 else RED); h.draw_arc(o, 9.0, 0, TAU, 20, Color(0.85, 0.97, 1.0, 0.6), 1.5, true)
	# tools, bottom right
	var ty := w.y - 58.0; var tools := []
	var bd := G.world.builder
	if bd.holding != "": tools = [["Right mouse", "Put it away"], ["Left mouse", "Put the %s here" % bd.holding]]
	elif st.busy == 0:
		if G.bugs.any(func(b): return b.angry and not b.dead and b.position.distance_to(p.global_position) < 45.0): tools.append(["Q", "Dodge"]); if p.weapon != "": tools.append(["Right mouse", "Block"])
		if bd.THINGS.any(st.has): tools.append(["B", "Build"])
		if st.has("dew") or st.has("tonic") or st.has("berry"): tools.append(["H", "Heal  %d" % (st.inv.get("dew", 0) + st.inv.get("tonic", 0) + st.inv.get("berry", 0))])
		if st.has("wings"): tools.append(["R", "Land" if p.mount else "Call Dot"])
		if st.has("silkline"): tools.append(["G", "Silk line"])
		if st.has("lantern"): tools.append(["F", "Lantern"])
		if st.has("sling"): tools.append(["2" if p.held == 1 else "1", "Slingshot" if p.held == 1 else "Blade"])
		if st.has("glider"): tools.append(["Space", "Hold in the air to glide"])
		if not p.mount: for r in StoryData.RECIPES: if st.can_craft(r) and r != "tonic": tools.append(["Tab", "You can craft: " + StoryData.RECIPES[r][0]]); break
	for t in tools: var tw := maxf(sans_b.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18, 32) + 10 + sans.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x; _key(h, Vector2(x - tw, ty), t[0], t[1], Color(GOLD if t[0] == "Tab" else INK, 0.85)); ty -= 40
	if p.weapon and not p.mount and not p.gliding and st.busy == 0: h.draw_circle(w / 2, 3.2, Color(0, 0, 0, 0.45)); h.draw_circle(w / 2, 2.1, Color(1, 1, 1, 0.85))
	if hit_t > 0.0: for i in 4: var r := Vector2.from_angle(PI / 4.0 + i * PI / 2.0); h.draw_line(w / 2 + r * (7.0 + 5.0 * (1.0 - hit_t)), w / 2 + r * (16.0 + 7.0 * (1.0 - hit_t)), Color(1.0, 0.35, 0.25, hit_t) if hit_dead else Color(1, 1, 1, hit_t), 2.4, true)
	if p.hurt_t > 0.0 and p.hurt_from != Vector3.INF: var f := p.hurt_from - p.global_position; var a := atan2(f.x, -f.z) + p.yaw - PI / 2.0; h.draw_arc(w / 2, 150.0, a - 0.38, a + 0.38, 20, Color(0.95, 0.2, 0.12, p.hurt_t * 0.8), 9.0, true) # where it came from
	# big announcements
	if bans.size() and not talk_box.visible: var b := bans[0]; var big: bool = b.a != "" or b.c != ""; var a := clampf(b.t * 2.0, 0.0, 1.0) * clampf(((4.2 if b.a != "" else 2.6) - b.t) * 1.6, 0.0, 1.0); var cy := w.y * 0.27; h.draw_texture_rect(World._dot(), Rect2(w.x / 2 - 700, cy - 230, 1400, 430), false, Color(0, 0.01, 0.01, 0.2 * a)); _t(h, Vector2(w.x / 2, cy - 52), b.a, 24, Color(GOLD, a), 1, serif); _t(h, Vector2(w.x / 2, cy), b.b, 54 if big else 42, Color(INK, a), 1, serif); h.draw_line(Vector2(w.x / 2 - 170 * a, cy + 20), Vector2(w.x / 2 + 170 * a, cy + 20), Color(GOLD, a * 0.6), 1.5); _t(h, Vector2(w.x / 2, cy + 56), b.c, 23, Color(INK, a * 0.85), 1, serif)
