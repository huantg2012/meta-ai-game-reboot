shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform float clock = 0.0;
const float TURN = 6.2831853;

float stroke(float radius, float ring, float width) {
	return 1.0 - smoothstep(width, width + 0.005, abs(radius - ring));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x + 0.000001);
	float rise = smoothstep(0.0, 0.75, clock);
	float sustain = rise * (1.0 - smoothstep(2.25, 3.8, clock));
	float sweep = smoothstep(0.0, 0.72, clock);
	float ring = mix(0.22, 0.56, sweep);
	float cuts = smoothstep(0.05, 0.19, abs(sin(8.0*a + clock * 0.23)));
	float rim = stroke(r,ring,0.009) + 0.68*stroke(r,ring+0.042,0.004)*cuts;
	float ray = pow(max(0.0, cos(a*32.0)), 9.0);
	float long_ray = pow(max(0.0, cos(a*8.0)), 42.0);
	float tip = ring + 0.11 + 0.075*cos(8.0*a) + 0.17*long_ray;
	float rays = smoothstep(ring+0.065,ring+0.08,r) * (1.0-smoothstep(tip,tip+0.012,r))*(0.64*ray+long_ray);
	float haze = exp(-13.0*abs(r-ring)) * 0.36 + (1.0-smoothstep(0.12,0.88,r))*0.16;
	float sweep_r = 0.20 + 0.75*smoothstep(0.05,1.12,clock);
	float shock = stroke(r,sweep_r,0.012)*(1.0-smoothstep(0.16,1.12,clock));
	ALBEDO = vec3(1.0,0.55,0.18)*(haze+rays*0.70) + vec3(1.0,0.85,0.49)*(rim+shock*1.35);
	ALPHA = sustain * (1.0-smoothstep(0.96,1.0,r));
}
