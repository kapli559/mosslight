shader_type sky;
uniform sampler2D day : source_color, filter_linear, repeat_enable;
uniform sampler2D dusk : source_color, filter_linear, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float cloud = 0.0;  // rain clouds
uniform float cold = 0.0;
uniform float moon = 0.0;   // the night sky with a moon
uniform float low = 0.0;    // sunrise and sunset
uniform float dark = 0.0;   // 0 forest and meadow, 1 twilight forest
void sky() {
	vec3 a = textureLod(day, SKY_COORDS, 0.0).rgb, b = textureLod(dusk, SKY_COORDS, 0.0).rgb;
	float up = EYEDIR.y; vec3 blue = mix(vec3(0.95, 0.8, 0.6), vec3(0.24, 0.45, 0.85), smoothstep(0.0, 0.6, up));
	vec2 q = EYEDIR.xz / (abs(up) + 0.18); float c = smoothstep(0.42, 0.75, texture(grain, q * 0.09 + TIME * 0.0006).r * 0.65 + texture(grain, q * 0.31 - TIME * 0.001).r * 0.35);
	vec3 clear = mix(blue, vec3(1.25, 1.12, 0.98), c * 0.85);
	vec3 d = mix(min(a, vec3(6.0)) * vec3(1.0, 0.95, 0.82), clear, smoothstep(0.08, 0.42, up));
	float l = dot(b, vec3(0.33)); vec3 night = mix(vec3(0.22, 0.32, 0.44), vec3(0.09, 0.15, 0.3), smoothstep(0.0, 0.7, up)) + vec3(0.2, 0.26, 0.4) * min(l, 1.5) * 0.3;
	float st = step(0.9965, fract(sin(dot(floor(SKY_COORDS * vec2(900.0, 450.0)), vec2(12.9898, 78.233))) * 43758.5453)); night += st * smoothstep(0.15, 0.5, up) * mix(0.8, 2.0, moon);
	float md = LIGHT0_ENABLED ? dot(EYEDIR, LIGHT0_DIRECTION) : -1.0; if (moon > 0.0) night += moon * (vec3(0.9, 0.96, 1.1) * (smoothstep(0.99905, 0.99925, md) * mix(0.55, 1.1, texture(grain, EYEDIR.xz * 7.0).r) * 14.0 + pow(max(md, 0.0), 260.0) * 1.2) + vec3(0.3, 0.42, 0.7) * pow(max(md, 0.0), 12.0) * 0.14);
	if (LIGHT0_ENABLED) d += LIGHT0_COLOR * pow(max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0), 900.0) * 14.0 + LIGHT0_COLOR * pow(max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0), 24.0) * 0.22;
	float cl = texture(grain, q * 0.13 + TIME * 0.0016).r * 0.6 + texture(grain, q * 0.05 - TIME * 0.0009).r * 0.4; vec3 grey = mix(vec3(0.5, 0.55, 0.57), vec3(0.24, 0.28, 0.31), smoothstep(0.35, 0.65, cl)); d = mix(d, grey * mix(0.8, 1.1, smoothstep(0.5, 0.0, up)), cloud); d = mix(d, mix(vec3(0.75, 0.8, 0.88), vec3(0.4, 0.55, 0.78), smoothstep(0.0, 0.7, up)) * mix(0.9, 1.15, c), cold * 0.6 * (1.0 - cloud));
	d = mix(d, mix(vec3(1.35, 0.6, 0.26), vec3(0.42, 0.34, 0.55), smoothstep(-0.05, 0.55, up)) * (0.55 + 0.9 * pow(max(md, 0.0), 3.0) + c * 0.25), low * 0.8 * (1.0 - cloud));
	COLOR = mix(d, night * (1.0 - cloud * 0.35), dark);
}
