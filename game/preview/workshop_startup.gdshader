shader_type canvas_item;

uniform float feather = 1.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 scene = texture(TEXTURE, UV);
	float edge = smoothstep(0.0, 0.16, min(UV.x, 1.0 - UV.x));
	scene.a *= mix(1.0, edge, feather);
	COLOR = scene * tint;
}
