shader_type spatial;
render_mode cull_disabled, unshaded;
// only the shadow of treetops and branches: the full leaf shader cost 6 ms a frame here
uniform sampler2D albedo_tex : filter_linear_mipmap, repeat_enable;
global uniform float wind_power;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 off = vec3(sin(TIME * 1.35 + wp.x * 0.06), 0.0, cos(TIME * 1.1 + wp.z * 0.07)) * wind_power * 0.7; // the spots of light keep moving
	VERTEX += (off * mat3(MODEL_MATRIX)) / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
}
void fragment() { ALPHA = textureLod(albedo_tex, UV, 2.5).a; ALPHA_SCISSOR_THRESHOLD = 0.45; }
