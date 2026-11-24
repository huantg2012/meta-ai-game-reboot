shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;

uniform vec2 footprint = vec2(15.0, 10.0);
varying vec2 location;

void vertex() {
	location = VERTEX.xz;
}

void fragment() {
	vec2 ellipse = location / footprint;
	float reach = length(ellipse);
	float edge = 1.0 - smoothstep(0.74, 1.11, reach);
	float contact = 1.0 - smoothstep(0.13, 0.60, reach);
	vec2 tile = abs(fract(location * 0.50 + 0.50) - 0.50);
	float ruled = step(0.489, max(tile.x, tile.y));
	float band = (1.0 - smoothstep(0.009, 0.026, abs(reach - 0.72))) * 0.45;
	vec3 color = mix(vec3(0.085, 0.134, 0.169), vec3(0.035, 0.061, 0.093), contact);
	color += (ruled * 0.42 + band) * vec3(0.024, 0.044, 0.052);
	// Transparent cutaway in front of the descending purple spindles.
	float aperture = length((location - vec2(2.65,3.0)) / vec2(4.25,2.05));
	ALBEDO = color;
	ALPHA = edge * 0.80 * mix(0.10,1.0,smoothstep(0.72,1.27,aperture));
}
