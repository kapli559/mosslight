// Weather and seasons, shared by everything that stands outside.
global uniform float wetness;  // rain on every surface
global uniform float snow;
global uniform float autumn;
global uniform float spring;
global uniform float mood;     // 1 = twilight forest
global uniform vec4 player_pos;
global uniform vec4 thump;     // xyz: where something hit or landed, w: how strong
const vec3 SNOW = vec3(0.8, 0.87, 0.95);
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 season_leaf(vec3 c, float r) {
	float l = dot(c, vec3(0.3, 0.55, 0.15)); float green = smoothstep(0.0, 0.3, (c.g - max(c.r * 0.9, c.b)) / (l + 0.005));
	c = mix(c, l * mix(vec3(0.42, 1.62, 0.22), vec3(0.75, 1.55, 0.18), r) * 1.12, smoothstep(-0.12, 0.25, (c.g - max(c.r * 0.9, c.b)) / (l + 0.005)) * 0.62 * (1.0 - autumn) * (1.0 - snow)); // rich summer green
	vec3 fall = l * mix(vec3(2.2, 1.25, 0.2), mix(vec3(2.5, 0.7, 0.12), vec3(1.9, 0.3, 0.1), smoothstep(0.6, 0.95, r)), smoothstep(0.2, 0.55, r));
	c = mix(c, fall, green * smoothstep(r * 0.5, r * 0.5 + 0.5, autumn) * 0.92); c *= mix(vec3(1.0), vec3(1.1, 1.25, 0.8), spring * green);
	return mix(c, mix(vec3(l), c, 0.4) * vec3(0.95, 0.97, 1.05), snow * 0.75);
}
float snow_at(float up, float y, float g) { return snow * smoothstep(0.2, 0.6, up + (g - 0.5) * 0.9) * step(-60.0, y); }
float caustic(sampler2D t, vec3 p) { // light nets on the lake floor
	if (p.y > -0.4 || p.y < -60.0) return 0.0;
	vec2 q = p.xz * 0.05 + p.y * 0.01; float a = texture(t, q + TIME * vec2(0.011, 0.007)).r, b = texture(t, q * 1.37 - TIME * vec2(0.009, 0.012) + 0.4).r;
	return smoothstep(0.075, 0.0, abs(a - b)) * exp(p.y * 0.045);
}
