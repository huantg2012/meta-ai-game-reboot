shader_type spatial;
render_mode unshaded, cull_disabled;

// The mesh uses vertex alpha as the power mask. Its casing remains opaque.
uniform vec4 load_profile;
uniform float transfer = 1.0;
uniform float phase_offset;
uniform float rack_top = 1.6;
uniform float seating_flash = 0.0;
uniform float release_power = 1.0;
uniform float release_flash = 0.0;
varying vec3 equipment_position;

void vertex() {
	equipment_position = VERTEX;
}

void fragment() {
	vec3 enamel = COLOR.rgb;
	float laminate = 1.0 - step(0.94, COLOR.a);
	if (laminate < 0.5) {
		ALBEDO = enamel;
	} else {
		float height = clamp(equipment_position.y / 1.55, 0.0, 1.0);
		float depth = clamp((0.85 - equipment_position.z) * 0.55, 0.0, 1.0);
		float path = clamp(height * 0.82 + depth * 0.18, 0.0, 1.0);
		float lane = min(floor(height * 7.0), 6.0);
		vec2 before = clamp(load_profile.xy * 7.0 - lane, vec2(0.0), vec2(1.0));
		vec2 after = clamp(load_profile.zw * 7.0 - lane, vec2(0.0), vec2(1.0));
		float direction = step(load_profile.y, load_profile.w);
		float front = mix(1.0 - path, path, direction);
		float local = clamp((transfer - front * 0.55) / 0.45, 0.0, 1.0);
		vec2 lit = mix(before, after, smoothstep(0.0, 1.0, local));
		float change = max(abs(after.x - before.x), abs(after.y - before.y));
		float crest = sin(PI * local) * change;
		float travelling = fract(path * 0.7 - TIME * 0.49 + phase_offset);
		float ripple = smoothstep(0.78, 1.0, travelling) * lit.y;
		vec3 service = mix(vec3(0.25, 0.89, 0.79), vec3(0.67, 0.98, 0.93), COLOR.a);
		vec3 research = mix(vec3(0.56, 0.33, 0.80), vec3(0.91, 0.70, 1.0), COLOR.a);
		vec3 charge = service * lit.x + research * max(0.0, lit.y-lit.x);
		vec3 off = enamel * 0.18 + vec3(0.020, 0.039, 0.053);
		vec3 glare = mix(vec3(0.54, 0.68, 0.92), vec3(0.88, 1.0, 0.97), direction);
		ALBEDO = mix(off, enamel * 0.32, lit.y) + charge * (0.82 + 0.20*ripple) + glare * crest * 0.59;
		ALBEDO = mix(off, ALBEDO, release_power);
	}
	if (seating_flash > 0.0) {
		float rim = smoothstep(rack_top - 0.28, rack_top - 0.06, equipment_position.y);
		ALBEDO = mix(ALBEDO, vec3(0.85, 1.0, 0.97), rim * seating_flash * seating_flash);
	}
	if (release_flash > 0.0) {
		float ridge = smoothstep(rack_top - 0.38, rack_top - 0.04, equipment_position.y);
		ALBEDO = mix(ALBEDO, vec3(0.78, 1.0, 0.93), release_flash * max(laminate * 0.88, ridge * 0.58));
	}
}
