shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Mushrooms, pickups, tools and lost things: painted per vertex, with fine grain on top.
#include "season.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grain_scale = 0.35;
uniform float glow = 1.0;
uniform float metal = 0.0;
uniform bool sway = false;
uniform float outside = 1.0;
varying vec3 wp;
varying vec3 op;
varying vec3 on;
void vertex() {
	op = VERTEX; on = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway) {
		vec3 o = MODEL_MATRIX[3].xyz; float h = max(VERTEX.y, 0.0);
		VERTEX.xz += vec2(sin(TIME * 0.9 + o.x * 0.1), cos(TIME * 0.7 + o.z * 0.1)) * h * h * 0.0016;
	}
}
void fragment() {
	vec3 w = pow(abs(on), vec3(4.0)); w /= w.x + w.y + w.z + 1e-5; vec3 q = op * grain_scale;
	float g = texture(grain, q.yz).r * w.x + texture(grain, q.xz).r * w.y + texture(grain, q.xy).r * w.z;
	float g2 = texture(grain, q.xz * 5.0 + q.y * 3.0).r;
	vec3 c = pow(max(COLOR.rgb, 0.0), vec3(2.2)) * mix(0.6, 1.4, g) * mix(0.85, 1.15, g2);
	float g3 = texture(grain, q.yz * 17.0 + q.x * 11.0).r, g4 = texture(grain, q.xy * 58.0 + q.z * 37.0).r; c *= mix(0.8, 1.2, g3) * mix(0.88, 1.12, g4); // pores and fibres you only see up close
	float up = (INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).y; float s = snow_at(up, wp.y, g2) * outside * step(0.0, wp.y); float wet = wetness * outside * step(-60.0, wp.y); c *= mix(1.0, 0.72, wet) * (1.0 + 2.0 * caustic(grain, wp));
	ALBEDO = mix(c, SNOW, s); METALLIC = metal * UV.x * (1.0 - s); ROUGHNESS = clamp(mix(mix(UV2.x + (g - 0.5) * 0.4 + (g3 - 0.5) * 0.3, 0.12, wet * 0.8), 0.75, s), 0.03, 1.0);
	CLEARCOAT = COLOR.a < 0.99 ? COLOR.a * 0.4 * (1.0 - UV2.x) : 0.5 * (1.0 - UV2.x); CLEARCOAT_ROUGHNESS = 0.15;
	BACKLIGHT = c * COLOR.a * 0.7;
	EMISSION = c * UV2.y * 2.6 * glow * (1.0 - s);
	if (dot(NORMAL, NORMAL) < 0.1 || isnan(NORMAL.x)) NORMAL = VIEW;
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + (VIEW_MATRIX * vec4((vec3(g2, g, 1.0 - g2) - 0.5) * 0.3 + (vec3(g4, g3, 1.0 - g4) - 0.5) * 0.3, 0.0)).xyz);
}
