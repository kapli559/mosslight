shader_type spatial;
render_mode diffuse_burley;
#include "season.gdshaderinc"
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D mask_tex : filter_linear, repeat_disable;   // twilight, meadow, trail, wet
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // alpha = height
uniform sampler2DArray nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool near_patch = false; // the fine mesh around you, with real bumps
global uniform vec4 patch_at;    // xy: middle of the fine mesh, z: half its size
varying vec3 wp;
const float AMP = 0.34;
float H(vec2 p) { return textureLod(height_tex, (p + 768.75) / 1537.5, 0.0).r; }
// layers: 0 soil, 1 moss lawn, 2 mud, 3 river stones, 4 old leaves, 5 rock
void weights(vec2 p, vec4 m, float g, float g2, float steep, out float w[5], out float under, out float moss) {
	float forest = (1.0 - m.r) * (1.0 - m.g); under = smoothstep(0.55, 0.95, m.a);
	moss = smoothstep(0.26, 0.46, g * 0.6 + g2 * 0.5 - m.b * 0.30) * (1.0 - steep) * (1.0 - under);
	w[0] = 0.55 + m.b * 0.6; w[1] = moss * (0.75 + m.g * 0.5) * (1.0 - m.r * 0.35); w[2] = max(m.r * 0.75, smoothstep(0.2, 0.6, m.a) * 0.95) * (1.0 - steep); w[3] = max(under * 1.15, m.b * smoothstep(0.62, 0.75, g2) * 0.7);
	w[4] = (forest + m.r * 0.6) * smoothstep(0.52, 0.72, 1.0 - g + (g2 - 0.5) * 0.4 + autumn * 0.25) * (1.0 - m.b * 0.8) * (1.0 - under);
}
vec2 layer_uv(int l, vec2 p) { vec2 b = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 10.0; return l == 0 || l == 3 ? p / 13.0 : l == 4 ? b * 0.55 : b; }
float bumps(vec2 p, float lod) { // how far the surface stands out here
	vec4 m = textureLod(mask_tex, (p + 768.75) / 1537.5, 0.0); float g = textureLod(grain, p * 0.011, 0.0).r, g2 = textureLod(grain, p * 0.047 + 0.3, 0.0).r; float w[5]; float u, mo; weights(p, m, g, g2, 0.0, w, u, mo); float hs = 0.0, ws = 0.0;
	for (int l = 0; l < 5; l++) if (w[l] > 0.02) { float t = textureLod(alb, vec3(layer_uv(l, p), float(l)), lod).a; float k = w[l] * (0.12 + t); k = k * k * k; hs += t * k; ws += k; }
	return hs / max(ws, 1e-4) - 0.5;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wp.y = H(wp.xz);
	float e = 1.5; NORMAL = normalize(vec3(H(wp.xz - vec2(e, 0.0)) - H(wp.xz + vec2(e, 0.0)), 2.0 * e, H(wp.xz - vec2(0.0, e)) - H(wp.xz + vec2(0.0, e))));
	if (near_patch) { vec2 d = abs(wp.xz - patch_at.xy) / patch_at.z; float f = 1.0 - smoothstep(0.7, 0.96, max(d.x, d.y)); wp.y += bumps(wp.xz, 3.0) * AMP * f * smoothstep(0.55, 0.85, NORMAL.y) + 0.004; }
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x); BINORMAL = -normalize(cross(NORMAL, TANGENT));
	VERTEX.y = wp.y;
}
void layer(float l, vec2 uv, float w, inout vec3 c, inout vec3 n, inout vec3 a, inout float hs, inout float ws) {
	if (w < 0.02) return;
	vec4 t = texture(alb, vec3(uv, l)); vec4 far = texture(alb, vec3(uv.yx * 0.137 + 0.31, l));
	vec3 col = t.rgb * mix(vec3(1.0), clamp(far.rgb / max(textureLod(alb, vec3(uv, l), 10.0).rgb, 0.02), 0.4, 1.8), 0.55);
	if (l == 1.0) col = season_leaf(col, far.a); else if (l == 4.0) col = mix(col, dot(col, vec3(0.45)) * mix(vec3(2.4, 1.0, 0.2), vec3(2.0, 0.45, 0.12), far.a), autumn * 0.75);
	float k = w * (0.12 + t.a); k = k * k * k;
	c += col * k; n += texture(nrm, vec3(uv, l)).rgb * k; a += texture(arm, vec3(uv, l)).rgb * k; hs += t.a * k; ws += k;
}
void fragment() {
	if (!near_patch) { vec2 d = abs(wp.xz - patch_at.xy); if (max(d.x, d.y) < patch_at.z - 0.05) discard; }
	vec4 m = texture(mask_tex, (wp.xz + 768.75) / 1537.5);
	float g = texture(grain, wp.xz * 0.011).r, g2 = texture(grain, wp.xz * 0.047 + 0.3).r, g3 = texture(grain, wp.xz * 0.0031).r;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float steep = smoothstep(0.86, 0.66, wn.y);
	vec3 c = vec3(0.0), n = vec3(0.0), a = vec3(0.0); float hs = 0.0, ws = 0.0, under, moss; float w[5]; weights(wp.xz, m, g, g2, steep, w, under, moss);
	for (int l = 0; l < 5; l++) layer(float(l), layer_uv(l, wp.xz), w[l], c, n, a, hs, ws);
	if (steep > 0.02) { vec2 su = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy; layer(5.0, su / 17.0, steep * 1.3, c, n, a, hs, ws); }
	c /= ws; n /= ws; a /= ws; hs /= ws; c *= mix(vec3(0.62, 0.55, 0.50), vec3(1.0), clamp(moss + under + m.g * 0.4 + steep, 0.0, 1.0)); // dark, rich forest soil
	vec3 green = mix(vec3(1.0), vec3(0.62, 1.08, 0.40), moss * (1.0 - autumn * 0.7)); c *= green; c = mix(c, c * vec3(0.62, 0.66, 0.92), m.r * 0.7); c = mix(c, c * vec3(1.12, 1.04, 0.78), m.g * 0.5);
	c *= mix(0.78, 1.18, g3) * mix(0.85, 1.1, g2);
	float puddle = smoothstep(0.35, 0.9, m.a) * smoothstep(0.75, 0.2, hs * 0.5 + g2 * 0.4); puddle = max(puddle, m.r * smoothstep(0.62, 0.72, 1.0 - g2) * 0.75); puddle = max(puddle, wetness * smoothstep(0.62, 0.3, hs * 0.6 + g2 * 0.5) * smoothstep(0.9, 0.98, wn.y)); puddle *= 1.0 - under;
	float s = snow * smoothstep(0.55, 0.85, wn.y) * smoothstep(0.0, 0.35, snow * 1.6 - hs * 0.75 - (g2 - 0.5) * 0.5) * (1.0 - under) * (1.0 - m.b * 0.25);
	c *= mix(1.0, 0.5, max(puddle, wetness * 0.55 * (1.0 - under))) * (1.0 + 2.6 * caustic(grain, wp)); vec3 rn = vec3(0.5, 0.5, 1.0);
	if (puddle > 0.05 && wetness > 0.3 && VERTEX.z > -30.0) { vec2 q = wp.xz * 1.4; vec2 ce = floor(q); float h = hash(ce); vec2 o = fract(q) - 0.3 - 0.4 * vec2(h, fract(h * 13.0)); float t = fract(TIME * 1.3 + h * 7.0); float l = length(o); rn.xy += normalize(o + 0.001) * sin((l - t * 0.5) * 40.0) * smoothstep(0.09, 0.0, abs(l - t * 0.5)) * (1.0 - t) * 0.5; } // drops falling into puddles
	float sp = step(0.985, hash(floor(wp.xz * 38.0))) * smoothstep(0.7, 1.0, sin(dot(VIEW, vec3(17.0, 23.0, 11.0)) + wp.x * 9.0)); // glitter
	ALBEDO = mix(c, SNOW * mix(0.86, 1.04, texture(grain, wp.xz * 0.4).r), s); EMISSION = vec3(0.7, 0.8, 1.0) * sp * s * 0.6; AO = a.r; ROUGHNESS = mix(mix(mix(a.g, 0.45, wetness * (1.0 - under)), 0.05, puddle), 0.7, s); SPECULAR = 0.4;
	vec3 nn = mix(n, rn, puddle * 0.85); NORMAL_MAP = mix(nn, vec3(0.5) + (vec3(texture(grain, wp.xz * 0.21).r, texture(grain, wp.zx * 0.21 + 0.5).r, 1.0) - 0.5) * vec3(0.5, 0.5, 1.0), s * 0.85); NORMAL_MAP_DEPTH = 1.35;
}
