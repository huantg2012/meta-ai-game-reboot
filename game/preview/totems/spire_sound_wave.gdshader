shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

// Coordinates are measured in maximum wave radii. Every crest propagates
// at the same speed; the higher bell emits more closely spaced crests.
uniform float elapsed = 0.0;
uniform float period = 0.58;
uniform float tail = 1.0;
uniform vec4 bell_color : source_color;
const float TRAVEL = 1.40;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float emitted_at = elapsed - TRAVEL * r;
	float cycle = floor(emitted_at / period + 0.5);
	float distance_to_crest = abs(emitted_at - cycle * period) / TRAVEL;
	float aa = max(fwidth(r), 0.003);
	float line = 1.0 - smoothstep(0.009, 0.009 + aa, distance_to_crest);
	float bloom = exp(-distance_to_crest * 57.0);
	float amplitude = exp(-0.23 * max(cycle, 0.0)) * (1.0 - smoothstep(0.54, 0.99, r));
	if (cycle < 0.0 || cycle >= 5.0) { amplitude = 0.0; }

	float source = exp(-r * 49.0) * (0.55 + 0.45*cos(6.2831853*elapsed/period));
	float wave = amplitude * (line + 0.38*bloom);
	ALBEDO = bell_color.rgb * (wave + source) + vec3(0.32) * (amplitude * line + source);
	ALPHA = tail;
}
