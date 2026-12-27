class_name World extends Node3D
## Builds the forest from the baked files in assets/world and keeps the light and air in the right mood.

const N := 1025
const CELL := 1.5
const HALF := 768.0
const FINE := 30.0
const NEST_Y := -600.0           # the ant nest lives far below the map
const NEST_AT := Vector3(-60, NEST_Y, 20)

const TUNNELS := [["entry", "hub", Vector3(18, -10, 8)], ["hub", "farm", Vector3(56, -22, 30)], ["hub", "store", Vector3(14, -25, 46)], ["store", "brood", Vector3(34, -37, 82)], ["farm", "brood", Vector3(82, -35, 44)], ["brood", "queen", Vector3(90, -47, 82)], ["farm", "queen", Vector3(108, -43, 30)]]  # same as tools/build_nest.py

static var tex_cache := {}
static var mat_cache := {}
static var meshes := {}

var height: PackedFloat32Array
var water: PackedFloat32Array
var mask: PackedByteArray
var data: Dictionary
var nest_rooms: Dictionary
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var sky_mat: ShaderMaterial
var gloom := 0.0                 # how deep in the twilight forest the player is
var dark := 0.0                  # the same, but the night counts too
var healed := 0.0                # 1 after the ending: light returns to the twilight forest
var in_nest := false
var shadow_far := 260.0
var fireflies: GPUParticles3D
var motes: GPUParticles3D
var glow_lights: Array[OmniLight3D] = []
var glow_at: Array[Vector3] = []
var glow_near: Array[Vector3] = []
var rids: Array[RID] = []
var shades: Array[RID] = []     # the simple shadow shapes of treetops and branches
var shapes := {}
var dive := 0.0                  # 1 when your eyes are under water
var fine: MeshInstance3D         # the detailed ground around you
var groups: Array[Dictionary] = [] # every planted group, so plants can be cut
var buf: PackedFloat32Array
var shake := Vector4(0, -900, 0, 0)
var step_i := 0
var crowns: Array[MultiMeshInstance3D] = []
var weather: Weather
var cuts: Cuts
var builder: Builder

static func tex(n: String) -> Texture2D:
	if not tex_cache.has(n): tex_cache[n] = load("res://assets/tex/" + n)
	return tex_cache[n]

static func noise_tex(normal := false, freq := 0.012, size := 512) -> NoiseTexture2D:
	var k := "noise%s%s" % [normal, freq]
	if not tex_cache.has(k):
		var t := NoiseTexture2D.new(); var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = freq; n.fractal_octaves = 5
		t.noise = n; t.seamless = true; t.width = size; t.height = size; t.generate_mipmaps = true; t.as_normal_map = normal; t.bump_strength = 5.0
		tex_cache[k] = t
	return tex_cache[k]

static func shader_mat(file: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % file)
	for k in params: m.set_shader_parameter(k, params[k])
	return m

const PLANT := {  # height, wind, tint, colour variation, translucency
	"grass_medium_01": [18.0, 1.0, Color(1.0, 1.02, 0.8), 0.45, 1.1], "grass_medium_02": [16.0, 0.8, Color(0.92, 1.0, 0.72), 0.4, 1.0], "bermuda": [7.0, 0.5, Color(0.95, 1.05, 0.7), 0.4, 1.0],
	"moss_01": [2.2, 0.12, Color(0.95, 1.05, 0.62), 0.45, 0.9], "shrub_sorrel_01": [4.0, 0.3, Color(0.9, 1.0, 0.75), 0.35, 1.1], "weed_plant_02": [5.0, 0.25, Color(0.9, 1.0, 0.8), 0.3, 0.9],
	"nettle_plant": [16.0, 0.4, Color(0.9, 1.0, 0.75), 0.3, 0.9], "periwinkle_plant": [22.0, 0.35, Color(1, 1, 0.95), 0.2, 0.9], "celandine_01": [10.0, 0.5, Color(1, 1, 0.9), 0.2, 1.0],
	"dandelion_01": [10.0, 0.4, Color(1, 1, 0.9), 0.2, 0.9], "flower_empodium": [12.0, 0.6, Color(1, 1, 0.95), 0.2, 1.0], "fern_02": [22.0, 0.45, Color(0.85, 1.0, 0.7), 0.35, 1.0],
	"calathea_orbifolia_01": [18.0, 0.25, Color(0.95, 1.05, 0.85), 0.25, 1.1], "anthurium_botany_01": [20.0, 0.2, Color(1.1, 1.2, 0.85), 0.25, 1.0], "pachira_aquatica_01": [70.0, 0.35, Color(1.0, 1.1, 0.8), 0.25, 1.2], "crystalline_iceplant": [5.0, 0.1, Color(0.8, 1.0, 0.75), 0.4, 1.3], "flower_gazania": [8.0, 0.5, Color(1, 1, 0.95), 0.2, 1.0]}
const FLORA := {  # glow near the ground, glow at the tips, strength, glow by day, wind, follows the seasons, behaviour, height
	"curlfan": [Color(1.0, 0.16, 0.3), Color(1.0, 0.55, 0.2), 1.1, 0.3, 0.3, 0.0, 1, 7.5], "lanternbell": [Color(0.1, 0.25, 1.0), Color(0.6, 0.35, 1.0), 1.3, 0.25, 0.6, 0.0, 0, 13.0], "orbs": [Color(0.05, 0.9, 0.45), Color(0.5, 1.0, 0.55), 1.2, 0.3, 0.7, 0.0, 0, 5.0],
	"starflower": [Color(0.9, 0.1, 0.7), Color(1.0, 0.5, 0.9), 1.0, 0.25, 0.4, 0.0, 0, 3.0], "glowtuft": [Color(0.0, 0.4, 0.9), Color(0.2, 1.0, 0.9), 0.9, 0.15, 1.0, 0.3, 0, 3.2], "lightmoss": [Color(0.05, 0.8, 0.7), Color(0.3, 1.0, 0.6), 1.0, 0.25, 0.3, 0.3, 4, 0.6],
	"fiddle": [Color(0.05, 0.6, 1.0), Color(0.4, 1.0, 0.7), 1.1, 0.12, 0.6, 0.6, 0, 11.0], "broadleaf": [Color(0.05, 0.9, 0.7), Color(0.1, 0.7, 1.0), 0.8, 0.0, 0.5, 1.0, 0, 18.0], "vine": [Color(0.2, 0.6, 1.0), Color(0.7, 0.85, 1.0), 1.2, 0.03, 1.4, 1.0, 2, 30.0],
	"stem": [Color(0.1, 0.8, 0.6), Color(0.1, 0.8, 0.6), 0.2, 0.0, 0.0, 0.0, 3, 1.0], "kelp": [Color(0.1, 0.8, 0.4), Color(0.6, 1.0, 0.3), 0.8, 0.0, 0.0, 0.0, 3, 20.0], "seagrass": [Color(0.0, 0.7, 0.6), Color(0.3, 1.0, 0.8), 0.7, 0.0, 0.0, 0.0, 3, 5.0],
	"seafan": [Color(1.0, 0.15, 0.4), Color(1.0, 0.5, 0.3), 0.9, 0.0, 0.0, 0.0, 3, 7.0], "anemone": [Color(0.7, 0.2, 1.0), Color(1.0, 0.6, 0.9), 1.0, 0.0, 0.0, 0.0, 3, 5.0], "drifter": [Color(0.5, 0.85, 1.0), Color(0.9, 1.0, 1.0), 1.3, 1.0, 0.0, 0.0, 0, 1.5]}

static func mat(n: String, far := 0.0) -> Material:
	if far > 0.0: # same look, but fades out at its own distance
		var k := "%s|%d" % [n, far]
		if not mat_cache.has(k): var c: ShaderMaterial = mat(n).duplicate(); c.set_shader_parameter("far", far); mat_cache[k] = c
		return mat_cache[k]
	if mat_cache.has(n): return mat_cache[n]
	var m: Material
	if PLANT.has(n):
		var p: Array = PLANT[n]; var src := "grass_bermuda_01" if n == "bermuda" else n
		m = shader_mat("foliage", {"albedo_tex": tex(src + "_a.png"), "normal_tex": tex(src + "_n.jpg"), "arm_tex": tex(src + "_a.jpg"), "stiff": p[0], "wind": p[1], "tint": p[2], "vary": p[3], "back": p[4], "grain": noise_tex(), "glow": 0.25 if n in ["bermuda", "moss_01", "dandelion_01", "celandine_01"] else 1.0})
	elif FLORA.has(n):
		var p: Array = FLORA[n]; m = shader_mat("flora", {"grain": noise_tex(false, 0.02), "steps": steps_tex(), "glow_a": p[0], "glow_b": p[1], "glow": p[2], "day": p[3], "wind": p[4], "leafy": p[5], "mode": p[6], "tall": p[7]})
	elif n.begins_with("shade_"): m = shader_mat("leafshade", {"albedo_tex": tex("canopy_a.png" if n == "shade_canopy" else "periwinkle_plant_a.png")})
	elif n == "branchleaf":
		m = shader_mat("foliage", {"albedo_tex": tex("periwinkle_plant_a.png"), "normal_tex": tex("periwinkle_plant_n.jpg"), "arm_tex": tex("periwinkle_plant_a.jpg"), "stiff": 40.0, "wind": 0.5, "push": 0.4, "tint": Color(0.9, 1.05, 0.8), "vary": 0.3, "back": 1.3, "grain": noise_tex(), "glow": 0.5})
	elif n.begins_with("leaf"):
		m = shader_mat("foliage", {"albedo_tex": tex(("periwinkle_plant" if n == "leaf_y" else "weed_plant_02") + "_a.png"), "normal_tex": tex(("periwinkle_plant" if n == "leaf_y" else "weed_plant_02") + "_n.jpg"), "arm_tex": tex(("periwinkle_plant" if n == "leaf_y" else "weed_plant_02") + "_a.jpg"), "stiff": 40.0, "wind": 0.0, "push": 0.0, "tint": Color(0.5, 0.36, 0.3) if n == "leaf_y" else Color(0.85, 0.68, 0.5), "vary": 0.7, "back": 0.45, "grain": noise_tex(), "glow": 0.0})
	elif n == "canopy":
		m = shader_mat("foliage", {"albedo_tex": tex("canopy_a.png"), "normal_tex": noise_tex(true), "arm_tex": white(), "stiff": 90.0, "wind": 0.35, "push": 0.0, "tint": Color(0.9, 1.0, 0.7), "vary": 0.3, "back": 1.6, "grain": noise_tex(), "glow": 0.0})
	elif n.begins_with("trunk"):
		var b := "bark_brown_02" if n == "trunk" else "pine_bark"
		m = shader_mat("solid", {"albedo_tex": tex(b + "_a.png"), "normal_tex": tex(b + "_n.jpg"), "arm_tex": tex(b + "_a.jpg"), "bark": true, "detail": 4.7, "tint": Color(0.85, 0.8, 0.75) if n == "trunk" else Color(0.5, 0.48, 0.6)}); _moss(m)
	elif n in ["prop", "metal", "clock", "hand"]:
		m = shader_mat("prop", {"grain": noise_tex(false, 0.02), "metal": 1.0 if n == "metal" else 0.0, "sway": n == "clock", "outside": 0.0 if n == "hand" else 1.0, "grain_scale": 2.2 if n == "hand" else 0.35, "glow": 0.5 if n == "hand" else 1.0})
	elif n == "nest":
		m = shader_mat("nest", {"alb": tex("roots_a.png"), "nrm": tex("roots_n.jpg"), "arm": tex("roots_a.jpg"), "alb2": tex("excavated_soil_wall_a.png"), "grain": noise_tex()})
	else:
		m = shader_mat("solid", {"albedo_tex": tex(n + "_a.png"), "normal_tex": tex(n + "_n.jpg"), "arm_tex": tex(n + "_a.jpg"), "moss": {"stone_01": 0.15, "dry_branches_medium_01": 0.35, "bark_debris_01": 0.4, "dead_tree_trunk": 0.55, "lambis_shell": 0.0, "pachira_bark": 0.3}.get(n, 0.8), "tint": Color(0.62, 0.68, 0.72) if n == "stone_01" else Color.WHITE, "detail": 0.0 if n in ["stone_01", "bark_debris_01"] else 5.3}); _moss(m)
	mat_cache[n] = m
	return m

static func _moss(m: ShaderMaterial) -> void:
	m.set_shader_parameter("moss_tex", tex("leafy_grass_a.png")); m.set_shader_parameter("detail_n", tex("leafy_grass_n.jpg")); m.set_shader_parameter("grain", noise_tex())

static func steps_tex() -> ImageTexture: # where you stepped last, so the ground can light up
	if not tex_cache.has("steps"): var i := Image.create(12, 1, false, Image.FORMAT_RGBAF); i.fill(Color(0, -900, 0, -100)); tex_cache["steps_img"] = i; tex_cache["steps"] = ImageTexture.create_from_image(i) # keep the picture: reading it back from the graphics card at every step makes the game stutter
	return tex_cache["steps"]

static func white() -> Texture2D:
	if not tex_cache.has("white"):
		var i := Image.create(4, 4, false, Image.FORMAT_RGB8); i.fill(Color(1, 0.75, 0)); tex_cache["white"] = ImageTexture.create_from_image(i)
	return tex_cache["white"]

static func load_meshes() -> void:
	if meshes.size(): return
	for f in ResourceLoader.list_directory("res://assets/models"):
		if not f.ends_with(".glb"): continue
		var s: Node = load("res://assets/models/" + f).instantiate()
		for c in s.find_children("*", "MeshInstance3D", true, false): meshes[String(c.name)] = c.mesh
		s.free()

static func prop(n: String, material := "prop") -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = meshes[n]; m.material_override = mat("metal" if n in ["coin", "pin", "key", "w_pin"] else material); return m

# ------------------------------------------------------------------ reading the land
func _bil(a: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + HALF) / CELL, 0.0, N - 1.001); var fz := clampf((z + HALF) / CELL, 0.0, N - 1.001); var i := int(fx); var j := int(fz); fx -= i; fz -= j; var k := j * N + i
	return lerpf(lerpf(a[k], a[k + 1], fx), lerpf(a[k + N], a[k + N + 1], fx), fz)
func ground(x: float, z: float) -> float: return _bil(height, x, z)
func water_at(x: float, z: float) -> float: # surface height, or -999 on dry land
	var i := clampi(roundi((x + HALF) / CELL), 0, N - 1); var j := clampi(roundi((z + HALF) / CELL), 0, N - 1); return water[j * N + i]
func normal(x: float, z: float) -> Vector3: return Vector3(ground(x - 1.5, z) - ground(x + 1.5, z), 3.0, ground(x, z - 1.5) - ground(x, z + 1.5)).normalized()
func biome(x: float, z: float) -> Color: # r twilight, g meadow, b trail, a wet
	var i := clampi(roundi((x + HALF) / CELL), 0, N - 1); var j := clampi(roundi((z + HALF) / CELL), 0, N - 1); var k := (j * N + i) * 4
	return Color(mask[k] / 255.0, mask[k + 1] / 255.0, mask[k + 2] / 255.0, mask[k + 3] / 255.0)
func poi(n: String) -> Vector3: var p: Array = data.poi[n]; return Vector3(p[0], p[1], p[2])
func room(n: String) -> Vector3: var r: Array = nest_rooms[n]; return NEST_AT + Vector3(r[0], r[1], r[2])

# ------------------------------------------------------------------ building
func build(progress: Callable) -> void:
	await progress.call(0.05, "Waking the forest")
	height = FileAccess.get_file_as_bytes("res://assets/world/height.bin").to_float32_array()
	water = FileAccess.get_file_as_bytes("res://assets/world/water.bin").to_float32_array()
	mask = FileAccess.get_file_as_bytes("res://assets/world/mask.bin")
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	nest_rooms = JSON.parse_string(FileAccess.get_file_as_string("res://assets/nest.json"))
	await progress.call(0.15, "Growing mushrooms")
	load_meshes()
	await progress.call(0.35, "Digging the soil")
	_terrain()
	await progress.call(0.5, "Filling the lake")
	_water()
	await progress.call(0.6, "Planting 250 000 plants")
	_scatter(); _crowns()
	await progress.call(0.8, "Rolling stones into place")
	_solids(); _nest()
	await progress.call(0.95, "Letting the light in")
	_light(); _air(); weather = Weather.new(); add_child(weather); add_child(Life.new()); cuts = Cuts.new(); add_child(cuts); builder = Builder.new(); add_child(builder)

func _terrain() -> void:
	var layers := ["brown_mud_02", "leafy_grass", "brown_mud_leaves_01", "river_small_rocks", "forest_leaves_03", "mossy_rock"]
	var arr := {}
	for k in ["_a.png", "_n.jpg", "_a.jpg"]:
		var imgs: Array[Image] = []
		for l in layers: imgs.append(tex(l + k).get_image())
		for i in imgs: if i.get_format() != imgs[0].get_format() or i.get_size() != imgs[0].get_size(): push_error("ground texture mismatch " + k)
		var t := Texture2DArray.new(); t.create_from_images(imgs); arr[k] = t
	var hi := ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RF, height.to_byte_array()))
	var mi := ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, mask))
	var m := shader_mat("terrain", {"height_tex": hi, "mask_tex": mi, "alb": arr["_a.png"], "nrm": arr["_n.jpg"], "arm": arr["_a.jpg"], "grain": noise_tex()})
	var q := PlaneMesh.new(); q.size = Vector2(96, 96); q.subdivide_width = 63; q.subdivide_depth = 63
	for j in 16: for i in 16:
		var c := MeshInstance3D.new(); c.mesh = q; c.material_override = m; c.position = Vector3(i * 96 - 720, 0, j * 96 - 720)
		var lo := INF; var hi2 := -INF
		for b in range(0, 65, 8): for a in range(0, 65, 8): var h := height[(j * 64 + b) * N + i * 64 + a]; lo = minf(lo, h); hi2 = maxf(hi2, h)
		c.custom_aabb = AABB(Vector3(-48, lo - 8, -48), Vector3(96, hi2 - lo + 16, 96)); add_child(c)
	var fm := PlaneMesh.new(); fm.size = Vector2(FINE, FINE); fm.subdivide_width = 255; fm.subdivide_depth = 255; fine = MeshInstance3D.new(); fine.mesh = fm; fine.material_override = m.duplicate(); fine.material_override.set_shader_parameter("near_patch", true); fine.custom_aabb = AABB(Vector3(-FINE / 2, -200, -FINE / 2), Vector3(FINE, 900, FINE)); fine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(fine)
	for l in layers: if l != "leafy_grass": for k in ["_a.png", "_n.jpg", "_a.jpg"]: tex_cache.erase(l + k)
	var hs := HeightMapShape3D.new(); hs.map_width = N; hs.map_depth = N
	var scaled := height.duplicate()
	for i in scaled.size(): scaled[i] /= CELL
	hs.map_data = scaled; var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = hs; cs.scale = Vector3.ONE * CELL; b.add_child(cs); add_child(b)

func _water() -> void:
	var s: Node = load("res://assets/world/water.glb").instantiate(); var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	m.get_parent().remove_child(m); m.owner = null; s.free(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = shader_mat("water", {"wave_n": noise_tex(true, 0.02), "grain": noise_tex(false, 0.02)}); add_child(m)

func _scatter() -> void:
	buf = FileAccess.get_file_as_bytes("res://assets/world/scatter.bin").to_float32_array(); var sc := get_world_3d().scenario
	for r in data.scatter:
		var mn: String = r[0]
		if mn == "leaf" and r[1] in ["leaf_d", "leaf_e", "leaf_f"]: mn = "leaf_y"
		var mm := RenderingServer.multimesh_create(); RenderingServer.multimesh_allocate_data(mm, int(r[6]), RenderingServer.MULTIMESH_TRANSFORM_3D)
		RenderingServer.multimesh_set_mesh(mm, meshes[r[1]].get_rid()); RenderingServer.multimesh_set_buffer(mm, buf.slice(int(r[5]), int(r[5]) + int(r[6]) * 12))
		var i := RenderingServer.instance_create2(mm, sc); RenderingServer.instance_set_transform(i, Transform3D(Basis(), Vector3(r[2], r[3], r[4])))
		RenderingServer.instance_geometry_set_material_override(i, mat(mn, r[8] if PLANT.has(mn) or FLORA.has(mn) or mn.begins_with("leaf") or mn == "branchleaf" else 0.0).get_rid())
		RenderingServer.instance_geometry_set_visibility_range(i, r[7], r[8] + 40.0, 0, 0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
		RenderingServer.instance_geometry_set_cast_shadows_setting(i, RenderingServer.SHADOW_CASTING_SETTING_ON if r[9] and not mn in ["canopy", "branchleaf"] else RenderingServer.SHADOW_CASTING_SETTING_OFF)
		if r[9] and mn in ["canopy", "branchleaf"]:
			var s := RenderingServer.instance_create2(mm, sc); shades.append(s); RenderingServer.instance_set_transform(s, Transform3D(Basis(), Vector3(r[2], r[3], r[4]))); RenderingServer.instance_geometry_set_visibility_range(s, 0.0, r[8] + 40.0, 0, 0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
			RenderingServer.instance_geometry_set_material_override(s, mat("shade_" + mn).get_rid()); RenderingServer.instance_geometry_set_cast_shadows_setting(s, RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		if mn in ["moss_01", "bermuda", "shrub_sorrel_01"]: RenderingServer.instance_set_extra_visibility_margin(i, 2.0)
		rids.append(i); rids.append(mm); if Cuts.KINDS.has(r[0]): groups.append({"kind": r[0], "mesh": r[1], "at": Vector3(r[2], r[3], r[4]), "mm": mm, "off": int(r[5]), "n": int(r[6]), "mat": mat(mn, r[8])})

func _crowns() -> void: # leaves on top of every trunk; without shadow, so the clearings stay sunny
	const TOP := {"trunk_a": Vector3(18, 420, 12), "trunk_b": Vector3(-12, 460, 18), "trunk_c": Vector3(30, 380, -24)} # same as tools/build_props.py
	var at := {}; var rng := RandomNumberGenerator.new(); rng.seed = 11; var m := shader_mat("crown", {"albedo_tex": tex("canopy_a.png")})
	for r in data.scatter:
		if not TOP.has(r[1]): continue
		for i in int(r[6]):
			var o := int(r[5]) + i * 12; var t := Transform3D(Basis(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]), Vector3(buf[o + 2], buf[o + 6], buf[o + 10])), Vector3(r[2] + buf[o + 3], r[3] + buf[o + 7], r[4] + buf[o + 11])); var top: Vector3 = t * TOP[r[1]]
			var k := [int(floorf(top.x / 256.0)), int(floorf(top.z / 256.0)), "canopy_a" if rng.randf() < 0.5 else "canopy_b"]
			if not at.has(k): at[k] = []
			at[k].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.72, 0.95, 0.72) * rng.randf_range(0.85, 1.2)), top + Vector3(rng.randf_range(-9, 9), -14.0, rng.randf_range(-9, 9))))
	for k in at:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = meshes[k[2]]; mm.instance_count = at[k].size()
		for i in at[k].size(): mm.set_instance_transform(i, at[k][i])
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); crowns.append(n)

func _exit_tree() -> void:
	for r in shades + rids: RenderingServer.free_rid(r)

func shape_of(n: String) -> Shape3D:
	if shapes.is_empty(): # clean hitboxes made by tools/build_collision.py; closed and one-sided, so you can always walk out of them
		var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/col.json")); var f := FileAccess.get_file_as_bytes("res://assets/world/col.bin").to_float32_array()
		for k in c:
			var v := PackedVector3Array(); var o := int(c[k][1]); v.resize(int(c[k][2]))
			for i in v.size(): v[i] = Vector3(f[o + i * 3], f[o + i * 3 + 1], f[o + i * 3 + 2])
			if c[k][0] == "hull": var h := ConvexPolygonShape3D.new(); h.points = v; shapes[k] = h
			else: var t := ConcavePolygonShape3D.new(); t.set_faces(v); shapes[k] = t
	if not shapes.has(n): shapes[n] = meshes[n].create_trimesh_shape(); shapes[n].backface_collision = true
	return shapes[n]

func solid(n: String, kind: String, t: Transform3D) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = shape_of(n); b.add_child(c); b.transform = t
	if kind.begins_with("bounce"): b.set_meta("bounce", 1.0 if kind == "bounce" else 0.55)
	b.set_meta("kind", n); add_child(b); return b

func _solids() -> void:
	for s in data.solids:
		solid(s[0], s[1], Transform3D(Basis(Vector3(s[2], s[6], s[10]), Vector3(s[3], s[7], s[11]), Vector3(s[4], s[8], s[12])), Vector3(s[5], s[9], s[13])))

func _nest() -> void:
	var m := MeshInstance3D.new(); m.mesh = meshes["nest"]; m.material_override = mat("nest"); m.position = NEST_AT; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; add_child(m); solid("nest", "mesh", Transform3D(Basis(), NEST_AT))
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for n in nest_rooms:
		var c := room(n); var r: float = nest_rooms[n][3]; var l := OmniLight3D.new(); l.position = c + Vector3(0, r * 0.35 + 3, 0); l.omni_range = r * 2.6; l.light_volumetric_fog_energy = 1.5
		var col: Dictionary = {"entry": Color(1, 0.92, 0.78), "farm": Color(0.4, 0.9, 1), "queen": Color(1, 0.84, 0.62), "brood": Color(1, 0.88, 0.7)}
		l.light_color = col.get(n, Color(1, 0.8, 0.6)); l.light_energy = {"entry": 10.0, "queen": 11.0, "farm": 8.0}.get(n, 6.0); l.omni_attenuation = 0.8; l.shadow_enabled = n in ["queen", "entry"]; add_child(l)
		for i in (46 if n == "farm" else 9 if n != "entry" else 0):
			var a := rng.randf() * TAU; var d := r * sqrt(rng.randf()) * 0.92; if n != "farm": d = r * rng.randf_range(0.72, 0.95)
			var p := prop(["cluster_glow", "shroom_glow_b", "cluster_glow", "shroom_glow_a"][rng.randi() % (4 if n == "farm" else 2)]); p.position = _nest_floor(c + Vector3(cos(a) * d, 0, sin(a) * d)); p.rotation.y = a; p.scale = Vector3.ONE * rng.randf_range(0.4, 1.1); add_child(p)
	for i in 40: # larvae and stored seeds
		var brood := i < 24; var n := "brood" if brood else "store"; var a := rng.randf() * TAU; var d := rng.randf_range(4, 14); var p := prop("larva" if brood else ["berry", "chitin", "berry", "bark"][i % 4]); p.position = _nest_floor(room(n) + Vector3(cos(a) * d, 0, sin(a) * d)); p.rotation = Vector3(0, a * 3, 0); p.scale = Vector3.ONE * rng.randf_range(0.9, 1.7); add_child(p)

var _nest_tri: TriangleMesh
func _nest_floor(p: Vector3) -> Vector3:
	if _nest_tri == null: _nest_tri = meshes["nest"].generate_triangle_mesh()
	var h := _nest_tri.intersect_ray(p - NEST_AT + Vector3(0, 4, 0), Vector3.DOWN)
	return p if h.is_empty() else h.position + NEST_AT

func _light() -> void:
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-56, -128, 0); sun.light_color = Color(1.0, 0.85, 0.62); sun.light_energy = 3.2; sun.light_angular_distance = 0.5; sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 330; sun.directional_shadow_split_1 = 0.045; sun.directional_shadow_split_2 = 0.14; sun.directional_shadow_split_3 = 0.38; sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.06; sun.shadow_normal_bias = 1.2; sun.light_volumetric_fog_energy = 1.6; add_child(sun)
	sky_mat = shader_mat("sky", {"day": load("res://assets/tex/meadow.hdr"), "dusk": load("res://assets/tex/mossy_forest.hdr"), "grain": noise_tex()})
	var sky := Sky.new(); sky.sky_material = sky_mat; sky.radiance_size = Sky.RADIANCE_SIZE_256; sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 0.92; env.tonemap_white = 7.0
	env.ssao_enabled = true; env.ssao_radius = 2.2; env.ssao_intensity = 2.4; env.ssao_power = 1.6; env.ssil_enabled = true; env.ssil_radius = 6.0; env.ssil_intensity = 0.9
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_strength = 1.05; env.glow_bloom = 0.06; env.glow_hdr_threshold = 1.1; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.volumetric_fog_enabled = true; env.volumetric_fog_length = 260; env.volumetric_fog_detail_spread = 2.2; env.volumetric_fog_anisotropy = 0.62; env.volumetric_fog_ambient_inject = 0.25; env.volumetric_fog_sky_affect = 0.35; env.volumetric_fog_temporal_reprojection_amount = 0.93
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_sky_affect = 0.15; env.fog_aerial_perspective = 0.35
	env.adjustment_enabled = true; env.adjustment_contrast = 1.08; env.adjustment_saturation = 1.16
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	for g in data.glow: glow_at.append(Vector3(g[0], g[1] + 5.0, g[2]))
	for g in groups: if g.kind in ["lanternbell", "orbs", "curlfan", "starflower", "fiddle"] and biome(g.at.x, g.at.z).r < 0.4: var o: int = g.off; glow_at.append(g.at + Vector3(buf[o + 3], buf[o + 7] + 4.0, buf[o + 11])) # these glow at night
	for i in 13:
		var l := OmniLight3D.new(); l.light_color = Color(0.3, 0.9, 1.0); l.omni_range = 34; l.light_energy = 0.0; l.light_volumetric_fog_energy = 2.5; l.light_specular = 0.6; add_child(l); glow_lights.append(l)
	set_mood(0.0, 0.0, false)

func set_mood(g: float, meadow: float, nest: bool) -> void:
	gloom = g; in_nest = nest; g *= 1.0 - healed * 0.85; var low := 0.0; var beam := 1.0
	if weather and not nest: g = maxf(g, weather.night * 0.94); low = weather.low * (1.0 - g); beam = weather.light; sky_mat.set_shader_parameter("moon", weather.night); sky_mat.set_shader_parameter("low", low)
	dark = g
	RenderingServer.global_shader_parameter_set("mood", g); sky_mat.set_shader_parameter("dark", g)
	var day := Color(1.0, 0.91, 0.72).lerp(Color(1.0, 0.94, 0.8), meadow)
	sun.directional_shadow_max_distance = lerpf(shadow_far, shadow_far * 0.36, g)
	if g > 0.6: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_split_1 = 0.22
	elif g < 0.5: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_split_1 = 0.045
	sun.visible = not nest; sun.light_color = day.lerp(Color(0.6, 0.76, 1.0), g); sun.light_energy = lerpf(5.0 - meadow * 1.2, 2.4, g); sun.light_volumetric_fog_energy = lerpf(2.2, 2.4, g)
	sun.light_color = sun.light_color.lerp(Color(1.0, 0.6, 0.32), low * 0.75); sun.light_energy *= beam * (1.0 - 0.15 * low)
	env.background_energy_multiplier = lerpf(1.0, 0.75, g)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if nest else Environment.AMBIENT_SOURCE_SKY; env.ambient_light_color = Color(0.6, 0.57, 0.55) if nest else Color(0.5, 0.62, 0.86); env.ambient_light_sky_contribution = lerpf(1.0, 0.25, g); env.ambient_light_energy = 0.4 if nest else lerpf(0.9, 2.3, g)
	env.background_mode = Environment.BG_COLOR if nest else Environment.BG_SKY; env.background_color = Color.BLACK
	env.fog_light_color = Color(0.03, 0.02, 0.015) if nest else Color(0.5, 0.66, 0.56).lerp(Color(0.15, 0.24, 0.38), g); env.fog_density = 0.003 if nest else lerpf(lerpf(0.0007, 0.0004, meadow), 0.0028, g); env.fog_light_energy = 0.75 - (0.2 * weather.night if weather and not nest else 0.0)
	env.volumetric_fog_density = 0.008 if nest else lerpf(lerpf(0.0017, 0.0010, meadow), 0.0042, g); env.volumetric_fog_albedo = Color(0.9, 0.8, 0.7) if nest else Color(0.9, 1.0, 0.88).lerp(Color(0.66, 0.8, 1.0), g)
	env.fog_light_color = env.fog_light_color.lerp(Color(0.7, 0.5, 0.5) if low > 0.0 and weather.clock < 0.3 else Color(0.74, 0.47, 0.32), low * 0.55); env.volumetric_fog_albedo = env.volumetric_fog_albedo.lerp(Color(1.0, 0.84, 0.7), low * 0.6); env.ambient_light_energy *= 1.0 + 0.7 * low
	env.adjustment_saturation = lerpf(1.16, 1.08, g)
	if weather and not nest:
		var r := weather.rain; var au: float = weather.w[1]; var wi := weather.snow; sky_mat.set_shader_parameter("cloud", r * 0.9); sky_mat.set_shader_parameter("cold", wi)
		sun.light_color = sun.light_color.lerp(Color(1.0, 0.72, 0.42), au * 0.45 * (1.0 - g)).lerp(Color(0.9, 0.95, 1.0), maxf(wi * 0.55, r * 0.6)); sun.light_energy *= (1.0 - 0.72 * r) * (1.0 - 0.5 * wi * (1.0 - g)); env.ambient_light_energy *= 1.0 + 0.25 * r - 0.25 * wi * (1.0 - g)
		env.fog_light_color = env.fog_light_color.lerp(Color(0.42, 0.48, 0.5).lerp(Color(0.13, 0.2, 0.28), g), r * 0.8).lerp(Color(0.72, 0.8, 0.9).lerp(Color(0.2, 0.3, 0.45), g), wi * 0.6); env.fog_density += 0.0026 * r + 0.0012 * wi; env.volumetric_fog_density += 0.0012 * r; env.adjustment_saturation -= 0.16 * r
	if weather and weather.bolt > 0.0 and not nest: env.ambient_light_energy += 3.0 * weather.bolt; env.background_energy_multiplier += 2.2 * weather.bolt; env.fog_light_energy += 1.6 * weather.bolt
	if dive > 0.0:
		var deep := smoothstep(0.0, -28.0, get_viewport().get_camera_3d().global_position.y); var tone := Color(0.06, 0.36, 0.33).lerp(Color(0.015, 0.12, 0.16), deep).lerp(Color(0.02, 0.07, 0.16), g * 0.7)
		env.fog_light_color = env.fog_light_color.lerp(tone, dive); env.fog_density = lerpf(env.fog_density, 0.021, dive); env.fog_light_energy = 1.0; env.fog_sky_affect = dive; env.fog_aerial_perspective = 0.35 * (1.0 - dive); env.volumetric_fog_density = lerpf(env.volumetric_fog_density, 0.012, dive); env.volumetric_fog_albedo = env.volumetric_fog_albedo.lerp(Color(0.25, 0.8, 0.75), dive); sun.light_color = sun.light_color.lerp(Color(0.55, 0.95, 0.85), dive); sun.light_volumetric_fog_energy = lerpf(sun.light_volumetric_fog_energy, 3.2, dive); env.ambient_light_energy = lerpf(env.ambient_light_energy, 1.5 - deep * 0.6, dive)
	else:
		var haze := 0.0 if nest or weather == null else maxf(weather.night, maxf(weather.rain * 0.9, low * 0.4)) # the sky between the trees gets the colour of the fog
		env.fog_sky_affect = lerpf(0.15, 0.85, haze); env.volumetric_fog_sky_affect = lerpf(0.35, 0.9, haze); env.fog_aerial_perspective = 0.35 * (1.0 - haze)
		if not nest and weather: sun.light_volumetric_fog_energy *= 1.0 - 0.6 * weather.night * (1.0 - gloom * (1.0 - healed)); env.volumetric_fog_density *= 1.0 - 0.35 * weather.night
	if fireflies: fireflies.amount_ratio = 0.35 if nest else clampf(g * 1.1, 0.0, 1.0); motes.amount_ratio = 1.0 - g * 0.6

func _air() -> void: # floating dust in the sunbeams, fireflies in the dark
	fireflies = _specks(170, Vector3(70, 14, 70), Color(0.75, 1.0, 0.35), 0.16, 7.0, 9.0); motes = _specks(420, Vector3(38, 12, 38), Color(1.0, 0.93, 0.75), 0.05, 0.55, 14.0)

func _free_glow() -> Vector3:
	for g in glow_near.slice(0, glow_lights.size()): if not glow_lights.any(func(l): return l.position == g): return g
	return Vector3(0, -900, 0)

func _specks(n: int, box: Vector3, c: Color, size: float, energy: float, life: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.preprocess = life; p.local_coords = false; p.visibility_aabb = AABB(-box * 2, box * 4); p.randomness = 1.0
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.gravity = Vector3.ZERO; m.initial_velocity_min = 0.2; m.initial_velocity_max = 1.2; m.spread = 180; m.turbulence_enabled = true; m.turbulence_noise_strength = 0.8; m.turbulence_noise_scale = 4.0; m.turbulence_influence_min = 0.05; m.turbulence_influence_max = 0.15; m.scale_min = 0.5; m.scale_max = 1.5
	var cv := Curve.new()
	for i in 9: cv.add_point(Vector2(i / 8.0, 0.0 if i % 2 == 0 else 1.0) if energy > 2 else Vector2(i / 8.0, sin(i / 8.0 * PI)))
	var ct := CurveTexture.new(); ct.curve = cv; m.scale_curve = ct; p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2.ONE * size; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.albedo_color = c * energy; s.albedo_texture = _dot(); q.material = s; p.draw_pass_1 = q; add_child(p); return p

static func _dot() -> Texture2D:
	if not tex_cache.has("dot"):
		var t := GradientTexture2D.new(); var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); t.width = 64; t.height = 64; tex_cache["dot"] = t
	return tex_cache["dot"]

func thump(at: Vector3, power: float) -> void: shake = Vector4(at.x, at.y, at.z, power)
func footprint(p: Vector3) -> void:
	var t: ImageTexture = steps_tex(); var i: Image = tex_cache["steps_img"]; i.set_pixel(step_i % 12, 0, Color(p.x, p.y, p.z, Time.get_ticks_msec() * 0.001)); step_i += 1; t.update(i)

func follow(p: Vector3, delta: float) -> void: # called every frame with the player's position
	RenderingServer.global_shader_parameter_set("player_pos", Vector4(p.x, p.y, p.z, 1)); var cell := FINE / 256.0; fine.position = Vector3(snappedf(p.x, cell), 0, snappedf(p.z, cell)); fine.visible = p.y > NEST_Y * 0.5; RenderingServer.global_shader_parameter_set("patch_at", Vector4(fine.position.x, fine.position.z, FINE / 2.0, 0))
	shake.w = move_toward(shake.w, 0.0, delta * maxf(shake.w, 0.1) * 3.5); RenderingServer.global_shader_parameter_set("thump", shake)
	var c := get_viewport().get_camera_3d().global_position; dive = move_toward(dive, 1.0 if c.y < water_at(c.x, c.z) - 0.05 and not in_nest else 0.0, delta * 6.0)
	fireflies.global_position = p + Vector3(0, 6, 0); motes.global_position = p + Vector3(0, 5, 0)
	if dark > 0.05 and Engine.get_process_frames() % 20 == 0:
		glow_near = glow_at.filter(func(a): return a.distance_squared_to(p) < 14400.0); glow_near.sort_custom(func(a, b): return a.distance_squared_to(p) < b.distance_squared_to(p))
		for i in glow_lights.size(): # keep lights that are still wanted, move only the others
			var k := glow_near.find(glow_lights[i].position)
			if k < 0 or k >= glow_lights.size(): var q := _free_glow(); glow_lights[i].light_energy = 0.0; glow_lights[i].position = q; glow_lights[i].light_color = [Color(0.25, 0.9, 1.0), Color(0.45, 0.4, 1.0), Color(0.3, 1.0, 0.6), Color(1.0, 0.45, 0.65)][int(absf(q.x * 3.1 + q.z)) % 4]
	for l in glow_lights: l.light_energy = move_toward(l.light_energy, 9.0 * smoothstep(0.1, 0.6, dark), delta * 8.0); l.visible = l.light_energy > 0.02
	var nest := p.y < NEST_Y * 0.5; var b := biome(p.x, p.z); var k := 1.0 - exp(-delta * 0.9)
	if nest: set_mood(0.0, 0.0, true)
	else: set_mood(lerpf(gloom, b.r, k), b.g, false)
