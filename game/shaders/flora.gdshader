shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Modelled plants with living light. COLOR = paint, COLOR.a = see-through, UV.x = how far it bends, UV.y = place in the glow, UV2 = roughness, glow
#include "season.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steps : filter_nearest, repeat_disable; // your last footsteps: x, y, z, time
uniform vec3 glow_a : source_color = vec3(0.1, 0.5, 1.0);
uniform vec3 glow_b : source_color = vec3(0.6, 1.0, 0.9);
uniform float glow = 1.0;
uniform float day = 0.12;      // how much of the glow is left in the sun
uniform float wind = 1.0;
uniform float leafy = 0.0;     // 1 = follows the seasons like a normal leaf
uniform float far = 1000.0;
uniform int mode = 0;          // 1 curls up when you come close, 2 hangs down, 3 grows under water, 4 lights up under your feet
uniform float tall = 8.0;
global uniform float wind_power;
varying vec3 op; varying vec3 wp; varying float lit; varying float rnd;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float r = hash(floor(o.xz * 3.0)); rnd = r; float sc = length(MODEL_MATRIX[0].xyz); float dp = distance(o.xz, player_pos.xz) + 30.0 * step(9.0, abs(o.y - player_pos.y));
	lit = 1.0 + 1.3 * smoothstep(9.0, 1.5, dp); op = VERTEX;
	if (mode == 1) {
		float k = smoothstep(7.5, 3.4, dp); k = k * k * (3.0 - 2.0 * k); float a = k * 6.0 * VERTEX.y / tall, s = sin(a), c = cos(a); mat2 m = mat2(vec2(c, s), vec2(-s, c));
		VERTEX.xz = m * VERTEX.xz * mix(1.0, 0.15, k); NORMAL.xz = m * NORMAL.xz; VERTEX.y *= mix(1.0, 0.09, k); lit = mix(1.0, 3.2, smoothstep(0.0, 0.3, k) * smoothstep(1.0, 0.6, k));
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float f = UV.x; vec3 off;
	if (mode == 3) off = vec3(sin(TIME * 0.9 + wp.y * 0.28 + r * 6.0) + 0.5 * sin(TIME * 0.53 + wp.x * 0.1), 0.0, cos(TIME * 0.75 + wp.y * 0.24 + r * 5.0)) * f * tall * 0.085;
	else {
		float gust = sin(TIME * 0.7 - dot(wp.xz, vec2(0.021, 0.013))) * 0.5 + 0.5;
		off = vec3(sin(TIME * 1.35 + r * 6.0 + wp.y * 0.12) * (0.4 + gust), sin(TIME * 2.6 + wp.x * 0.7 + wp.z) * 0.15 * gust, cos(TIME * 1.1 + r * 5.0 + wp.y * 0.1) * (0.4 + gust)) * wind * wind_power * f * f * tall * 0.05;
	}
	vec3 d = wp - player_pos.xyz - vec3(0.0, 0.9, 0.0); float k = smoothstep(2.4, 0.3, length(d.xz)) * smoothstep(3.0, 0.0, abs(d.y)) * smoothstep(0.0, 0.3, f); off.xz += normalize(d.xz + 0.001) * k * 1.2;
	float td = distance(wp, thump.xyz); off += normalize(wp - thump.xyz + 0.001) * sin(TIME * 24.0 - td * 2.0) * thump.w * smoothstep(8.0, 0.0, td) * f * 0.6;
	if (mode == 4) { lit = 0.22; for (int i = 0; i < 12; i++) { vec4 s = texelFetch(steps, ivec2(i, 0), 0); float age = TIME - s.w; if (age < 5.0) lit += 3.5 * smoothstep(3.2, 0.4, distance(wp, s.xyz)) * smoothstep(5.0, 0.3, age); } lit = min(lit, 4.0); }
	float shrink = smoothstep(far, far * 0.82, distance(o, CAMERA_POSITION_WORLD)); VERTEX = VERTEX * shrink + (off * mat3(MODEL_MATRIX)) / (sc * sc);
}
void fragment() {
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL); vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float g = texture(grain, op.xz * 0.21 + op.y * 0.17).r, g2 = texture(grain, op.xy * 1.3 + op.z * 0.9).r, g3 = texture(grain, op.zy * 5.1 + op.x * 3.7).r;
	float nz = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))) + 0.61803 * float(int(TIME * 60.0) % 8)); if (-VERTEX.z < 1.5 && smoothstep(0.45, 1.4, -VERTEX.z) < nz) discard;
	float fib = texture(grain, vec2((op.x + op.z) * 1.9, op.y * 0.09)).r, fib2 = texture(grain, vec2((op.x - op.z) * 6.0, op.y * 0.2 + op.x)).r; // fibres that run along the leaf
	vec3 c = mix(0.62, 1.4, fib) * mix(0.75, 1.25, fib2) * pow(max(COLOR.rgb, 0.0), vec3(2.2)) * mix(0.6, 1.4, g) * mix(0.75, 1.25, g2) * mix(0.85, 1.15, g3); if (leafy > 0.0) c = season_leaf(c, rnd);
	float sn = mode == 3 ? 0.0 : snow_at(wn.y, wp.y, g2) * 0.9; float wet = mode == 3 ? 0.0 : wetness;
	c = mix(c * mix(1.0, 0.75, wet), SNOW, sn); if (mode == 3) c *= 1.0 + 2.0 * caustic(grain, wp);
	ALBEDO = c; ROUGHNESS = clamp(mix(UV2.x + (g2 - 0.5) * 0.35, 0.18, wet * 0.8 * (1.0 - sn)), 0.05, 1.0); SPECULAR = 0.5; BACKLIGHT = c * COLOR.a * 0.9;
	float pulse = 0.72 + 0.28 * sin(TIME * 1.2 - UV.y * 6.0 + rnd * 20.0); vec3 gc = mix(glow_a, glow_b, clamp(UV.y + (rnd - 0.5) * 0.35, 0.0, 1.0));
	vec3 q = op * 2.6; vec3 cell = floor(q); float h = hash(cell.xy + cell.z * 7.31); vec3 pt = 0.3 + 0.4 * vec3(h, fract(h * 17.0), fract(h * 91.0)); float fr = smoothstep(0.16, 0.05, distance(fract(q), pt)) * step(0.45, fract(h * 7.0)); // freckles of light
	float power = glow * mix(day, 1.0, mode == 3 ? 0.7 : mood) * lit; EMISSION = gc * power * (UV2.y * pulse * 1.5 * mix(0.45, 1.35, fib * 0.6 + fib2 * 0.4) + fr * step(0.02, UV2.y) * (0.6 + 0.6 * sin(TIME * 1.7 + h * 30.0))) * (1.0 - sn * 0.6);
	NORMAL = normalize(n + (VIEW_MATRIX * vec4((vec3(g3 + fib2 - 0.5, g2 + fib - 0.5, 1.0 - g3) - 0.5) * 0.55, 0.0)).xyz); RIM = 0.3; RIM_TINT = 0.7;
}
