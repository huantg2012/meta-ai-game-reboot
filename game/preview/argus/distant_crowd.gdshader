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
	// Each representative keeps its baseline pace while the local rhythm ebbs and surges.
	float frequency = mix(0.32, 0.69, INSTANCE_CUSTOM.w);
	float tempo = travel_time * frequency + seed * TAU;
	float cycle = sin(tempo);
	float variation = mix(0.33, 0.97, lane);
	float clock = travel_time + variation * cycle / frequency;
	float angle = TAU * INSTANCE_CUSTOM.x + clock * (0.091 + seed * 0.16) * direction;
	vec2 wave = vec2(cos(angle), sin(angle));
	float ripple = 0.50 * sin(3.0 * angle + 0.25) + 0.36 * sin(7.0 * angle + seed * TAU) + 0.34 * cycle;
	vec2 center = wave * (inner_radius + ring_width * lane + vec2(1.0, 0.73) * ripple);
	float cadence = smoothstep(0.04, 0.70, 1.0 + variation * cos(tempo));
	float stride = max(0.0, sin(travel_time * (4.8 + seed * 2.7) + seed * TAU)) * cadence;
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
