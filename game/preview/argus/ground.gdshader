shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;

uniform vec2 footprint = vec2(15.0, 10.0);
uniform vec4 rack_shadow;
uniform bool suspended_racks = false;
uniform vec2 contact_weight = vec2(1.0);
varying vec2 location;

void vertex() {
	location = VERTEX.xz * (footprint * 1.14);
}

float foot_shadow(vec2 center, vec2 extent) {
	vec2 offset = abs(location - center) - extent;
	return 1.0 - smoothstep(-0.22, 0.78, length(max(offset, vec2(0.0))) + min(max(offset.x, offset.y), 0.0));
}

void fragment() {
	vec2 ellipse = location / footprint;
	float reach = length(ellipse);
	float edge = 1.0 - smoothstep(0.74, 1.11, reach);
	float contact = 1.0 - smoothstep(0.13, 0.60, reach);
	vec2 tile = abs(fract(location * 0.50 + 0.50) - 0.50);
	float ruled = step(0.489, max(tile.x, tile.y));
	vec3 color = mix(vec3(0.085, 0.134, 0.169), vec3(0.052, 0.081, 0.112), contact);
	color += ruled * 0.42 * vec3(0.024, 0.044, 0.052);
	float rack = suspended_racks
		? (1.0 - smoothstep(0.0, 1.1, length((location - rack_shadow.xy) / max(rack_shadow.zw, vec2(1.0))))) * 0.58
		: foot_shadow(rack_shadow.xy, rack_shadow.zw);
	rack *= contact_weight.x;
	float deck = foot_shadow(vec2(0.48, 1.51), vec2(4.25, 0.56)) * contact_weight.y;
	color = mix(color, vec3(0.020, 0.038, 0.062), max(rack, deck * 0.8) * 0.64);
	// Transparent cutaway in front of the descending purple spindles.
	float aperture = length((location - vec2(2.65,3.0)) / vec2(4.25,2.05));
	ALBEDO = color;
	ALPHA = edge * 0.80 * mix(0.10,1.0,smoothstep(0.72,1.27,aperture));
}
