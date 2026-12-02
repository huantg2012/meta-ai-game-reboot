shader_type spatial;
render_mode unshaded, cull_back;
// Looking across the edge of the event horizon reveals the narrow photon rim.
void fragment() {
	float edge = 1.0 - max(0.0, dot(normalize(NORMAL), normalize(VIEW)));
	float rim = smoothstep(0.63, 0.90, edge);
	float corona = smoothstep(0.48, 0.87, edge);
	ALBEDO = mix(vec3(0.012, 0.008, 0.020), vec3(0.11, 0.035, 0.085), corona);
	ALBEDO += rim * vec3(0.88, 0.33, 0.105);
}
