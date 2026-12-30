shader_type spatial;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL)));
	float streak=pow(max(0.,1.-abs(r.y-.015)),46.);
	vec3 q=p+r*(2.2-p.y)/max(.0001,r.y);
	float lamp=(1.-smoothstep(.07,.21,abs(abs(q.x-6.02)-.77)))*smoothstep(.04,.34,r.y);
	float band=.16+.12*cos(12.*r.y)+.095*step(.25,abs(r.x))+.12*r.y;
	ALBEDO=vec3(.39,.39,.38);
	ROUGHNESS=.204;
	METALLIC=.77;
	EMISSION=vec3(.87,.89,.91)*clamp(band+.19*streak+lamp*.53+.072*sin(11.*r.x),.023,.86);
}
