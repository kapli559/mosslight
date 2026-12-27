shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "bug_anim.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float sss = 0.0;
instance uniform float gloom = 0.0;  // 1 = taken over by the glowing fungus
instance uniform float flash = 0.0;
varying vec3 op;
varying vec3 on;
void vertex() {
	op = VERTEX; on = NORMAL;
	animate(VERTEX, NORMAL, int(UV.x + 0.5), UV.y, TIME + phase * 0.05); // never use INSTANCE_ID here: it differs between the depth and colour pass, which turns bugs black
}
void fragment() {
	vec3 w = pow(abs(on), vec3(4.0)); w /= w.x + w.y + w.z + 1e-5;
	float g = texture(grain, op.yz * 0.9).r * w.x + texture(grain, op.xz * 0.9).r * w.y + texture(grain, op.xy * 0.9).r * w.z;
	float g2 = texture(grain, op.xz * 0.17 + op.y * 0.11).r;
	vec3 c = pow(max(COLOR.rgb, 0.0), vec3(2.0)); c = mix(vec3(dot(c, vec3(0.3, 0.5, 0.2))), c, 0.86) * tint * mix(0.6, 1.4, g) * mix(0.8, 1.2, g2);
	float vein = smoothstep(0.045, 0.0, abs(g2 - 0.5)) * gloom;
	c = mix(c, c * vec3(0.22, 0.2, 0.34), gloom);
	float fl = flash * flash; ALBEDO = mix(c, vec3(1.0, 0.75, 0.6), fl * 0.2);
	ROUGHNESS = clamp(UV2.x * 1.25 + 0.06 + (g - 0.5) * 0.5, 0.05, 1.0);
	SPECULAR = 0.5;
	CLEARCOAT = COLOR.a * 0.4; CLEARCOAT_ROUGHNESS = 0.2 + (g - 0.5) * 0.25;
	RIM = 0.25; RIM_TINT = 0.6;
	if (sss > 0.0) BACKLIGHT = c * sss;
	EMISSION = c * UV2.y * 2.5 + vec3(0.25, 0.9, 1.0) * vein * 1.5 + vec3(1.0, 0.5, 0.25) * fl * (0.05 + 1.1 * pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0));
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
