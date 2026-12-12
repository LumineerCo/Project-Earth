shader_type spatial;
render_mode cull_disabled;
uniform sampler2D swell : repeat_enable, filter_linear_mipmap;
varying vec2 sea;
void vertex() {
	sea = VERTEX.xz;
	VERTEX.y += 0.09*sin(0.48*sea.x+TIME)+0.042*cos(1.3*sea.y+0.78*TIME);
}
void fragment(){
	vec2 a = texture(swell,sea*0.04+vec2(0.006,0.008)*TIME).rg-vec2(0.5);
	vec2 b = texture(swell,sea.yx*0.014-vec2(0.013,0.003)*TIME).rg-vec2(0.5);
	vec2 waves = (a+b)*0.53;
	float coast = 1.0-smoothstep(62.0,83.0,max(abs(sea.x),abs(sea.y)));
	ALBEDO = mix(vec3(0.055,0.255,0.36),vec3(0.09,0.48,0.51),coast) + (a.x+b.x)*0.075;
	NORMAL_MAP = vec3(0.5+waves,1.0);
	ROUGHNESS = 0.21;
	METALLIC = 0.21;
}
