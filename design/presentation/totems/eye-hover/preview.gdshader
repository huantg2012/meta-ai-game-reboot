shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 eye_focus;
uniform vec3 shell_center;
uniform vec3 shell_extent;
uniform vec3 mount_scale;
uniform float rack_height;
varying vec3 eye_position;
varying flat float shell_light;

// Coordinates span the installed eye from -1 to 1 in its local frame.
// Depth folds at the midplane so both outside surfaces have their own pupil.
vec3 eye_finish(vec3 position, vec3 enamel, float coolant) {
	float depth = abs(position.z);
	vec2 uv = vec2(position.x / 0.58, (position.y - 0.105 * depth) / 0.86);
	float radius = length(uv);
	float face = smoothstep(0.07, 0.32, depth);
	float value = dot(enamel, vec3(0.25, 0.56, 0.19));
	float steel = clamp(0.56 + 0.43 * value + 0.19 * coolant, 0.48, 1.17);

	// The pale ceramic surround turns towards a narrow, cold steel rim.
	float crown = smoothstep(0.02, 0.47, depth);
	vec3 sclera = mix(vec3(0.47, 0.54, 0.53), vec3(0.89, 0.89, 0.81), crown);
	sclera *= mix(steel, 1.0, 0.43 * smoothstep(0.04, 0.38, depth)) / steel;
	sclera = mix(sclera, vec3(0.79, 0.61, 0.39), (1.0 - smoothstep(0.97, 1.24, radius)) * 0.32 * face);

	// Long irregular radial fibres converge on the slit. The dark limbus
	// follows the curvature of the installed cylinders at the iris edge.
	if (radius >= 1.24 || face == 0.0) {
		return sclera * steel;
	}
	float angle = atan(uv.y, uv.x + 0.0001);
	float fibre = 0.5 + 0.5 * sin(21.0 * angle + 1.9 * sin(5.0 * angle) + 2.4 * radius);
	float ember = 0.5 + 0.5 * sin(37.0 * angle - 3.0 * radius + 1.2 * sin(8.0 * angle));
	float heat = clamp(0.96 - 0.70 * radius + 0.26 * fibre + 0.13 * ember, 0.0, 1.0);
	vec3 iris = mix(vec3(0.70, 0.21, 0.045), vec3(1.0, 0.76, 0.22), heat);
	iris *= mix(1.0, 0.61, smoothstep(0.82, 1.01, radius));
	float limbus = face * (1.0 - smoothstep(0.98, 1.07, radius));
	vec3 surface = mix(sclera, vec3(0.31, 0.17, 0.085), limbus);
	surface = mix(surface, iris, face * (1.0 - smoothstep(0.94, 1.0, radius)));

	// A tapered pupil keeps a continuous near-black core on the lit fins.
	float slit = abs(uv.x) / 0.215 + pow(abs(uv.y) / 0.92, 1.48);
	float tip = smoothstep(0.66, 0.91, abs(uv.y));
	float lip = (1.0 - smoothstep(1.02, 1.33, slit)) * face;
	surface = mix(surface, vec3(1.0, 0.86, 0.46), lip * 0.86);
	float pupil = (1.0 - smoothstep(0.92 - 0.24 * tip, 1.04 + 0.12 * tip, slit)) * face;
	pupil *= 1.0 - smoothstep(0.83, 0.93, abs(uv.y));
	return mix(surface * steel, vec3(0.044, 0.028, 0.039) * (0.86 + 0.22 * value), pupil);
}

void vertex() {
	vec3 radial = transpose(mat3(MODEL_MATRIX)) * (MODEL_MATRIX[3].xyz - eye_focus);
	vec3 shell = (radial - shell_center) / shell_extent;
	shell.z = abs(shell.z);
	shell_light = clamp(0.88 + dot(shell, vec3(-0.25, 0.44, 0.38)), 0.53, 1.15);

	eye_position = 2.0 * (radial + VERTEX) / shell_extent;

	float flange = 1.0 - smoothstep(0.13, 0.36, VERTEX.y / rack_height);
	VERTEX.xz *= mix(vec2(1.0), mount_scale.xz, 0.38 + 0.62 * flange);
	VERTEX.y *= mount_scale.y;
}

void fragment() {
	float coolant = 1.0 - step(0.94, COLOR.a);
	vec3 enamel = mix(COLOR.rgb, COLOR.rgb * 0.32 + mix(vec3(0.25, 0.89, 0.79),
			vec3(0.67, 0.98, 0.93), COLOR.a) * 0.82, coolant);
	ALBEDO = shell_light * eye_finish(eye_position, enamel, coolant);
}
