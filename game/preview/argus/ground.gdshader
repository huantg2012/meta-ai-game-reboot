shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;

varying vec2 location;

void vertex() {
	location = VERTEX.xz;
}

void fragment() {
	float reach = length(location / vec2(8.0, 5.7));
	float edge = 1.0 - smoothstep(0.62, 1.28, reach);
	float contact = 1.0 - smoothstep(0.22, 0.83, reach);
	vec2 tile = abs(fract(location * 0.50 + 0.50) - 0.50);
	float ruled = step(0.486, max(tile.x, tile.y)) * edge;
	vec3 color = mix(vec3(0.12, 0.18, 0.23), vec3(0.041, 0.061, 0.092), contact);
	color += ruled * vec3(0.035, 0.055, 0.060);
	ALBEDO = color;
	ALPHA = edge * 0.84;
}
