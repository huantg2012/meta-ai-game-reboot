uniform float salute_age = -1.0;
uniform float salute_variation;
uniform vec2 salute_target;

// Work from the original feet and heading so a turn never snaps the path.
vec3 salute_pose(vec3 body, vec2 feet, float yaw, vec2 seeds) {
	if (salute_age < 0.0) return body;
	float progress = salute_age - fract(seeds.x + salute_variation) * 0.24;
	if (progress <= 0.0 || progress >= 1.43) return body;
	float strength = fract(seeds.y + salute_variation);
	float turn = smoothstep(0.0, 0.24, progress) * (1.0 - smoothstep(1.05, 1.43, progress));
	float hop = sin(PI * clamp((progress - 0.35) / 0.50, 0.0, 1.0));
	float bow = smoothstep(0.81, 0.99, progress) * (1.0 - smoothstep(0.99, 1.28, progress));
	float crouch = smoothstep(0.13, 0.32, progress) * (1.0 - smoothstep(0.32, 0.41, progress));
	vec2 inward = salute_target - feet;
	float toward = atan(inward.x, inward.y) + (strength - 0.5) * 0.34;
	float difference = toward - yaw;
	float swivel = atan(sin(difference), cos(difference)) * turn;
	float nod = bow * mix(0.51, 0.77, strength) - hop * 0.12;
	body.y *= 1.0 - crouch * 0.34 - bow * 0.17;
	body.yz = mat2(vec2(cos(nod), sin(nod)), vec2(-sin(nod), cos(nod))) * body.yz;
	body.xz = mat2(vec2(cos(swivel), -sin(swivel)), vec2(sin(swivel), cos(swivel))) * body.xz;
	// The mesh sizes differ by LOD. Both sets rise by over a body height.
	body.y += hop * mix(1.90, 2.55, strength);
	return body;
}
