shader_type spatial;
uniform sampler2D grains:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 tint:source_color;
uniform float fabric=0.0;
varying vec3 point;
varying vec3 norm;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 q=vec2(point.z,abs(norm.y)>.65?point.x:point.y);
	vec3 gr=texture(grains,q*.63).rgb;
	vec3 specks=texture(grains,q*4.6).rgb;
	float dist=length(point-CAMERA_POSITION_WORLD);
	if(fabric>.5){
		float weave=sin(q.x*1680.)*sin(q.y*2270.)*(1.-smoothstep(.13,.52,dist));
		float fleck=step(.625,specks.g)*.14+step(.59,gr.r)*.18;
		float pipe=smoothstep(.30,.48,abs(fract(2.193*q.x+.5)-.5));
		ALBEDO=tint*(.99+.16*weave+.75*(specks.r-.5)+.23*(gr.b-.5)+fleck-.12*pipe);
		ROUGHNESS=.87;
		RIM=.21;
		RIM_TINT=.7;
	} else {
		vec3 eye=normalize(point-CAMERA_POSITION_WORLD);
		vec3 r=reflect(eye,normalize(norm));
		vec3 hit=point+r*2.20/max(.001,r.y);
		float foot=abs(point.x-6.02);
		float cover=smoothstep(.65,1.25,foot)*(1.-smoothstep(1.58,1.86,abs(mod(point.z+2.475,4.95)-2.475)));
		float line=1.-smoothstep(.038,.34+.055*dist,abs(abs(hit.x-6.02)-.77)+.24*(gr.g-.5));
		float flick=.84+.16*smoothstep(0.,.15,abs(mod(hit.z,1.2375)-.61875));
		ALBEDO=tint*(.96+.21*(gr.b-.5)+.75*(specks.g-.5)-.50*cover)+.044*step(.72,specks.r);
		ROUGHNESS=.38+.14*(gr.b-.5);
		EMISSION=vec3(.26,.25,.23)*line*flick*(1.-cover)*smoothstep(.04,.36,r.y);
	}
}
