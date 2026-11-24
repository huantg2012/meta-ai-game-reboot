shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://preview/argus/crowd_salute.gdshaderinc"

varying float hair_mask;
varying float hair_light;
varying vec3 hair_color;

vec3 natural_hair(float seed) {
	if (seed < 0.38) return vec3(0.075, 0.055, 0.05);
	if (seed < 0.68) return vec3(0.18, 0.105, 0.07);
	if (seed < 0.83) return vec3(0.32, 0.20, 0.12);
	if (seed < 0.91) return vec3(0.70, 0.52, 0.28);
	if (seed < 0.96) return vec3(0.47, 0.21, 0.10);
	return vec3(0.62, 0.61, 0.56);
}

void vertex() {
	hair_mask = 1.0 - step(0.75, COLOR.a);
	hair_light = max(COLOR.r, max(COLOR.g, COLOR.b));
	hair_color = natural_hair(INSTANCE_CUSTOM.x);
	if (salute_age >= 0.0) {
		vec2 forward = MODEL_MATRIX[2].xz;
		float yaw = atan(forward.x, forward.y);
		VERTEX = salute_pose(VERTEX, MODEL_MATRIX[3].xz, yaw, INSTANCE_CUSTOM.xy);
	}
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, hair_color * hair_light, hair_mask);
}
