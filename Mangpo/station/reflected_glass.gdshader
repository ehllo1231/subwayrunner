shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
uniform sampler2D reflection : source_color,filter_linear,repeat_disable;
uniform sampler2D grains : filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 wear=texture(grains,pos.zy*vec2(2.,.66)).rgb;
	vec2 uv=vec2(1.-SCREEN_UV.x,SCREEN_UV.y)+(wear.rb-.5)*.0012;
	vec2 step_uv=1.0/vec2(textureSize(reflection,0));
	vec3 img=texture(reflection,uv).rgb*.48;
	img+=.13*(texture(reflection,uv+step_uv).rgb+texture(reflection,uv-step_uv).rgb+
		texture(reflection,uv+vec2(-step_uv.x,step_uv.y)).rgb+texture(reflection,uv+vec2(step_uv.x,-step_uv.y)).rgb);
	float fresnel=pow(clamp(1.-abs(dot(normalize(NORMAL),VIEW)),0.,1.),2.);
	ALBEDO=img*vec3(.77,.84,.91)+.14*pow(img,vec3(8.));
	vec3 dir=normalize(pos-CAMERA_POSITION_WORLD);
	float d=(3.147-pos.y)/max(.0001,dir.y);
	float dx=abs(dir.x*d);
	float line=1.-smoothstep(.03,.11+.008*d,abs(dx-7.85));
	float join=smoothstep(.006,.063,abs(mod(pos.z+dir.z*d+.619,1.2375)-.619));
	ALBEDO+=vec3(1.8)*line*(.23+.77*join)*max(0.,1.-d*.035);
	ALPHA=.104+.25*fresnel+.022*wear.b;
}
