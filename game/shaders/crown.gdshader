shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;
// Treetops high above: hundreds of them overlap, so this is as cheap as it can be.
#include "season.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.9, 1.0, 0.7);
varying float rnd; varying vec3 wp;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; rnd = hash(floor(o.xz * 3.0)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX.x += sin(TIME * 0.6 + rnd * 6.0) * 1.5; }
void fragment() {
	vec4 t = texture(albedo_tex, UV); ALPHA = t.a * (1.0 + max(0.0, textureQueryLod(albedo_tex, UV).y) * 0.22); ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 c = season_leaf(t.rgb * tint * mix(0.75, 1.15, rnd), rnd); float sn = snow * 0.7 * step(0.35, hash(floor(UV * 14.0)));
	ALBEDO = mix(c, SNOW, sn); ROUGHNESS = 1.0; BACKLIGHT = c * 1.4 * (1.0 - sn);
}
