shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform vec2 periods;
uniform vec2 clocks;
uniform vec3 other_tip;
uniform float inverse_radius;
uniform float tail = 1.0;
uniform vec4 bell_color : source_color;
varying flat vec3 other_view;
const float TRAVEL = 1.72;

void vertex() {
	other_view = (VIEW_MATRIX * vec4(other_tip, 1.0)).xyz;
}

// A finite train of five ripples. Measure phase from the retarded time:
// both waves propagate at the same speed but have different wavelengths.
float envelope(float radius, float cycles) {
	return (1.0 - smoothstep(0.68, 1.0, radius))
		* smoothstep(-0.045, 0.025, cycles) * (1.0 - smoothstep(4.15, 4.65, cycles))
		* exp(-0.13 * max(cycles, 0.0));
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	// Sample the other billboard at this same screen pixel, even when the
	// ground camera sees the spires at different depths.
	vec2 peer_xy = VERTEX.xy;
	if (PROJECTION_MATRIX[3][3] == 0.0) {
		peer_xy *= other_view.z / min(-0.0001, VERTEX.z);
	}
	float peer_r = length(peer_xy - other_view.xy) * inverse_radius;
	vec2 cycles = (clocks - TRAVEL * vec2(r, peer_r)) / periods;
	float a = envelope(r, cycles.x);
	float b = other_view.z < 0.0 && clocks.y >= 0.0 ? envelope(peer_r, cycles.y) : 0.0;

	float crest_distance = abs(cycles.x - round(cycles.x)) * periods.x / TRAVEL;
	float line = 1.0 - smoothstep(0.010, 0.010 + max(fwidth(r), 0.003), crest_distance);
	float crest = a * (line + 0.34 * exp(-crest_distance * 59.0));

	// Squared resultant amplitude, normalized to the in-phase maximum.
	// Equal opposing waves cancel; either source alone retains its own rings.
	float coupling = 2.0*a*b / max((a+b)*(a+b), 0.00001);
	float phase_match = cos(TAU*(cycles.x - cycles.y));
	float energy = clamp(1.0 - coupling*(1.0-phase_match), 0.0, 1.0);
	float pressure = (a*cos(TAU*cycles.x) + b*cos(TAU*cycles.y)) / max(a+b, 0.0001);
	float bright_band = smoothstep(0.28, 0.94, energy);
	// Apportion the common interference field between the two transparent
	// surfaces. At an antinode the colour beats with the local displacement.
	float interference = min(a,b) * a/max(a+b,0.0001) * bright_band
		* (0.38 + 0.95*pressure*pressure);
	float source = exp(-r*51.0) * (0.65 + 0.35*cos(TAU*clocks.x/periods.x));
	ALBEDO = bell_color.rgb*source + (bell_color.rgb + vec3(0.20))*crest*energy*energy
		+ vec3(1.0,0.79,0.41)*interference;
	ALPHA = tail;
}
