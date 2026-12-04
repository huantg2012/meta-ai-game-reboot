shader_type spatial;
render_mode unshaded, cull_back;

// The same spatial rank is filled from opposite ends by the two loads.
uniform float eye_units = 0.0;
uniform float eye_rank = 0.0;
uniform vec2 eye_load;
uniform bool penguin_body = false;
uniform float shell_finish = 0.0;
uniform vec3 mount_scale = vec3(1.0);
// The mesh uses vertex alpha as the power mask. Its casing remains opaque.
uniform vec4 load_profile;
uniform float transfer = 1.0;
uniform float phase_offset;
uniform float rack_top = 1.6;
uniform float seating_flash = 0.0;
uniform float release_power = 1.0;
uniform float release_flash = 0.0;
uniform float first_batched_slot = -1.0;
uniform float installed_units = 1.0;
uniform vec3 refit_scale = vec3(1.0);
// The instance's slot orders the launch, while the resting transform is always kept intact.
uniform vec4 startup_rack_timing = vec4(-1.0, 0.0, 1.0, 1.0);
// World-space plane just above the camera's upper edge, with mesh clearance.
uniform vec4 startup_skyline = vec4(0.0);
// elapsed, launch spread, arc duration, number of existing devices
uniform vec4 reform_wave = vec4(-1.0, 0.0, 1.0, 0.0);
uniform sampler2D reform_offsets : filter_nearest, repeat_disable;
// First slot, exclusive last landed slot, intensity after a purchase.
uniform vec3 delivery_trace = vec3(0.0);
varying flat float delivery_glow;
varying flat float reform_crest;
varying vec3 equipment_position;
varying flat vec4 device_load;
varying flat float device_phase;
varying flat float bank_shade;
varying flat float startup_rack_flash;
varying flat float device_finish;

// These weights are separate shares of the same lamp: subscribers and project locks.
vec3 compute_lamp_color(vec2 weights) {
	return vec3(0.10, 0.56, 1.0) * weights.x + vec3(0.81, 0.26, 1.0) * weights.y;
}

vec2 eye_device_load(float rank) {
	float subscribers = clamp(eye_load.x * eye_units - rank, 0.0, 1.0);
	float research = clamp((eye_load.y - eye_load.x) * eye_units - (eye_units - 1.0 - rank), 0.0, 1.0);
	return vec2(subscribers, min(1.0, subscribers + research));
}

vec3 casing_color(vec3 enamel, float finish) {
	float tone = dot(enamel, vec3(0.25, 0.56, 0.19));
	if (finish == 1.0) { return mix(enamel, tone * vec3(0.41, 0.48, 0.59), 0.80); }
	if (finish == 2.0) { return mix(enamel, vec3(0.52, 0.56, 0.57) + tone * 0.35, 0.86); }
	if (finish == 3.0) { return mix(enamel, vec3(0.50, 0.095, 0.12) + tone * 0.29, 0.86); }
	if (finish == 4.0) { return mix(enamel, vec3(0.68, 0.36, 0.085) + tone * 0.27, 0.86); }
	if (finish == 5.0) { return mix(enamel, tone * vec3(0.18, 0.23, 0.29), 0.91); }
	return enamel;
}

void vertex() {
	equipment_position = VERTEX;
	device_load = load_profile;
	device_phase = phase_offset;
	bank_shade = 1.0;
	startup_rack_flash = 0.0;
	delivery_glow = 0.0;
	reform_crest = 0.0;
	device_finish = 0.0;
	if (penguin_body) {
		device_finish = first_batched_slot >= 0.0 ? INSTANCE_CUSTOM.w : shell_finish;
	}
	if (eye_units > 0.0) {
		float rank = eye_rank;
		if (first_batched_slot >= 0.0) {
			rank = dot(INSTANCE_CUSTOM.xyz, vec3(1.0, 256.0, 65536.0));
		}
		vec2 rack = eye_device_load(rank);
		device_load = rack.xyxy;
	}
	if (eye_units > 0.0 || penguin_body) {
		float flange = 1.0 - smoothstep(0.13, 0.36, VERTEX.y / rack_top);
		VERTEX.xz *= mix(vec2(1.0), mount_scale.xz, 0.38 + 0.62 * flange);
		VERTEX.y *= mount_scale.y;
	}
	if (first_batched_slot >= 0.0) {
		float slot = float(INSTANCE_ID) + first_batched_slot;
		if (eye_units <= 0.0) {
			device_load = clamp(load_profile * installed_units - slot, vec4(0.0), vec4(1.0));
		}
		device_phase = fract(slot * 0.618);
		vec2 district = floor((MODEL_MATRIX[3].xz + vec2(5.5, 2.0)) / vec2(11.8, 8.9));
		bank_shade = 0.86 + 0.14 * fract(district.x * 0.38 - district.y * 0.73);
		VERTEX *= refit_scale;
		if (slot >= delivery_trace.x && slot < delivery_trace.y) {
			delivery_glow = delivery_trace.z;
		}
		if (reform_wave.x >= 0.0 && slot < reform_wave.w) {
			float seed = device_phase;
			float delay = reform_wave.y * (seed * 0.65 + 0.35 * slot / reform_wave.w);
			float t = clamp((reform_wave.x - delay) / reform_wave.z, 0.0, 1.0);
			float prior = 1.0 - smoothstep(0.0, 1.0, t);
			float arc = sin(PI * t);
			int width = textureSize(reform_offsets, 0).x;
			vec4 source = texelFetch(reform_offsets, ivec2(INSTANCE_ID % width, INSTANCE_ID / width), 0);
			float yaw = source.w * prior + arc * (seed - 0.5) * 2.8;
			VERTEX.xz = mat2(vec2(cos(yaw), -sin(yaw)), vec2(sin(yaw), cos(yaw))) * VERTEX.xz;
			VERTEX += source.xyz * prior;
			VERTEX += vec3((seed - 0.5) * 6.0, 4.0 + 4.0 * seed, 2.1 * (0.5 - seed)) * arc;
			reform_crest = arc * arc;
		}
		if (startup_rack_timing.x >= 0.0) {
			float elapsed = startup_rack_timing.x - startup_rack_timing.y - slot * startup_rack_timing.z;
			float flight = startup_rack_timing.w;
			float progress = clamp(elapsed / flight, 0.0, 1.0);
			if (progress < 1.0) {
				float lift = 1.0 - progress * progress;
				vec3 drift = vec3(1.35 * (2.0 * device_phase - 1.0), 0.0, 0.48);
				vec3 origin = MODEL_MATRIX[3].xyz + drift;
				drift.y = max(0.0, (startup_skyline.w - dot(startup_skyline.xyz, origin)) / startup_skyline.y);
				VERTEX += (transpose(mat3(MODEL_MATRIX)) * drift) * lift;
			}
			if (elapsed >= flight) {
				startup_rack_flash = 1.0 - smoothstep(0.025, 0.19, elapsed - flight);
			}
		}
	}
}

void fragment() {
	vec3 enamel = COLOR.rgb;
	float laminate = 1.0 - step(0.94, COLOR.a);
	if (laminate < 0.5) {
		// The second UV channel stores distance falloff from authored lamp faces.
		// It confines reflected light to the adjacent housing and metal fittings.
		vec2 busy = mix(device_load.xy, device_load.zw, smoothstep(0.0, 1.0, transfer));
		vec3 bounce = compute_lamp_color(vec2(busy.x, max(0.0, busy.y - busy.x)));
		if (penguin_body) { enamel = casing_color(enamel, device_finish); }
		ALBEDO = enamel + bounce * (0.38 * UV2.x * release_power);
	} else {
		float height = clamp(equipment_position.y / 1.55, 0.0, 1.0);
		float depth = clamp((0.85 - equipment_position.z) * 0.55, 0.0, 1.0);
		float path = clamp(height * 0.82 + depth * 0.18, 0.0, 1.0);
		float lane = min(floor(height * 7.0), 6.0);
		vec2 before = clamp(device_load.xy * 7.0 - lane, vec2(0.0), vec2(1.0));
		vec2 after = clamp(device_load.zw * 7.0 - lane, vec2(0.0), vec2(1.0));
		float direction = step(device_load.y, device_load.w);
		float front = mix(1.0 - path, path, direction);
		float local = clamp((transfer - front * 0.55) / 0.45, 0.0, 1.0);
		vec2 lit = mix(before, after, smoothstep(0.0, 1.0, local));
		float change = max(abs(after.x - before.x), abs(after.y - before.y));
		float crest = sin(PI * local) * change;
		float travelling = fract(path * 0.7 - TIME * 0.49 + device_phase);
		float ripple = smoothstep(0.78, 1.0, travelling) * lit.y;
		vec3 charge = compute_lamp_color(vec2(lit.x, max(0.0, lit.y - lit.x)));
		vec3 off = enamel * 0.18 + vec3(0.020, 0.039, 0.053);
		vec3 glare = mix(vec3(0.54, 0.68, 0.92), vec3(0.88, 1.0, 0.97), direction);
		ALBEDO = mix(off, enamel * 0.09, lit.y) + charge * (0.95 + 0.14*ripple) + glare * crest * 0.59;
		ALBEDO = mix(off, ALBEDO, release_power);
	}
	float contact = max(seating_flash, startup_rack_flash);
	if (contact > 0.0) {
		float rim = smoothstep(rack_top - 0.28, rack_top - 0.06, equipment_position.y);
		ALBEDO = mix(ALBEDO, vec3(0.85, 1.0, 0.97), rim * contact * contact);
	}
	if (release_flash > 0.0) {
		float ridge = smoothstep(rack_top - 0.38, rack_top - 0.04, equipment_position.y);
		ALBEDO = mix(ALBEDO, vec3(0.78, 1.0, 0.93), release_flash * max(laminate * 0.88, ridge * 0.58));
	}
	if (reform_crest > 0.0) {
		vec3 current = mix(vec3(0.43, 0.94, 0.86), vec3(1.0, 0.76, 0.35), device_phase);
		ALBEDO = mix(ALBEDO, current, reform_crest * (0.12 + 0.62 * laminate));
	}
	if (delivery_glow > 0.0) {
		float rim = smoothstep(rack_top - 0.42, rack_top - 0.06, equipment_position.y);
		ALBEDO = mix(ALBEDO, vec3(1.0, 0.67, 0.19), delivery_glow * (0.23 + 0.68 * max(rim, laminate)));
	}
	ALBEDO *= bank_shade;
}
