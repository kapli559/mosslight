shader_type spatial;
render_mode diffuse_burley;
// Scanned stones, logs and stumps, with moss growing on the parts that face the sky.
#include "season.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float moss = 0.5;
uniform bool bark = false; // giant trunks: moss amount is painted on them
uniform float detail = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb * tint; vec3 n = texture(normal_tex, UV).rgb; vec3 a = texture(arm_tex, UV).rgb;
	float g = texture(grain, wp.xz * 0.045 + wp.y * 0.03).r, g2 = texture(grain, wp.xz * 0.31 + wp.y * 0.2).r;
	if (detail > 0.0) { // second, finer copy of the surface so it stays sharp when your nose touches it
		vec3 f = texture(albedo_tex, UV * detail).rgb; c *= mix(vec3(1.0), f / max(textureLod(albedo_tex, UV, 8.0).rgb, 0.03), 0.55);
		vec3 n2 = texture(normal_tex, UV * detail).rgb; n.xy += (n2.xy - 0.5) * 0.7;
	}
	float m = bark ? COLOR.r * 1.5 * smoothstep(0.2, 0.6, g + COLOR.r * 0.4) : moss * smoothstep(0.25, 0.75, wn.y + (g - 0.5) * 1.1);
	m = clamp(m * 1.6 - g2 * 0.6, 0.0, 1.0);
	vec2 mu = wp.xz * 0.13 + wp.y * 0.09; vec3 mc = texture(moss_tex, mu).rgb; mc = mix(vec3(0.05, 0.085, 0.018), vec3(0.16, 0.23, 0.05), dot(mc, vec3(0.6))) * mix(0.6, 1.4, g2);
	mc = season_leaf(mc, g2); vec3 al = mix(c, mc, m); float out_ = step(-0.2, wp.y); float wet = wetness * out_; vec3 sn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; float s = snow_at(sn.y + (n.x - 0.5) * 0.4, wp.y, g) * out_;
	al *= mix(1.0, 0.62, wet) * (1.0 + 2.0 * caustic(grain, wp)); ALBEDO = mix(al, SNOW * mix(0.92, 1.05, g2), s); AO = a.r; ROUGHNESS = mix(mix(mix(a.g, 0.95, m), 0.25 + 0.4 * g2, wet * 0.8), 0.75, s); SPECULAR = mix(0.4, 0.2, m);
	if (bark) EMISSION = vec3(0.05, 0.8, 0.75) * mood * smoothstep(0.035, 0.0, abs(g - 0.5)) * smoothstep(0.45, 0.6, g2) * 0.7 * (1.0 - s) * smoothstep(90.0, 10.0, wp.y); // glowing threads in dark bark
	NORMAL_MAP = mix(n, texture(detail_n, mu).rgb, m * 0.8); NORMAL_MAP_DEPTH = 1.3 * (1.0 - s * 0.7); BACKLIGHT = mc * m * 0.4;
}
