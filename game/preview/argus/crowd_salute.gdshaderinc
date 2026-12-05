uniform float salute_age = -1.0;
uniform float salute_variation;
uniform vec2 salute_target;
// World XZ of the first bell and propagation delay in seconds per unit.
uniform vec3 bell_wave = vec3(0.0);

// Work from the original feet and heading so a turn never snaps the path.
mat4 salute_transform(vec2 feet, float yaw, vec2 seeds) {
	if (salute_age < 0.0) return mat4(1.0);
	float progress = salute_age - fract(seeds.x + salute_variation) * 0.24;
	if (bell_wave.z > 0.0) {
		progress -= distance(feet, bell_wave.xy) * bell_wave.z;
	}
	if (progress <= 0.0 || progress >= 1.44) return mat4(1.0);
	float strength = fract(seeds.y + salute_variation);
	float turn = smoothstep(0.0, 0.24, progress) * (1.0 - smoothstep(1.05, 1.43, progress));
	// Match CrowdSalute._jump_and_bow so text can use the animated head height.
	bool double_jump = fract(dot(seeds, vec2(1.37, 0.73)) + salute_variation * 1.81) < 0.43;
	float second_strength = fract(dot(seeds, vec2(0.73, 1.91)) + salute_variation * 1.41);
	float lift = sin(PI * clamp((progress - 0.30) / 0.44, 0.0, 1.0)) * mix(0.74, 1.30, strength);
	if (double_jump) {
		lift += sin(PI * clamp((progress - 0.79) / 0.32, 0.0, 1.0)) * mix(0.55, 1.10, second_strength);
	}
	float bow_time = progress - (double_jump ? 1.09 : 0.72);
	float bow = smoothstep(0.0, 0.12, bow_time) * (1.0 - smoothstep(0.12, 0.34, bow_time));
	float crouch = smoothstep(0.08, 0.24, progress) * (1.0 - smoothstep(0.24, 0.35, progress));
	vec2 inward = salute_target - feet;
	float toward = atan(inward.x, inward.y) + (strength - 0.5) * 0.34;
	float difference = toward - yaw;
	float swivel = atan(sin(difference), cos(difference)) * turn;
	float nod = bow * mix(0.51, 0.77, strength) - lift * 0.12;
	if (bell_wave.z > 0.0) {
		lift = 0.0;
		bow = smoothstep(0.02,0.32,progress)*(1.0-smoothstep(0.65,1.22,progress));
		nod = 0.92*bow;
		crouch = bow*0.40;
	}
	float height = 1.0 - crouch * 0.34 - bow * 0.17;
	float c = cos(swivel), s = sin(swivel);
	float upright = cos(nod), lean = sin(nod);
	return mat4(vec4(c, 0.0, -s, 0.0),
		vec4(s * lean, upright, c * lean, 0.0) * height,
		vec4(s * upright, -lean, c * upright, 0.0),
		vec4(0.0, lift * 2.1, 0.0, 1.0));
}

vec3 salute_pose(vec3 body, vec2 feet, float yaw, vec2 seeds) {
	return (salute_transform(feet, yaw, seeds) * vec4(body, 1.0)).xyz;
}
