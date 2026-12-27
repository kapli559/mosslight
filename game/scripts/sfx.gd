class_name Sfx extends Node
## Plays every sound, and crossfades music and nature sounds between the regions.
var cache := {}
var pool: Array[AudioStreamPlayer] = []
var pool3: Array[AudioStreamPlayer3D] = []
var beds := {}
var music := {}
var tune := ""
var bed := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Sound"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for b in ["Music", "Sound"]: var f := AudioEffectLowPassFilter.new(); f.cutoff_hz = 750.0; AudioServer.add_bus_effect(AudioServer.get_bus_index(b), f) # everything sounds dull under water
	for i in 14: var p := AudioStreamPlayer.new(); p.bus = "Sound"; add_child(p); pool.append(p)
	for i in 14: var p := AudioStreamPlayer3D.new(); p.bus = "Sound"; p.unit_size = 9; p.max_distance = 110; add_child(p); pool3.append(p)
	for n in ["day", "dusk", "meadow", "nest", "water", "under"]: beds[n] = loop("under" if n == "under" else "amb_" + n, -60.0)
	for n in ["forest", "meadow", "dusk", "battle", "title"]: music[n] = loop("mus_" + n, -60.0, "Music")

func stream(n: String) -> AudioStream:
	if not cache.has(n): cache[n] = load("res://assets/sfx/%s.ogg" % n)
	return cache[n]
func loop(n: String, vol: float, bus := "Sound") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); var s: AudioStreamOggVorbis = stream(n).duplicate(); s.loop = true; p.stream = s; p.volume_db = vol; p.bus = bus; p.autoplay = true; add_child(p); return p
func loop3d(n: String, to: Node3D, vol: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); var s: AudioStreamOggVorbis = stream(n).duplicate(); s.loop = true; p.stream = s; p.volume_db = vol; p.bus = "Sound"; p.unit_size = 5; p.max_distance = 70; p.autoplay = true; to.add_child(p); return p
func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	for p in pool: if not p.playing: p.stream = stream(n); p.volume_db = vol; p.pitch_scale = pitch; p.play(); return
func at(n: String, where: Vector3, vol := 0.0, pitch := 1.0) -> void:
	for p in pool3: if not p.playing: p.stream = stream(n); p.global_position = where; p.volume_db = vol; p.pitch_scale = maxf(pitch, 0.2); p.play(); return

func _process(d: float) -> void:
	var k := 1.0 - exp(-minf(d, 0.1) * 1.1); var near_water := 0.0
	if G.player and G.main.started:
		var p := G.player.global_position; var b := G.world.biome(p.x, p.z); var g := G.world.gloom if G.world.weather.night < 0.5 else 1.0; var fight := G.bugs.any(func(x): return x.angry and not x.dead and x.position.distance_to(p) < 50.0)
		bed = "nest" if G.world.in_nest else "dusk" if g > 0.5 and (not G.story.has("healed") or G.world.weather.night > 0.5) else "meadow" if b.g > 0.5 else "day"; near_water = b.a if not G.world.in_nest else 0.0
		tune = "battle" if fight else "dusk" if g > 0.5 or G.world.in_nest else "meadow" if b.g > 0.5 else "forest"
	else: bed = "day"; tune = "title"
	var deep: bool = G.world != null and G.world.dive > 0.5
	for b in ["Music", "Sound"]: AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(b), 0, deep)
	for n in beds: var v: float = float(deep) * 1.6 if n == "under" else near_water if n == "water" else 1.0 if n == bed else 0.0; beds[n].volume_db = linear_to_db(maxf(lerpf(db_to_linear(beds[n].volume_db), v * 0.5, k), 0.0001))
	for n in music: music[n].volume_db = linear_to_db(maxf(lerpf(db_to_linear(music[n].volume_db), (0.42 if n == tune else 0.0), k * (2.0 if tune == "battle" else 0.7)), 0.0001))
