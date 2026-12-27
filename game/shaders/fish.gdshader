shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "season.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float phase = 0.0;
instance uniform float speed = 1.0;
uniform float len = 2.6;
varying vec3 wp; varying vec3 op;
void vertex() {
	op = VERTEX / len; float t = clamp(op.z + 0.5, 0.0, 1.2); float a = sin(phase + TIME * 0.6 - t * 4.2) * 0.16 * speed * t * t;
	VERTEX.x += a * len; NORMAL.x -= cos(phase - t * 4.2) * 0.3 * speed * t; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float g = texture(grain, op.zy * 3.0).r; vec2 s = vec2(op.z * 46.0, op.y * 60.0); s.x += 0.5 * mod(floor(s.y), 2.0); float sc = smoothstep(0.62, 0.35, length(fract(s) - vec2(0.35, 0.5))); // scales
	vec3 c = pow(max(COLOR.rgb, 0.0), vec3(2.2)) * mix(0.6, 1.4, g) * mix(0.65, 1.2, sc); ALBEDO = c * (1.0 + 2.5 * caustic(grain, wp)); METALLIC = 0.35 * sc; ROUGHNESS = mix(0.5, 0.22, sc); SPECULAR = 0.7; BACKLIGHT = c * COLOR.a * 0.6;
	EMISSION = c * UV2.y * 1.2 + vec3(0.1, 0.8, 1.0) * mood * smoothstep(0.03, 0.0, abs(op.y - 0.01)) * 0.7; if (!FRONT_FACING) NORMAL = -NORMAL;
}
