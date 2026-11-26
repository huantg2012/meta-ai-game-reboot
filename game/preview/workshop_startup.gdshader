shader_type canvas_item;

uniform vec2 feather = vec2(1.0, 0.0);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 scene = texture(TEXTURE, UV);
	vec2 distance_to_edge = min(UV, vec2(1.0) - UV);
	vec2 edge = smoothstep(vec2(0.0), vec2(0.16, 0.06), distance_to_edge);
	vec2 blend = mix(vec2(1.0), edge, feather);
	scene.a *= blend.x * blend.y;
	COLOR = scene * tint;
}
