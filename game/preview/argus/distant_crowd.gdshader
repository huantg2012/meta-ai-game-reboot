shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://preview/argus/crowd_salute.gdshaderinc"
#include "res://preview/argus/crowd_colors.gdshaderinc"

uniform float phase_time;
uniform float travel_time;
uniform vec2 inner_radius = vec2(9.0, 7.0);
uniform vec2 ring_width = vec2(3.8, 2.9);
uniform int falling_from = 2600;
uniform int unit_kind = 0;
uniform float falling_since;
varying vec3 dye;

void vertex() {
	float lane = INSTANCE_CUSTOM.y;
	float seed = INSTANCE_CUSTOM.z;
	float direction = mix(1.0, -1.0, step(0.54, seed));
	float angle = TAU * INSTANCE_CUSTOM.x + travel_time * (0.12 + seed * 0.105) * direction;
	vec2 wave = vec2(cos(angle), sin(angle));
	float ripple = 0.54 * sin(3.0 * angle + 0.25) + 0.41 * sin(7.0 * angle + seed * TAU);
	ripple += 0.31 * sin(5.0 * angle - travel_time * 0.17 + lane * 7.0);
	vec2 center = wave * (inner_radius + ring_width * lane + vec2(1.0, 0.73) * ripple);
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
	dye = COLOR.rgb;
	if (unit_kind == 0) {
		if (COLOR.a < 0.75) {
			float hair_seed = fract(INSTANCE_CUSTOM.x * 17.31 + seed * 7.7);
			dye = natural_hair(hair_seed) * max(COLOR.r, max(COLOR.g, COLOR.b));
		} else if (COLOR.a < 0.94) {
			dye = crowd_cloth(mod(floor(seed * 47.0), 4.0)) * crowd_light(NORMAL);
		}
		dye *= mix(1.0, 0.86, lane);
	} else if (unit_kind == 1) {
		dye = mix(vec3(0.23,0.42,0.47),vec3(0.48,0.69,0.75),head);
	} else {
		dye = mix(vec3(0.32,0.27,0.46),vec3(0.68,0.55,0.76),head);
	}
}

void fragment() {
	ALBEDO = dye;
}
