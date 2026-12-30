shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool instanced=true;
uniform int finish=0;
uniform sampler2D paving: source_color, repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 pos;
varying vec4 tint;
varying vec3 n;
varying vec3 coords;
void vertex(){
	tint=instanced?INSTANCE_CUSTOM:COLOR;
	n=normalize(mat3(MODEL_MATRIX)*NORMAL);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	coords=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	coords.y+=length(MODEL_MATRIX[1].xyz)*.5;
}
// Filter a fixed-width grout line over the current pixel. Widening every
// distant line to one pixel made whole rows flash as the viewing angle changed.
float seam(vec2 uv,vec2 span,float width){
	vec2 d=abs(fract(uv+.5)-.5);
	vec2 footprint=max(span,vec2(.00001));
	vec2 overlap=min(d+footprint*.5,vec2(width))-max(d-footprint*.5,vec2(-width));
	vec2 line=clamp(overlap/footprint,0.,1.)*(1.-smoothstep(vec2(.25),vec2(.50),footprint));
	return (1.-line.x)*(1.-line.y);
}
void fragment(){
	vec3 c=tint.rgb;
	float ambient=0.75+0.25*max(dot(normalize(n),normalize(vec3(-.38,1.,.32))),0.);
	if(finish==1){
		vec2 uv=pos.xz*vec2(5.0,2.5);
		// Take derivatives before offsetting alternate paving rows.
		vec2 span=fwidth(uv);
		uv.y+=.5*mod(floor(uv.x),2.);
		float detail=1.-smoothstep(.04,.40,max(span.x,span.y));
		float tile=mix(.5,fract(sin(dot(floor(uv),vec2(2.4,72.6)))*472.75),detail);
		vec3 tex=texture(paving,pos.xz*.51).rgb;
		c=vec3(.78,.74,.68)*(.88+.11*tile)*(.8+.2*seam(uv,span,.008))*(.81+.37*tex.r);
	} else if (finish==2){
		vec2 uv=pos.xz/.75;
		c=vec3(.57,.60,.63)*(.85+.15*seam(uv,fwidth(uv),.0015))+.40*texture(paving,pos.xz*.42).rgb;
	} else if (finish==3){
		c=vec3(.27,.285,.30)+texture(paving,pos.xz*.25).rgb*.45;
	} else if(finish==4){
		ambient=.91+.09*abs(normalize(n).x);
	} else if(finish==5){
		vec2 uv=vec2(coords.z,coords.y);
		c=mix(vec3(.70,.78,.85),vec3(.94,.955,.97),step(1.34,coords.y));
		if(abs(coords.y-2.21)<.055)c=vec3(.1,.45,.58);
		if(coords.y < .18)c=vec3(.18,.24,.29);
		vec2 grid=uv/vec2(.86,.48);
		c*=.89+.11*seam(grid,fwidth(grid),.001);
	} else if(finish==6){
		ambient=1.0;
	}
	c*=ambient;
	ALBEDO=OUTPUT_IS_SRGB?c:pow(max(c,vec3(.0)),vec3(2.2));
	if(finish==6 && !OUTPUT_IS_SRGB){
		ALBEDO=mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(vec3(.04045),c));
	}
}
