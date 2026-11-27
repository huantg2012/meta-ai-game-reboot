shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://preview/argus/crowd_salute.gdshaderinc"
#include "res://preview/argus/crowd_colors.gdshaderinc"

uniform int paid_count;
uniform bool stopped;
varying vec3 dye;

void vertex() {
	dye = COLOR.rgb;
	if (COLOR.a < 0.75) {
		dye = natural_hair(INSTANCE_CUSTOM.x) * max(COLOR.r, max(COLOR.g, COLOR.b));
	} else if (COLOR.a < 0.94) {
		float swatch = mod(float(INSTANCE_ID * 7 + INSTANCE_ID / 19), 4.0);
		vec3 shirt = crowd_cloth(swatch);
		if (INSTANCE_ID >= paid_count) {
			shirt = stopped ? vec3(0.84, 0.41, 0.35) : vec3(0.88, 0.65, 0.34);
		}
		dye = shirt * crowd_light(normalize(mat3(MODEL_MATRIX) * NORMAL));
	}
	if (salute_age >= 0.0) {
		vec2 forward = MODEL_MATRIX[2].xz;
		float yaw = atan(forward.x, forward.y);
		VERTEX = salute_pose(VERTEX, MODEL_MATRIX[3].xz, yaw, INSTANCE_CUSTOM.xy);
	} else if (INSTANCE_ID < paid_count && INSTANCE_CUSTOM.z > 0.0) {
		float tilt = INSTANCE_CUSTOM.z;
		VERTEX.yz = mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt))) * VERTEX.yz;
	}
}

void fragment() {
	ALBEDO = dye;
}
