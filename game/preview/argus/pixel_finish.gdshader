shader_type canvas_item;
render_mode unshaded;

uniform sampler2D plate : hint_screen_texture, repeat_disable, filter_linear;

// Preserve ordinary highlights. Bright blue and violet lamps also feed a
// saturated, soft shoulder. Neutral metal and dark pixels fall below its knee.
vec3 scattered_light(vec3 source, float lamp_gain) {
	float peak = max(source.r, max(source.g, source.b));
	float bright = smoothstep(0.61, 0.95, peak);
	float lamp = smoothstep(0.43, 0.90, source.b)
			* smoothstep(0.09, 0.30, source.b - source.g)
			* smoothstep(-0.01, 0.12, source.b - source.r);
	vec3 chroma = max(source - vec3(0.45 * min(source.r, source.g)), vec3(0.0));
	return 0.032 * bright * source + lamp_gain * lamp * chroma;
}

const vec2 AXES[4] = vec2[4](vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1));

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = texture(plate, uv).rgb;
	vec2 pixel = SCREEN_PIXEL_SIZE;
	// The near and far rings share the existing eight highlight taps. Bilinear
	// sampling lets a subpixel LED spill between taps as the camera turns.
	vec3 halo = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 axis = AXES[i];
		vec2 diagonal = vec2(axis.x - axis.y, axis.x + axis.y);
		halo += scattered_light(texture(plate, uv + axis * pixel * 1.10).rgb, 0.44);
		halo += scattered_light(texture(plate, uv + diagonal * pixel * 1.85).rgb, 0.18);
	}
	float vignette = smoothstep(0.20, 0.75, length((uv - vec2(0.49,0.51)) * vec2(1,0.87)));
	vec3 backdrop = vec3(0.019,0.032,0.038) * (1.0 - vignette);
	float dark = 1.0 - smoothstep(0.10,0.31,max(base.r,max(base.g,base.b)));
	vec3 scene = base * (1.0 - 0.19 * vignette) + backdrop * dark;
	COLOR = vec4(scene + (1.0 - scene) * min(halo, vec3(1.0)), 1.0);
}
