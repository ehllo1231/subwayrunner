shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D grains : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normals : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D mirror : source_color,filter_linear,repeat_disable;
uniform float reflectivity=1.0;
uniform float center_x=0.0;
uniform bool hall=false;
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float hash(vec2 p){return fract(sin(dot(p,vec2(41.39,97.13)))*1523.93);}
void fragment(){
	vec2 p=world.xz-vec2(center_x,0.);
	vec2 tiles=p/vec2(.60,.61875);
	vec2 cell=floor(tiles);
	vec2 edge=abs(fract(tiles)-.5);
	float line=max(edge.x,edge.y);
	float seam=smoothstep(.498-fwidth(line)*.55,.499+fwidth(line)*.55,line);
	float h=hash(cell);
	vec2 uv=p*.61+vec2(h,.42*h);
	vec3 bits=texture(grains,p*.73).rgb;
	float flecks=texture(stone,uv).r;
	vec3 mask=texture(orm,uv).rgb;
	vec3 nor=texture(normals,uv).rgb;
	float band=float(abs(p.x)<1.20 && abs(mod(p.y+4.95,9.9)-4.95)<1.24);
	float threshold=float(!hall && abs(p.x)>3.59 && abs(mod(p.y,4.95)-2.475)<1.06);
	vec3 color=mix(vec3(.52,.511,.50),vec3(.34,.339,.338),hall ? .42 : band);
	color=mix(color,vec3(.42,.395,.367),threshold);
	color*=.95+.08*h+1.10*(flecks-.61)+.63*(bits.r-.5)+.12*(bits.b-.5);
	if (hall){
		// Coarser grey granite and patched slabs of the older pedestrian link.
		float track=smoothstep(1.4,1.58,abs(p.x-8.46));
		float polish=texture(grains,p*.195+13.).b;
		float coarse=texture(grains,p*.47+37.).r;
		color*=vec3(.86,.85,.81)*(.98+.17*(h-.5)+.91*(coarse-.5)+.28*(polish-.5));
		color*=mix(1.,.96,track);
	}
	color*=1.-seam*(hall?.57:.38);
	if(!hall){
		float base=length(vec2(p.x,mod(p.y+4.95,9.90)-4.95));
		color*=mix(.55,1.,smoothstep(.63,1.,base))*mix(.69,1.,smoothstep(0.,.30,4.2-abs(p.x)));
	}
	ALBEDO=color;
	AO=mask.r;
	ROUGHNESS=(hall?.42:.34)+.08*bits.b+.12*(mask.g-.5)+.26*seam;
	NORMAL_MAP=mix(vec3(.5,.5,1.),nor,.18);
	SPECULAR=.18;
	// The reflected camera shares the lens. Sample the slightly uneven stone finish.
	vec2 st=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
	vec2 delta=vec2(h-.5,hash(cell+43.)-.5)*.0022;
	delta+=vec2(bits.b-.5,texture(grains,p*.84+21.).b-.5)*.007;
	st+=delta;
	vec2 blur=vec2(.00085,.00155)*(1.+bits.b);
	vec3 image=texture(mirror,st).rgb*.40;
	image+=.15*(texture(mirror,st+blur).rgb+texture(mirror,st-blur).rgb+
		texture(mirror,st+vec2(blur.x,-blur.y)).rgb+texture(mirror,st+vec2(-blur.x,blur.y)).rgb);
	float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	float strength=(.15+.29*fresnel)*(1.-.7*seam)*reflectivity;
	ALBEDO*=1.-strength;
	EMISSION=(image+pow(image,vec3(6.))*1.34)*strength;
}
