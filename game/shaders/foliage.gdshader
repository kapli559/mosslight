shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_prepass_alpha;
#include "season.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float vary = 0.25;     // colour difference between plants
uniform float wind = 1.0;
uniform float stiff = 20.0;    // plant height in world units
uniform float back = 0.9;
uniform float push = 1.0;      // how much it bends away from the player
global uniform float wind_power;
uniform float far = 1000.0;
uniform float glow = 1.0;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 cvar; varying vec3 wp; varying float rnd; varying float hh;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp((wp.y - o.y) / stiff, 0.0, 1.6); float r = hash(floor(o.xz * 3.0)); rnd = r; hh = h;
	float gust = sin(TIME * 0.7 - dot(wp.xz, vec2(0.021, 0.013))) * 0.5 + 0.5;
	vec2 sw = vec2(sin(TIME * 1.35 + r * 6.0 + wp.x * 0.06), cos(TIME * 1.1 + r * 5.0 + wp.z * 0.07)) * (0.35 + gust) + vec2(1.2, 0.6) * gust;
	float fl = sin(TIME * 5.5 + wp.x * 1.3 + wp.z * 1.7) * 0.06 * gust;
	vec3 off = vec3(sw.x, 0.0, sw.y) * wind * wind_power * h * h * stiff * 0.045; off.y += fl * h * wind;
	vec3 d = wp - player_pos.xyz; float k = smoothstep(2.6, 0.4, length(d.xz)) * smoothstep(6.0, 0.0, abs(d.y - 1.0)) * push * smoothstep(0.0, 0.12, h);
	off.xz += normalize(d.xz + 0.001) * k * 1.3; off.y -= k * 0.35 + wetness * h * h * stiff * 0.02 * (1.0 + 0.4 * sin(TIME * 9.0 * (0.6 + r) + r * 40.0)); off.y -= snow * h * h * stiff * 0.035;
	float td = distance(wp, thump.xyz); off += normalize(wp - thump.xyz + 0.001) * sin(TIME * 24.0 - td * 2.0) * thump.w * smoothstep(8.0, 0.0, td) * h * 0.8; // shakes when something hits near it
	float shrink = smoothstep(far, far * 0.82, distance(o, CAMERA_POSITION_WORLD)); // plants sink away instead of popping
	VERTEX = VERTEX * shrink + (off * mat3(MODEL_MATRIX)) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	cvar = mix(vec3(1.0), vec3(0.75 + 0.6 * r, 0.8 + 0.35 * fract(r * 7.0), 0.65 + 0.5 * fract(r * 13.0)), vary) * mix(0.55, 1.0, smoothstep(0.0, 0.5, h));
}
void fragment() {
	vec4 t = texture(albedo_tex, UV); vec2 lod = textureQueryLod(albedo_tex, UV);
	float al = t.a * (1.0 + max(0.0, lod.y) * 0.22); ALPHA = clamp((al - 0.45) / max(fwidth(al), 0.02) + 0.5, 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.5;
	float nz = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))) + 0.61803 * float(int(TIME * 60.0) % 8)); if (-VERTEX.z < 1.7 && smoothstep(0.55, 1.6, -VERTEX.z) < nz) ALPHA = 0.0; // leaves in front of your nose dissolve
	vec3 c = season_leaf(t.rgb * cvar * tint, rnd); if (wind == 0.0) c *= mix(vec3(0.5, 0.46, 0.42), vec3(1.15), autumn); // old leaves on the ground are dull until autumn
	 vec3 a = texture(arm_tex, UV).rgb;
	vec3 wn = (INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz; float g = texture(grain, wp.xz * 0.35 + wp.y * 0.21).r; float sn = snow_at(wn.y, wp.y, g) * 0.92;
	float beads = smoothstep(0.62, 0.7, texture(grain, UV * 26.0).r) * wetness; // raindrops sitting on the leaf
	c *= mix(1.0, 0.8, wetness); ALBEDO = mix(c, SNOW, sn); AO = max(a.r, 0.55); ROUGHNESS = mix(clamp(mix(a.g, 0.22, wetness * 0.75) - beads * 0.2, 0.06, 1.0), 0.8, sn); SPECULAR = 0.35 + 0.3 * wetness;
	float rim = smoothstep(0.98, 0.45, textureLod(albedo_tex, UV, 5.0).a) * smoothstep(0.1, 0.5, hh); vec2 q = UV * 90.0; vec2 ce = floor(q); float h1 = hash(ce); float dot_ = smoothstep(0.2, 0.06, distance(fract(q), 0.3 + 0.4 * vec2(h1, fract(h1 * 31.0)))) * step(0.72, fract(h1 * 9.0));
	EMISSION = mix(vec3(0.05, 0.75, 0.6), vec3(0.25, 0.4, 1.0), rnd) * mood * glow * (rim * 0.10 + dot_ * (0.55 + 0.45 * sin(TIME * 1.4 + h1 * 40.0)) * 0.8) * (1.0 - sn); // leaves in the dark forest carry their own light
	NORMAL_MAP = texture(normal_tex, UV).rgb; BACKLIGHT = c * back * (1.0 - sn);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
