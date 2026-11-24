shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

// Two reflected softboxes give the envelope a readable curvature even with
// only a few pixels of shell around the opaque cathode. The front stays clear.
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 r = reflect(-v, n);
	float grazing = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float rim = smoothstep(0.29, 0.96, grazing);
	float strip = 1.0 - smoothstep(0.046, 0.13, abs(r.x + 0.66 - 0.15 * r.y));
	strip *= smoothstep(-0.29, 0.16, r.y) * smoothstep(-0.26, 0.25, r.z);
	float glint = smoothstep(0.94, 0.985, dot(r, normalize(vec3(0.51, 0.65, 0.56))));
	float silver = max(strip, glint * 0.72);
	ALBEDO = mix(vec3(0.48, 0.46, 0.72), vec3(0.90, 0.85, 1.0), max(rim * 0.83, silver));
	ALPHA = 0.14 + rim * 0.51 + silver * 0.48;
}
