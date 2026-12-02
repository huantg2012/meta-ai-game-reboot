shader_type spatial;
render_mode unshaded, cull_back;
#include "res://preview/totems/eye_surface.gdshaderinc"

uniform vec3 eye_focus;
uniform vec3 shell_center;
uniform vec3 shell_extent;
uniform vec3 mount_scale;
uniform float rack_height;
varying vec3 eye_position;
varying flat float shell_light;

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

// A full subscriber load keeps the archived shape study reproducible.
void fragment() {
	ALBEDO = shell_light * eye_surface(eye_position, COLOR.rgb, vec2(1.0));
}
