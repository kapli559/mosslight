shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alb2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 op; varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL; TANGENT = normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0)) + 0.001); BINORMAL = cross(NORMAL, TANGENT); }
vec4 tri(sampler2D t, vec3 p, vec3 w) { return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z; }
void fragment() {
	vec3 w = pow(abs(on), vec3(5.0)); w /= w.x + w.y + w.z + 1e-5; vec3 p = op / 9.0;
	float g = tri(grain, op * 0.02, w).r, g2 = tri(grain, op * 0.09, w).r;
	vec3 c = mix(tri(alb, p, w).rgb, tri(alb2, p * 0.6, w).rgb * 0.8, smoothstep(0.4, 0.6, g)); vec3 a = tri(arm, p, w).rgb;
	float l = dot(COLOR.rgb, vec3(1.0)) / 0.72; ALBEDO = mix(vec3(dot(c, vec3(0.33))), c, 0.42) * vec3(0.95, 0.9, 0.82) * l * mix(0.6, 1.25, g2); AO = a.r; ROUGHNESS = mix(a.g, 0.35, smoothstep(0.6, 0.75, g2)); SPECULAR = 0.35;
	vec3 n = tri(nrm, p, w).rgb; NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.6;
}
