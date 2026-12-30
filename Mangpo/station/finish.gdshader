shader_type spatial;
uniform sampler2D grains : filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 tint : source_color;
uniform float metal=0.35;
uniform float rough=0.27;
uniform float brush=0.5;
uniform float truss=0.0;
varying vec3 pos;
varying vec3 norm;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 uv=abs(norm.y)>.7 ? pos.xz : vec2(abs(norm.z)>.7?pos.x:pos.z,pos.y);
	vec3 k=texture(grains,uv*.84).rgb;
	float grain=(k.g-.5)*brush;
	float ground=pos.y>=10.79 ? 10.8 : (pos.y>=5.39 ? (pos.z>39.39 ? 6.6 : 5.4) : 0.);
	float local_height=pos.y-ground;
	float base=1.-smoothstep(0.,.33,abs(local_height));
	float touch=1.-smoothstep(.05,.32,abs(local_height-1.03));
	ALBEDO=tint*COLOR.rgb*(1.+grain*.265+(k.b-.5)*.08-base*(.065+.13*k.b));
	ROUGHNESS=clamp(rough+.18*grain+(k.b-.5)*.095-.045*touch,.1,.9);
	METALLIC=metal;
	if(metal>.38){
		vec3 r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL)));
		float streak=pow(max(0.,1.-abs(r.y-.28)),10.);
		float sheen=pow(max(0.,1.-abs(r.y-.17+grain*.08)),38.);
		float glint=smoothstep(.842,1.,abs(r.z))*pow(max(0.,1.-abs(r.y-.09)),3.);
		EMISSION=tint*(.032+.19*streak+.035*r.y+.09*sheen+.082*glint)*(1.-truss*.35);
		if(pos.y>5.39 && pos.y<10.7){
			float side=sin((pos.x+pos.z+.15*r.z)*4.13);
			EMISSION+=mix(vec3(.045,.068,.111),vec3(.115,.096,.071),.5+.5*side)*smoothstep(.3,1.,1.-abs(r.y))*(1.-truss*.72);
		}
	}
	// Approximate the linear light in the clear coat above the door rail.
	vec3 eye=normalize(pos-CAMERA_POSITION_WORLD);
	vec3 ray=eye*vec3(-1.,1.,1.);
	vec3 reflected=reflect(eye,normalize(norm));
	if(abs(norm.y)<.02 && pos.y<3.16 && metal<.2){
		float strip=pow(max(0.,1.-abs(reflected.x)),28.)*.105;
		EMISSION=vec3(strip*(.45+.55*smoothstep(.25,2.5,pos.y)));
	}
	if(abs(norm.y)<.02 && pos.y>5.4 && pos.y<10.01 && metal<.20){
		vec2 grid=abs(fract((pos.xz+reflected.xz*2.7)/vec2(4.1,3.55))-.5);
		float pool=exp(-63.*dot(grid,grid));
		float vertical=pow(max(0.,reflected.y),2.);
		EMISSION+=vec3(1.,.98,.96)*(.19*pool+.04*vertical);
		ROUGHNESS+=.044*(k.r-.5);
	}
	float d=(3.147-pos.y)/max(.0001,ray.y);
	vec3 hit=pos+ray*d;
	if(abs(norm.x)>.60 && pos.y>2.22 && pos.y<3.16 && (abs(abs(pos.x)-4.2)<.14 || abs(abs(pos.x-16.92)-4.2)<.14)){
		float dist=abs(abs(hit.x-pos.x)-.61)+.037*(k.b-.5);
		float gap=smoothstep(.01,.06,abs(mod(hit.z+.619,1.2375)-.619));
		float glint=1.-smoothstep(.015,.13+.029*d,dist);
		EMISSION=vec3(1.19,1.22,1.26)*glint*mix(.47,1.,gap)*max(0.,1.-d*.025);
	}
}
