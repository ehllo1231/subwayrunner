shader_type spatial;
render_mode blend_mix,depth_draw_never;
uniform sampler2D grains:filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 eye=normalize(p-CAMERA_POSITION_WORLD);
	vec3 ray=eye*vec3(-1.,1.,1.);
	float fres=pow(1.-abs(ray.x),3.);
	vec3 grain=texture(grains,p.zy*vec2(.78,.62)).rgb;
	vec3 shade=vec3(.019,.037,.046);
	// Inside the saloon the windows reflect the actual light runs and seat bays.
	float inside=1.-smoothstep(1.46,1.57,abs(CAMERA_POSITION_WORLD.x-6.02));
	float d=(2.21-p.y)/max(ray.y,.0001);
	vec3 q=p+d*ray;
	float lamp=(1.-smoothstep(.05,.13+.007*d,abs(abs(q.x-6.02)-.77)));
	lamp*=.51+.49*smoothstep(.01,.054,abs(mod(q.z,1.2375)-.619));
	float wall_dist=2.9/max(.03,abs(ray.x));
	vec3 face=p+ray*wall_dist;
	float bay=abs(mod(face.z+2.475,4.95)-2.475);
	float paper=(1.-smoothstep(.055,.111,abs(face.y-1.99)))*step(bay,1.5);
	float sill=smoothstep(.818,.963,face.y)*(1.-smoothstep(.947,1.042,face.y));
	float seat=smoothstep(.354,.5,face.y)*(1.-smoothstep(.786,.922,face.y))*step(bay,1.6);
	float frame=smoothstep(1.44,1.68,bay)*(1.-smoothstep(1.96,2.13,bay));
	float rail=1.-smoothstep(.005,.023,abs(abs(mod(p.z+ray.z*.727/max(.015,abs(ray.x))+2.475,4.95)-2.475)-1.625));
	vec3 reflection=vec3(.35,.34,.30)*(.14*frame+.23*paper+.21*sill+.23*rail)+vec3(.027,.064,.109)*seat;
	reflection+=vec3(.7,.715,.72)*lamp*smoothstep(.15,.6,ray.y);
	float angle=ray.z/max(.1,abs(ray.x));
	float straps=1.-smoothstep(.009,.034,abs(mod(p.z+angle*.74+.246,.493)-.246));
	float y=p.y+ray.y*.738/max(.03,abs(ray.x));
	float loc=abs(mod(p.z+angle*.74,4.95)-2.475);
	y-=.047*smoothstep(1.52,1.75,loc);
	float detail=1.-smoothstep(.105,.285,fwidth(angle)*3.2);
	float handle=1.-smoothstep(.007,.019,abs(length(vec2(abs(mod(p.z+angle*.74+.246,.493)-.246),y-1.616))-.061));
	reflection+=mix(vec3(.075,.078,.078),vec3(.122,.084,.023),step(1.67,loc))*detail*(straps*smoothstep(1.67,1.73,y)*(1.-smoothstep(1.88,1.93,y))+handle);
	ALBEDO=shade;
	EMISSION=reflection*inside*(.69+.18*fres+.14*grain.g);
	ALPHA=.305+.19*fres+.056*grain.b;
	SPECULAR=.04;
	ROUGHNESS=.21;
}
