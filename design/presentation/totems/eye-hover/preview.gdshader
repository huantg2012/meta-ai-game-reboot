shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 eye_focus;
uniform float eye_scale;
uniform vec3 shell_center;
uniform vec3 shell_extent;
uniform vec3 mount_scale;
uniform float rack_height;
varying vec2 iris_uv;
varying flat float shell_light;

void vertex() {
	vec3 radial = transpose(mat3(MODEL_MATRIX)) * (MODEL_MATRIX[3].xyz - eye_focus);
	vec3 shell = (radial - shell_center) / shell_extent;
	shell.z = abs(shell.z);
	shell_light = clamp(0.88 + dot(shell, vec3(-0.25, 0.44, 0.38)), 0.53, 1.15);

	// Both convex faces share the same gold iris and vertical slit.
	vec3 spot = radial + VERTEX;
	float depth = abs(spot.z);
	float rise = 0.96126 * spot.y - 0.27564 * depth;
	float outward = 0.96126 * depth + 0.27564 * spot.y;
	iris_uv = outward >= 1.2 * eye_scale ? vec2(spot.x / 4.05, rise / 6.7) / eye_scale : vec2(2.0);

	float flange = 1.0 - smoothstep(0.13, 0.36, VERTEX.y / rack_height);
	VERTEX.xz *= mix(vec2(1.0), mount_scale.xz, 0.38 + 0.62 * flange);
	VERTEX.y *= mount_scale.y;
}

void fragment() {
	float coolant = 1.0 - step(0.94, COLOR.a);
	vec3 enamel = mix(COLOR.rgb, COLOR.rgb * 0.32 + mix(vec3(0.25, 0.89, 0.79),
			vec3(0.67, 0.98, 0.93), COLOR.a) * 0.82, coolant);
	float iris = 1.0 - smoothstep(0.93, 1.09, length(iris_uv));
	float slit = 1.0 - smoothstep(0.12, 0.22, abs(iris_uv.x) + 0.30 * iris_uv.y * iris_uv.y);
	float value = dot(enamel, vec3(0.25, 0.56, 0.19));
	vec3 amber = mix(vec3(1.0, 0.59, 0.13), vec3(0.115, 0.064, 0.071), slit);
	ALBEDO = shell_light * mix(enamel * vec3(0.85, 1.0, 1.01),
			amber * (0.44 + 0.70 * value + 0.38 * coolant), iris * 0.96);
}
