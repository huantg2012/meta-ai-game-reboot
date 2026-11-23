shader_type canvas_item;
render_mode unshaded;

uniform sampler2D plate : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = texture(plate, uv).rgb;
	vec2 pixel = SCREEN_PIXEL_SIZE;
	vec3 glow = vec3(0.0);
	for (int i = 1; i <= 2; i++) {
		vec3 taps[4] = vec3[4](
			texture(plate, uv + vec2(pixel.x * float(i),0)).rgb,
			texture(plate, uv - vec2(pixel.x * float(i),0)).rgb,
			texture(plate, uv + vec2(0,pixel.y * float(i))).rgb,
			texture(plate, uv - vec2(0,pixel.y * float(i))).rgb
		);
		for (int j = 0; j < 4; j++) {
			glow += taps[j] * smoothstep(0.61,0.95,max(taps[j].r,max(taps[j].g,taps[j].b)));
		}
	}
	float vignette = smoothstep(0.20,0.75,length((uv-vec2(0.49,0.51))*vec2(1,0.87)));
	vec3 backdrop = vec3(0.019,0.032,0.038) * (1.0 - vignette);
	float dark = 1.0 - smoothstep(0.10,0.31,max(base.r,max(base.g,base.b)));
	COLOR = vec4(base*(1.0-0.19*vignette)+backdrop*dark+glow*0.032,1.0);
}
