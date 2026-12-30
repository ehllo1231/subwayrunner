shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never;
varying vec3 world;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float rim=pow(clamp(1.-abs(dot(n,VIEW)),0.,1.),3.);
	vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	// Long lamps parallel to the truss, reflected across the balustrade.
	float slope=clamp((world.z-14.07)/9.36,0.,1.);
	float plane=world.y-5.4*slope;
	float band=abs(plane+1.48*r.y-.85*r.z-1.76);
	float strip=1.-smoothstep(.022,.163,band);
	float on_truss=smoothstep(13.,14.5,world.z)*(1.-smoothstep(23.,25.,world.z));
	float join=smoothstep(.015,.12,abs(fract(world.z*.73+r.z)-.5));
	float green=exp(-5.*abs(plane-.4));
	ALBEDO=vec3(.014,.156,.084)*(.65+.58*green);
	METALLIC=.26;
	ROUGHNESS=.135;
	SPECULAR=.72;
	EMISSION=vec3(.033,.079,.066)*rim+on_truss*(vec3(.40,.62,.44)*strip*mix(.38,1.,join)+green*vec3(.016,.078,.025));
	ALPHA=.60+rim*.25;
}
