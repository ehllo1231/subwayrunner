shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
	vec2 d=abs(UV-.5)*2.;
	ALBEDO=vec3(.011,.009,.008);
	ALPHA=.63*(1.-smoothstep(.2,1.,pow(pow(d.x,3.)+pow(d.y,3.),.3333)));
}
