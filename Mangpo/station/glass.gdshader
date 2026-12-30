shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform sampler2D grains : filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 dirt=texture(grains,pos.zy*vec2(1.32,.68)).rgb;
	float fres=pow(clamp(1.-abs(dot(VIEW,normalize(NORMAL))),0.,1.),3.);
	ALBEDO=vec3(.045,.062,.068)*(1.+.13*(dirt.b-.5));
	SPECULAR=.68;
	METALLIC=.18;
	ROUGHNESS=.075+.062*dirt.b;
	ALPHA=.42+.36*fres+.065*dirt.b;
}
