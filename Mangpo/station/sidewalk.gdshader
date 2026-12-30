shader_type spatial;
uniform sampler2D albedo:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grains:filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 uv=pos.xz/vec2(.194,.39);
	uv.y+=.5*mod(floor(uv.x),2.);
	vec2 id=floor(uv);
	float pattern=fract(sin(dot(id,vec2(2.4,72.6)))*472.75);
	vec2 d=min(fract(uv),1.-fract(uv))*vec2(.194,.39);
	float edge=min(d.x,d.y);
	float v=smoothstep(.0001,.005+min(.009,fwidth(edge)),edge);
	float rock=texture(albedo,pos.xz*.51).r;
	vec3 n=texture(grains,pos.xz*1.47).rgb;
	float light=(.87+.25*pattern)*(.62+.38*v)*(.62+.6*rock+.41*(n.r-.5));
	vec3 base=mix(vec3(.36,.365,.358),vec3(.427,.405,.369),pattern);
	if(abs(abs(pos.x-8.46)-15.2)<.29)base=vec3(.232,.228,.219);
	ALBEDO=base*light;
	ROUGHNESS=.72+n.b*.14;
	NORMAL_MAP=vec3(.5+(n.r-.5)*.21,.5+(n.g-.5)*.22,1.);
}
