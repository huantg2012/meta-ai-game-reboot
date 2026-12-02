// The front and back use the same optical coordinates. load contains two
// fractions of installed capacity: subscribers, then subscribers plus research.
vec3 eye_surface(vec3 p, vec3 enamel, vec2 load) {
	float depth = abs(p.z);
	vec2 uv = vec2(p.x / 0.58, (p.y - 0.105 * depth) / 0.86);
	float radius = length(uv);
	float face = smoothstep(0.07, 0.32, depth);
	float metal = clamp(dot(enamel, vec3(0.25, 0.56, 0.19)), 0.0, 1.0);
	vec3 sclera = mix(vec3(0.46, 0.53, 0.52), vec3(0.87, 0.88, 0.82),
			smoothstep(0.02, 0.47, depth)) * (0.69 + 0.31 * metal);
	if (radius >= 1.07 || face <= 0.0) {
		return sclera;
	}

	// On each scanline, measure only the iris between the slit and the limbus.
	// Both halves then show the same fractions, including at low occupancy.
	float tip = abs(uv.y);
	float slit_width = 0.215 * max(0.0, 1.0 - pow(tip / 0.92, 1.48));
	float row_width = sqrt(max(0.0, 1.0 - uv.y * uv.y));
	float rank = clamp((abs(uv.x) - slit_width) / max(row_width - slit_width, 0.001), 0.0, 1.0);
	float service = 0.0;
	float research = 0.0;
	if (load.x > 0.0) {
		service = load.x >= 1.0 ? 1.0 : 1.0 - smoothstep(load.x - 0.006, load.x + 0.006, rank);
	}
	float locked = max(0.0, load.y - load.x);
	if (locked > 0.0) {
		research = locked >= 1.0 ? 1.0 : smoothstep(1.0 - locked - 0.006, 1.0 - locked + 0.006, rank);
	}

	float angle = atan(uv.y, uv.x + 0.0001);
	float fibre = 0.5 + 0.5 * sin(21.0 * angle + 1.9 * sin(5.0 * angle) + 2.4 * radius);
	float fine = 0.5 + 0.5 * sin(37.0 * angle - 3.0 * radius + 1.2 * sin(8.0 * angle));
	float light = clamp(0.38 + 0.26 * (1.0 - radius) + 0.22 * fibre + 0.14 * fine, 0.0, 1.0);
	vec3 off = vec3(0.18, 0.19, 0.20) * (0.72 + 0.42 * metal + 0.17 * fibre);
	vec3 gold = mix(vec3(0.83, 0.33, 0.035), vec3(1.0, 0.87, 0.25), light);
	vec3 violet = mix(vec3(0.46, 0.15, 0.83), vec3(0.89, 0.59, 1.0), light);
	vec3 iris = mix(off, gold * (0.80 + 0.32 * metal), service);
	iris = mix(iris, violet * (0.80 + 0.32 * metal), research);
	vec3 surface = mix(sclera, vec3(0.115, 0.12, 0.13), face * (1.0 - smoothstep(1.0, 1.07, radius)));
	surface = mix(surface, iris, face * (1.0 - smoothstep(0.985, 1.01, radius)));
	float pupil = (1.0 - smoothstep(-0.008, 0.009, abs(uv.x) - slit_width))
			* (1.0 - smoothstep(0.89, 0.93, tip)) * face;
	return mix(surface, vec3(0.026, 0.024, 0.032) * (0.86 + 0.22 * metal), pupil);
}
