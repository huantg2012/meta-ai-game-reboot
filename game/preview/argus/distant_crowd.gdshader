shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://preview/argus/crowd_salute.gdshaderinc"
#include "res://preview/argus/crowd_colors.gdshaderinc"

uniform float phase_time;
uniform float travel_time;
// Safe venue radius, ellipse aspect, walking pace, and instance lane encoding.
uniform vec4 orbit = vec4(13.75, 0.8, 1.65, 32.0);
// Start time and seconds between instances during the workshop entrance.
uniform vec2 entrance_timing = vec2(-1.0, 0.0);
uniform vec4 fall_profile;
uniform vec4 falling_starts = vec4(65536.0);
uniform int unit_kind = 0;
uniform vec4 falling_times;
uniform vec4 falling_ends;
varying vec3 dye;
varying vec3 block_point;

void vertex() {
	float lane = INSTANCE_CUSTOM.y;
	float seed = INSTANCE_CUSTOM.z;
	float direction = seed < 0.13 ? -1.0 : 1.0;
	float radius = orbit.x + orbit.w * lane;
	float period = 29.0 + 16.0 * INSTANCE_CUSTOM.w;
	float hold = 2.4 + 0.9 * seed;
	float clock = travel_time + period * fract(INSTANCE_CUSTOM.w + 0.75 * seed);
	float local = mod(clock, period);
	// Remove all past and current stops from the distance walked. A stationary
	// worshipper resumes from the same point without a per-instance CPU clock.
	float walking = clock - floor(clock / period) * hold - min(local, hold);
	float pace = orbit.z * (0.88 + 0.24 * seed);
	float phase = TAU * (INSTANCE_CUSTOM.x + float(unit_kind) * 0.381966) + direction * walking * pace / (0.90278 * radius);
	// First harmonic of the ellipse's inverse arc length, accurate to <1%.
	float angle = phase + 0.055 * sin(2.0 * phase);
	vec2 wave = vec2(cos(angle), sin(angle));
	float sway = 0.065 * sin(walking * 0.47 + seed * TAU) + 0.045 * sin(3.0 * angle + INSTANCE_CUSTOM.w * TAU);
	vec2 axes = vec2(1.0, orbit.y);
	vec2 center = wave * axes * (radius + sway);
	float bow = smoothstep(0.0, 0.65, local) * (1.0 - smoothstep(hold - 0.65, hold, local));
	float stride = local >= hold ? max(0.0, sin(walking * (4.8 + seed * 1.5) + seed * TAU)) : 0.0;
	vec2 forward = normalize(vec2(-wave.y, wave.x) * axes) * direction;
	if (bow > 0.0 && salute_age < 0.0) {
		float yaw = atan(forward.x, forward.y);
		vec2 inward = salute_target - center;
		float turn = atan(inward.x, inward.y) - yaw;
		yaw += bow * atan(sin(turn), cos(turn));
		forward = vec2(sin(yaw), cos(yaw));
	}
	float descent = 0.0;
	float span = fall_profile.z + fall_profile.w * seed;
	if (entrance_timing.x >= 0.0) {
		float birth = entrance_timing.x + float(INSTANCE_ID) * entrance_timing.y;
		float fall = clamp((phase_time - birth) / span,0.0,1.0);
		descent = 1.0 - fall * fall;
	} else if (float(INSTANCE_ID) >= falling_starts.x) {
		float index = float(INSTANCE_ID);
		int slot = index >= falling_starts.w ? 3 : (index >= falling_starts.z ? 2 : (index >= falling_starts.y ? 1 : 0));
		if (index < falling_ends[slot]) {
			float fall = clamp((phase_time - falling_times[slot] - lane * 0.42) / span,0.0,1.0);
			descent = 1.0 - fall * fall;
		}
	}
	// Keep the horizontal drift small regardless of starting altitude.
	float rain = (fall_profile.x + fall_profile.y * seed) * descent;
	float drift = descent * (seed - 0.3) * (0.51 + 0.855 * seed);
	vec3 feet = vec3(center.x - drift, -1.65 + 0.05 * stride + rain, center.y);
	float size = mix(0.33, 0.59, INSTANCE_CUSTOM.w);
	mat3 basis = mat3(vec3(forward.y, 0.0, -forward.x), vec3(0.0, 1.0, 0.0), vec3(forward.x, 0.0, forward.y));
	if (salute_age >= 0.0) {
		mat4 salute = salute_transform(center, atan(forward.x, forward.y), INSTANCE_CUSTOM.xz);
		feet.y += salute[3].y * size;
		basis *= mat3(salute);
	} else if (bow > 0.0) {
		float nod = bow * 0.67;
		float height = 1.0 - 0.15 * bow;
		basis *= mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(nod), sin(nod)) * height, vec3(0.0, -sin(nod), cos(nod)));
	}
	vec3 box_center = vec3(UV, UV2.x);
	vec3 eye = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX);
	vec3 toward_eye = eye - (feet + basis * box_center * size);
	vec3 side = step(vec3(0.0), toward_eye * basis) * 2.0 - 1.0;
	vec3 corner = box_center + (VERTEX - box_center) * side;
	float head = smoothstep(0.43, 0.6, corner.y);
	block_point = basis * corner;
	VERTEX = feet + block_point * size;
	dye = COLOR.rgb;
	if (unit_kind == 0) {
		if (COLOR.a < 0.75) {
			float hair_seed = fract(INSTANCE_CUSTOM.x * 17.31 + seed * 7.7);
			dye = natural_hair(hair_seed) * max(COLOR.r, max(COLOR.g, COLOR.b));
		} else if (COLOR.a < 0.94) {
			dye = crowd_cloth(mod(floor(seed * 47.0), 4.0));
		}
		dye *= mix(1.0, 0.86, lane);
	} else if (unit_kind == 1) {
		dye = mix(vec3(0.23,0.42,0.47),vec3(0.48,0.69,0.75),head);
	} else {
		dye = mix(vec3(0.32,0.27,0.46),vec3(0.68,0.55,0.76),head);
	}
}

void fragment() {
	vec3 face = abs(normalize(cross(dFdx(block_point), dFdy(block_point))));
	ALBEDO = dye * (0.72 + dot(face, vec3(0.06, 0.34, 0.18)));
}
