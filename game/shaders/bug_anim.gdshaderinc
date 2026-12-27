// Moves legs, wings, jaws and feelers in the shader, so a hundred bugs cost almost nothing.
uniform vec3 piv[18];
uniform vec3 knee[4];   // where each right leg bends
uniform int mode = 0; // 0 beetle/walker, 1 butterfly, 2 crawler, 3 wasp/dragonfly, 4 mantis
instance uniform float phase = 0.0;
instance uniform float walk = 0.0;
instance uniform float open = 0.0;
instance uniform float bite = 0.0;

vec3 rx(vec3 v, float a) { float s = sin(a), c = cos(a); return vec3(v.x, c * v.y - s * v.z, s * v.y + c * v.z); }
vec3 ry(vec3 v, float a) { float s = sin(a), c = cos(a); return vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z); }
vec3 rz(vec3 v, float a) { float s = sin(a), c = cos(a); return vec3(c * v.x - s * v.y, s * v.x + c * v.y, v.z); }

void animate(inout vec3 v, inout vec3 n, int id, float w, float t) {
	if (mode == 2) {
		float k = max(0.0, sin(v.z * 1.5 + phase * 0.5)) * walk;
		if (id < 16) v.y += k * 0.22 * smoothstep(-0.2, 1.0, v.y);
	}
	v.y += (sin(phase * 2.0) * 0.5 + 0.5) * walk * 0.035 * (id > 8 || id == 0 ? 1.0 : 0.0); v *= 1.0 + (id == 0 ? sin(t * 2.1) * 0.008 * smoothstep(0.0, 1.5, v.z) : 0.0); // the body rises with every step, the belly breathes
	if (id == 0) return;
	vec3 p = piv[id]; v -= p;
	float side = (id % 2 == 1) ? 1.0 : -1.0;
	if (id <= 8) {
		int k = (id - 1) / 2; float tuck = open * (mode == 3 ? 0.35 : 0.9);
		float u = fract(phase / TAU + 0.5 * float((k + (id - 1) % 2) % 2) + float(k) * 0.03); const float ST = 0.62; // three feet stand while three move
		float s = u < ST ? 1.0 - 2.0 * u / ST : -1.0 + 2.0 * smoothstep(0.0, 1.0, (u - ST) / (1.0 - ST)); float up = (u < ST ? 0.0 : sin(PI * (u - ST) / (1.0 - ST))) * walk;
		float fid = max(0.0, sin(t * 0.9 + float(id) * 2.4) - 0.93) * 6.0 * (1.0 - walk) * (1.0 - open); // now and then a leg moves while it rests
		vec3 kn = vec3(knee[k].x * side, knee[k].yz) - p; float kw = smoothstep(0.92, 1.12, w); float fold = -side * (up * 0.42 + tuck * 0.75 + fid * 0.4 - s * s * 0.10 * walk);
		v = mix(v, kn + rz(v - kn, fold), kw); n = mix(n, rz(n, fold), kw); float toe = smoothstep(1.95, 2.15, w) * (up - fid); v.y -= toe * 0.02;
		float sw = side * s * 0.36 * walk - side * tuck * 0.5 + side * fid * 0.15, li = side * (up * 0.40 + fid * 0.3 + tuck * 0.35 - s * s * 0.03 * walk);
		v = ry(rz(v, li), sw); n = ry(rz(n, li), sw);
	} else if (id <= 12) {
		bool hind = id > 10;
		if (mode == 1) {
			float f = sin(t * mix(3.0, 13.0, open) - (hind ? 0.35 : 0.0)) * mix(0.25, 0.95, open) + mix(0.95, 0.25, open);
			v = rz(v, side * f); n = rz(n, side * f);
		} else if (hind && mode != 3) {
			float a = side * open * 0.95, u = -open * 0.75;
			v = ry(rx(v, u), a); n = ry(rx(n, u), a);
		} else {
			float f = side * (sin(t * 95.0 + (hind ? 1.2 : 0.0)) * 0.75 * (0.25 + w) + 0.25) * open, b = -side * (1.0 - open) * 1.3;
			v = ry(rz(v, f), b); n = ry(rz(n, f), b);
		}
	} else if (id <= 14) {
		if (mode == 4) { float a = -bite * 1.1 + sin(t * 1.3) * 0.04; v = rx(v, a); n = rx(n, a); }
		else { float a = side * (bite * 0.55 + sin(t * 3.0) * 0.03); v = ry(v, a); n = ry(n, a); }
	} else if (id == 16) {
		float a = sin(t * 1.1) * 0.06; v = ry(v, a); n = ry(n, a);
	} else {
		vec3 d = vec3(sin(t * 2.7 + float(id)), sin(t * 3.4 + float(id) * 2.0), 0.0) * 0.16;
		v = rx(ry(v, d.x), d.y); n = rx(ry(n, d.x), d.y);
	}
	v += p;
}
