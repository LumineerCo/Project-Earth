shader_type spatial;
render_mode cull_disabled;
uniform sampler2D asphalt : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal,repeat_enable,filter_linear_mipmap;
uniform float wetness;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec3 t=texture(asphalt,p/6.).rgb;
	float curb = step(.468,abs(UV.x-.5));
	float paint=step(.488,abs(UV.x-.5));
	float stripe = (1.-step(.010,abs(UV.x-.5)))*step(.39,fract(UV.y/5.5))*step(.5,COLOR.r);
	vec3 col=mix(t*.78,vec3(.71,.66,.48),max(paint,stripe)*.92);
	col *= 1.-.13*curb;
	float pool = wetness*smoothstep(.32,.61,texture(asphalt,p/23.).r);
	ALBEDO=col*(1.-.35*pool);
	ROUGHNESS=.87-.78*pool;
	METALLIC=.2*pool;
	NORMAL_MAP=texture(relief,p/4.).rgb;
	NORMAL_MAP_DEPTH=.39-.28*pool;
}
