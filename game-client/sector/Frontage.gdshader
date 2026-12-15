shader_type spatial;
render_mode cull_disabled;
uniform sampler2D finish : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float dusk;
varying vec3 surface;
void vertex(){
	surface = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 cell = fract(UV);
	vec2 bay = min(cell,1.-cell);
	float floor_id = floor(UV.y);
	float hash = fract(sin(dot(floor(UV)+COLOR.rg,vec2(37.17,79.51)))*438.497);
	vec3 base = COLOR.rgb*texture(finish,UV*vec2(.9,.8)).rgb*1.45;
	float stone = step(0.53,COLOR.r);
	float frame = step(mix(.033,.135,stone),bay.x)*step(mix(.05,.169,stone),bay.y);
	float glass = frame*step(mix(.05,.158,stone),bay.x)*step(mix(.08,.194,stone),bay.y);
	glass *= step(.015,abs(cell.x-.5))*step(.016,abs(cell.y-.705));
	vec3 window = mix(vec3(.021,.051,.076),vec3(.22,.36,.44),.27+hash*.41+cell.y*.25);
	window *= .65+.35*smoothstep(.0,.45,bay.y);
	if(floor_id<1.){window*=.43; base*=.61; }
	vec3 wall = mix(base,vec3(.042),frame);
	wall *= .72+.28*smoothstep(.0,.16,bay.y);
	wall = mix(wall,window,glass);
	if(bay.y<.029){wall=base*.52;}
	if(surface.y<.55){wall=vec3(.14,.13,.12);}
	ALBEDO=wall;
	METALLIC=glass*.35;
	ROUGHNESS=mix(.86,.2,glass);
	EMISSION=vec3(.95,.61,.24)*glass*step(.63,hash)*dusk*.74;
}
