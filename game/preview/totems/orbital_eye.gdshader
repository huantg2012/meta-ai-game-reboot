shader_type canvas_item;
render_mode unshaded;

#include "res://preview/totems/eye_surface.gdshaderinc"

uniform vec3 inverse_half_extent;
uniform vec2 glyph_scale;
uniform vec2 load_fractions;
varying vec3 eye_position;
varying float landing_flash;

void vertex() {
	// The rest socket carries its optical role even while falling or reforming.
	vec3 face_offset = vec3(VERTEX * vec2(1.0, -1.0) * glyph_scale, 0.0);
	eye_position = (INSTANCE_CUSTOM.xyz + face_offset) * inverse_half_extent;
	landing_flash = 1.0 - COLOR.a;
}

void fragment() {
	// Canvas draws in delivery order. Read the visible optical face even where a
	// late rear blade overlaps an earlier front blade in this fixed projection.
	vec2 globe = eye_position.xy / vec2(0.60, 0.98);
	float front_depth = sqrt(max(0.0, 1.0 - dot(globe, globe)));
	vec3 front = vec3(eye_position.xy, max(abs(eye_position.z), front_depth));
	vec3 finish = eye_surface(front, COLOR.rgb, load_fractions);
	COLOR = vec4(mix(finish, vec3(1.0, 0.95, 0.84), landing_flash * 0.72), 1.0);
}
