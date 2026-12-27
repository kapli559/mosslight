shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "bug_anim.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
void vertex() { animate(VERTEX, NORMAL, int(UV.x + 0.5), UV.y, TIME + phase * 0.05); }
void fragment() {
	if (!(dot(NORMAL, NORMAL) > 0.05)) NORMAL = VIEW;
	float f = pow(max(1.0 - abs(dot(NORMAL, VIEW)), 0.0), 2.0);
	vec3 irid = 0.5 + 0.5 * cos(6.28 * (f * 1.6 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(pow(COLOR.rgb, vec3(2.2)), irid, 0.25);
	ROUGHNESS = 0.12; SPECULAR = 0.8; BACKLIGHT = vec3(0.5);
	ALPHA = clamp(COLOR.a + f * 0.35, 0.0, 0.92);
}
