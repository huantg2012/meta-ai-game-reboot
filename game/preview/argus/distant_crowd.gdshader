shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float phase_time;
uniform vec2 inner_radius = vec2(9.0, 7.0);
uniform vec2 ring_width = vec2(3.8, 2.9);
uniform int falling_from = 2600;
uniform float falling_since;
varying vec3 cloth;

void vertex() {
	float lane = INSTANCE_CUSTOM.y;
	float seed = INSTANCE_CUSTOM.z;
	float direction = mix(1.0, -1.0, step(0.54, lane));
	float angle = TAU * INSTANCE_CUSTOM.x + phase_time * (0.12 + seed * 0.105) * direction;
	vec2 wave = vec2(cos(angle), sin(angle));
	float ripple = 0.44 * sin(5.0 * angle + lane * 10.0) + 0.18 * sin(11.0 * angle);
	vec2 center = wave * (inner_radius + ring_width * lane + ripple);
	float stride = max(0.0, sin(phase_time * 6.3 + seed * TAU));
	float head = smoothstep(0.43, 0.6, VERTEX.y);
	VERTEX *= mix(0.33, 0.60, INSTANCE_CUSTOM.w);
	float rain = 0.0;
	if (INSTANCE_ID >= falling_from) {
		float fall = clamp((phase_time - falling_since - lane * 0.42) / (0.92 + seed * 0.61),0.0,1.0);
		rain = (1.7 + seed * 2.85) * (1.0 - fall * fall);
	}
	VERTEX += vec3(center.x - rain * (seed - 0.3) * 0.3, -1.65 + 0.05 * stride + rain, center.y);
	vec3 ocean = mix(vec3(0.20, 0.39, 0.39), vec3(0.34, 0.62, 0.51), seed);
	vec3 amber = mix(vec3(0.27, 0.39, 0.52), vec3(0.63, 0.48, 0.31), seed);
	cloth = (mix(ocean, amber, step(0.58, fract(seed*3.41))) + 0.11 * head) * mix(1.0, 0.71, lane);
}

void fragment() {
	ALBEDO = cloth;
}
