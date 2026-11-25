shader_type canvas_item;
render_mode unshaded;

uniform vec2 source = vec2(0.5);
uniform vec2 pivot = vec2(0.5);
uniform float zoom = 1.0;
uniform float aspect = 1.74;
uniform float aperture = 1.7;
uniform float cover = 0.0;
const vec3 NIGHT = vec3(0.053,0.075,0.103);

void fragment() {
	vec2 sample_uv = source + (UV - pivot) / zoom;
	vec2 point = (UV-pivot)*vec2(aspect,1.0);
	float radius = length(point*vec2(1.0, mix(1.0,2.1,cover)));
	float edge = 1.0-smoothstep(aperture-0.11,aperture,radius);
	vec2 inner = step(vec2(0.0),sample_uv)*(1.0-step(vec2(1.0),sample_uv));
	vec3 scene = texture(TEXTURE,sample_uv).rgb;
	float reveal = mix(1.0,edge,smoothstep(0.0,0.33,cover))*inner.x*inner.y;
	COLOR = vec4(mix(NIGHT,scene*mix(1.0,0.54,cover),reveal),1.0);
}
