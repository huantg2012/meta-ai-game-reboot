shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://preview/argus/crowd_colors.gdshaderinc"

uniform int kind;
uniform bool paused;
varying vec3 dye;

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	float head = smoothstep(0.43, 0.6, VERTEX.y);
	dye = COLOR.rgb;
	if (kind == 1) {
		dye = mix(vec3(0.23, 0.42, 0.47), vec3(0.48, 0.69, 0.75), head);
	} else if (kind == 2) {
		dye = mix(vec3(0.32, 0.27, 0.46), vec3(0.68, 0.55, 0.76), head);
	} else if (COLOR.a < 0.75) {
		dye = natural_hair(seed) * max(COLOR.r, max(COLOR.g, COLOR.b));
	} else if (COLOR.a < 0.94) {
		vec3 shirt = crowd_cloth(floor(seed * 4.0));
		if (kind == 3) shirt = paused ? vec3(0.84, 0.41, 0.35) : vec3(0.88, 0.65, 0.34);
		dye = shirt * crowd_light(normalize(mat3(MODEL_MATRIX) * NORMAL));
	}
}

void fragment() {
	ALBEDO = dye;
}
