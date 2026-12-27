shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// The player's hand. Every finger bends at its own three joints; UV.x says which finger, UV.y how far along it.
uniform vec3 piv[15];
uniform vec3 axis[5];
uniform vec4 curl = vec4(0.2);                      // index, middle, ring, little finger
uniform vec4 thumb = vec4(0.2, 0.2, 0.6, 1.0);      // bend, across the palm, fingers together, how much the knuckles bend
uniform vec3 wrist = vec3(0.0);                     // axis times angle: turns the forearm towards the elbow
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float wetness;
uniform float wet = 0.0;
varying vec3 op; varying vec3 on;
mat3 turn(vec3 a, float r) { float s = sin(r), c = cos(r), o = 1.0 - c; return mat3(vec3(o * a.x * a.x + c, o * a.x * a.y + a.z * s, o * a.z * a.x - a.y * s), vec3(o * a.x * a.y - a.z * s, o * a.y * a.y + c, o * a.y * a.z + a.x * s), vec3(o * a.z * a.x + a.y * s, o * a.y * a.z - a.x * s, o * a.z * a.z + c)); }
void bend(inout vec3 v, inout vec3 n, vec3 p, vec3 a, float r) { mat3 m = turn(a, r); v = m * (v - p) + p; n = m * n; }
void vertex() {
	op = VERTEX; on = NORMAL; int f = int(UV.x + 0.5); float t = UV.y; vec3 v = VERTEX, n = NORMAL; float arm = smoothstep(0.042, 0.092, v.z);
	if (f > 0) {
		int i = (f - 1) * 3; float c = f == 5 ? thumb.x : curl[f - 1]; vec3 a = axis[f - 1];
		bend(v, n, piv[i + 2], a, c * (f == 5 ? 1.1 : 0.85) * smoothstep(1.7, 2.3, t));
		bend(v, n, piv[i + 1], a, c * (f == 5 ? 0.7 : 1.3) * smoothstep(0.72, 1.28, t));
		if (f == 5) { bend(v, n, piv[i], vec3(0.0, 0.0, 1.0), thumb.y * smoothstep(-0.7, 0.7, t)); bend(v, n, piv[i], vec3(0.0, -1.0, 0.0), thumb.y * 0.35 * smoothstep(-0.5, 0.7, t)); }
		else { float w = smoothstep(-0.55, 0.45, t); bend(v, n, piv[i], a, c * 1.15 * thumb.w * w); bend(v, n, piv[i], vec3(0.0, 1.0, 0.0), (f == 1 ? -0.15 : f == 2 ? -0.03 : f == 3 ? 0.10 : 0.24) * thumb.z * w); }
	}
	vec3 p = vec3(0.0, -0.002, 0.058); float wa = length(wrist); if (wa > 0.001) bend(v, n, p, wrist / wa, wa * arm);
	VERTEX = v; NORMAL = n;
}
void fragment() {
	vec3 w = pow(abs(on), vec3(4.0)); w /= w.x + w.y + w.z + 1e-5; vec3 q = op * 9.0; float skin = UV2.y;
	float g = texture(grain, q.yz).r * w.x + texture(grain, q.xz).r * w.y + texture(grain, q.xy).r * w.z;
	vec3 q2 = op * 46.0; float pore = texture(grain, q2.yz).r * w.x + texture(grain, q2.xz).r * w.y + texture(grain, q2.xy).r * w.z;
	float weave = 0.5 + 0.25 * sin(op.z * 5200.0) + 0.25 * sin(atan(op.x, op.y) * 240.0);
	vec3 c = pow(max(COLOR.rgb, 0.0), vec3(2.2)); c *= mix(mix(0.6, 1.4, weave), mix(0.86, 1.12, g) * mix(0.93, 1.06, pore), skin); float drip = max(wetness, wet); c = mix(c, mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(1.12, 0.95, 0.84), c, 0.55), skin);
	ALBEDO = c * mix(1.0, 0.82, drip); ROUGHNESS = mix(UV2.x + (pore - 0.5) * 0.35 * skin, 0.16 + 0.3 * pore, drip * 0.7); SPECULAR = 0.42; RIM = 0.12 * skin; RIM_TINT = 0.7;
	BACKLIGHT = vec3(0.2, 0.09, 0.06) * c * skin;
	vec3 b = (vec3(texture(grain, q2.yz + 0.3).r, pore, texture(grain, q2.xy + 0.6).r) - 0.5) * mix(0.5, 0.16, skin);
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + (VIEW_MATRIX * vec4(b, 0.0)).xyz);
}
