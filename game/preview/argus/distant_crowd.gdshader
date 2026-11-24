shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://preview/argus/crowd_salute.gdshaderinc"

uniform float phase_time;
uniform float travel_time;
uniform vec2 inner_radius = vec2(9.0, 7.0);
uniform vec2 ring_width = vec2(3.8, 2.9);
uniform int falling_from = 2600;
uniform int unit_kind = 0;
uniform int bands = 1;
uniform float falling_since;
varying vec3 cloth;
varying float hair_mask;
varying vec3 hair_color;

vec3 natural_hair(float seed) {
	if (seed < 0.38) return vec3(0.075, 0.055, 0.05);
	if (seed < 0.68) return vec3(0.18, 0.105, 0.07);
	if (seed < 0.83) return vec3(0.32, 0.20, 0.12);
	if (seed < 0.91) return vec3(0.70, 0.52, 0.28);
	if (seed < 0.96) return vec3(0.47, 0.21, 0.10);
	return vec3(0.62, 0.61, 0.56);
}

void vertex() {
	float lane = INSTANCE_CUSTOM.y;
	if (unit_kind == 1) lane = mix(0.22, 0.77, lane);
	if (unit_kind == 2) lane = mix(0.52, 0.98, lane);
	float radial = lane;
	if (bands > 1) {
		float packed_lane = lane * float(bands);
		radial = (floor(packed_lane) + mix(0.10,0.68,fract(packed_lane))) / float(bands);
	}
	float seed = INSTANCE_CUSTOM.z;
	hair_mask = unit_kind == 0 ? 1.0 - step(0.75, COLOR.a) : 0.0;
	hair_color = natural_hair(fract(INSTANCE_CUSTOM.x * 17.31 + seed * 7.7)) * COLOR.r;
	float direction = mix(1.0, -1.0, step(0.54, lane));
	float angle = TAU * INSTANCE_CUSTOM.x + travel_time * (0.12 + seed * 0.105) * direction;
	vec2 wave = vec2(cos(angle), sin(angle));
	float ripple = 0.44 * sin(5.0 * angle + lane * 10.0) + 0.18 * sin(11.0 * angle);
	vec2 center = wave * (inner_radius + ring_width * radial + ripple);
	float stride = max(0.0, sin(travel_time * 6.3 + seed * TAU));
	float head = smoothstep(0.43, 0.6, VERTEX.y);
	VERTEX = salute_pose(VERTEX, center, 0.0, INSTANCE_CUSTOM.xz);
	VERTEX *= mix(0.33, 0.59, INSTANCE_CUSTOM.w);
	float rain = 0.0;
	if (INSTANCE_ID >= falling_from) {
		float fall = clamp((phase_time - falling_since - lane * 0.42) / (0.92 + seed * 0.61),0.0,1.0);
		rain = (1.7 + seed * 2.85) * (1.0 - fall * fall);
	}
	VERTEX += vec3(center.x - rain * (seed - 0.3) * 0.3, -1.65 + 0.05 * stride + rain, center.y);
	vec3 ocean = mix(vec3(0.20, 0.39, 0.39), vec3(0.34, 0.62, 0.51), seed);
	vec3 amber = mix(vec3(0.27, 0.39, 0.52), vec3(0.63, 0.48, 0.31), seed);
	cloth = (mix(ocean, amber, step(0.58, fract(seed*3.41))) + 0.11 * head) * mix(1.0, 0.71, lane);
	if (unit_kind == 1) cloth = mix(vec3(0.23,0.42,0.47),vec3(0.48,0.69,0.75),head);
	if (unit_kind == 2) cloth = mix(vec3(0.32,0.27,0.46),vec3(0.68,0.55,0.76),head);
}

void fragment() {
	ALBEDO = mix(cloth, hair_color, hair_mask);
}
