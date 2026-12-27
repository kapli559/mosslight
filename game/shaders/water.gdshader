shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;
#include "season.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D wave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp; varying vec2 flow;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; flow = COLOR.rg * 2.0 - 1.0; }
float lin(vec2 uv, mat4 ip) { vec4 v = ip * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0); return -v.z / v.w; }
vec3 waves(vec2 p, vec2 f, float t) {
	float a = fract(t), b = fract(t + 0.5); float k = abs(a * 2.0 - 1.0);
	return mix(texture(wave_n, p - f * a).rgb, texture(wave_n, p + 0.37 - f * b).rgb, k);
}
void fragment() {
	float sp = length(flow); vec2 dr = vec2(0.02, 0.013) * TIME; float t = TIME * 0.45;
	vec3 n = waves(wp.xz * 0.045 + dr * (1.0 - sp), flow * 0.5, t) * 0.5 + waves(wp.xz * 0.16 - dr * 1.7 * (1.0 - sp), flow * 0.9, t * 1.3) * 0.32 + texture(wave_n, wp.xz * 0.5 + dr * 4.0).rgb * 0.18;
	n = n * 2.0 - 1.0; float str = mix(0.16, 0.42, clamp(sp, 0.0, 1.0));
	float pd = distance(wp.xz, player_pos.xz); // rings around the swimming player
	if (abs(player_pos.y - wp.y) < 2.5 && pd < 9.0) n.xy += normalize(wp.xz - player_pos.xz + 0.001) * sin(pd * 4.0 - TIME * 7.0) * 0.5 * smoothstep(9.0, 0.5, pd);
	if (wetness > 0.02 && VERTEX.z > -70.0) for (int i = 0; i < 3; i++) { // rings of the raindrops
		vec2 q = wp.xz * (0.55 + float(i) * 0.23) + float(i) * 3.7; vec2 ce = floor(q); float h = hash(ce + floor(TIME * 1.1 + hash(ce) * 7.0)); vec2 o = fract(q) - 0.3 - 0.4 * vec2(h, fract(h * 13.0)); float rt = fract(TIME * 1.1 + hash(ce) * 7.0), l = length(o);
		n.xy += normalize(o + 0.001) * sin((l - rt * 0.45) * 46.0) * smoothstep(0.1, 0.0, abs(l - rt * 0.45)) * (1.0 - rt) * 2.2 * step(h, wetness);
	}
	vec3 wn = normalize(vec3(n.x * str, 1.0, n.y * str)); vec3 vn = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); if (!FRONT_FACING) vn = -vn;
	float d0 = lin(SCREEN_UV, INV_PROJECTION_MATRIX) + VERTEX.z; vec2 off = wn.xz * 0.055 * clamp(d0 * 0.4, 0.0, 1.0); vec2 ruv = SCREEN_UV + off; float d1 = lin(ruv, INV_PROJECTION_MATRIX) + VERTEX.z;
	if (d1 < 0.0) { ruv = SCREEN_UV; d1 = d0; }
	vec3 bed = textureLod(screen, ruv, 0.0).rgb; vec3 deep = mix(vec3(0.012, 0.045, 0.035), vec3(0.008, 0.012, 0.035), mood);
	vec3 body = mix(bed * mix(vec3(1.0), vec3(0.62, 0.86, 0.72), clamp(d1 * 0.4, 0.0, 1.0)), deep, 1.0 - exp(-max(d1, 0.0) * 0.17));
	float fres = 0.02 + 0.98 * pow(1.0 - max(dot(vn, VIEW), 0.0), 5.0); if (!FRONT_FACING) fres *= 0.3;
	// screen-space reflection of the forest
	vec3 r = reflect(-VIEW, vn); vec3 hit = vec3(0.0); float ok = 0.0; vec3 p = VERTEX; float st = 1.2;
	if (FRONT_FACING && fres > 0.03) for (int i = 0; i < 26; i++) {
		p += r * st; st *= 1.2; vec4 q = PROJECTION_MATRIX * vec4(p, 1.0); vec2 u = q.xy / q.w * 0.5 + 0.5; if (q.w < 0.0 || u.x < 0.0 || u.x > 1.0 || u.y < 0.0 || u.y > 1.0) break;
		float dz = -p.z - lin(u, INV_PROJECTION_MATRIX); if (dz > 0.0 && dz < st * 2.5 + 2.0) { hit = textureLod(screen, u, 1.0).rgb; vec2 e = smoothstep(vec2(0.0), vec2(0.12), u) * smoothstep(vec2(1.0), vec2(0.88), u); ok = e.x * e.y; break; }
	}
	float fo = texture(grain, wp.xz * 0.22 - flow * fract(t) * 0.5 + dr * 2.0).r; float foam = smoothstep(0.9, 0.0, d0) * smoothstep(0.42, 0.62, fo) * 0.45 + smoothstep(0.55, 0.9, sp) * smoothstep(0.6, 0.78, fo) * 0.22;
	if (!FRONT_FACING) { // the sky seen from below: a bright window straight above, a mirror around it
		float c0 = dot(vn, VIEW); float win = smoothstep(0.6, 0.72, c0); vec3 up = textureLod(screen, SCREEN_UV + wn.xz * 0.12, 1.0).rgb; body = mix(mix(vec3(0.02, 0.13, 0.12), vec3(0.01, 0.03, 0.09), mood) * (0.8 + 1.6 * smoothstep(0.02, 0.25, abs(n.x + n.y))), up * vec3(0.75, 1.0, 0.95), win); fres = 0.0; ok = 0.0; foam = 0.0;
	}
	float ice = snow * smoothstep(3.2, 0.4, d0 + fo * 2.5) * step(0.0, d0); foam = max(foam, ice * 0.9);
	ALBEDO = mix(vec3(0.5, 0.56, 0.52), vec3(0.8, 0.88, 0.95), snow) * foam; EMISSION = body * (1.0 - fres * ok) * (1.0 - foam) * (1.0 - fres * 0.5) + hit * fres * ok;
	NORMAL = vn; ROUGHNESS = mix(0.04, 0.6, foam); SPECULAR = mix(0.5, 0.05, ok); METALLIC = 0.0; ALPHA = FRONT_FACING ? smoothstep(0.0, 0.12, d0) : 1.0;
}
