shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 tint:source_color = vec4(1.);
uniform float weave = 1.;
uniform float rough = .75;
uniform float metal = 0.;
uniform float dermis = 0.;
varying vec3 obj;

// All fine grain lives on the garment or the hand, with no screen-space noise.
void vertex() {
	obj = VERTEX;
}

void fragment() {
	float shadow = COLOR.r;
	if (dermis > .5) {
		// Occlusion in R, blood flow at joints and fingertips in G, pale
		// keratin along the free edge of the nail in B.
		float warm = COLOR.g;
		float edge = COLOR.b;
		vec3 grain = sin(obj.xyz * vec3(468., 343., 423.) + 2.4*cos(obj.yzx*258.));
		vec3 pores = sin(obj.yxz * vec3(2415., 2552., 2088.) + 2.1*sin(obj.xyz*1656.));
		float variation = dot(grain, vec3(.005)) + dot(pores, vec3(.005));
		float rim = pow(clamp(1.-dot(NORMAL, VIEW),0.,1.),3.);
		vec3 tone = tint.rgb * vec3(1.+.042*warm,1.-.22*warm,1.-.16*warm);
		tone = mix(tone,vec3(.93,.807,.67),edge*.88);
		vec3 bounce = mix(vec3(.38,.25,.21), vec3(1.), shadow);
		ALBEDO = tone * bounce * (1. + variation);
		EMISSION = tone * bounce * (.061+.063*rim) * vec3(1.,.76,.61);
		ROUGHNESS = clamp(rough + variation*1.8 - .046*warm, .32, .75);
		AO = mix(.51,1.,shadow);
		SPECULAR = .34;
	} else {
		// Soft brushed cotton and knitted cuffs, attenuated by distance.
		vec2 xy = vec2(UV.x + .25*UV.y, UV.y - .38*UV.x) * 3020.;
		vec2 filt = 1. - smoothstep(vec2(.6), vec2(3.25), fwidth(xy));
		vec2 textile = sin(xy) * filt;
		vec3 grain = sin(obj.xyz * vec3(383., 356., 429.) + 2.*cos(obj.yzx*147.));
		float thread = (dot(textile, vec2(.033, .045)) + dot(grain, vec3(.013))) * weave;
		if (rough > .88 && tint.r > .39) {
			float knit = atan(obj.z,obj.x)*108.;
			thread += .066*cos(knit)*(1.-smoothstep(1.,3.,fwidth(knit)));
		}
		ALBEDO = tint.rgb * (1. + thread) * mix(.1,1.,shadow);
		ROUGHNESS = clamp(rough - thread*.35, .22, .99);
		METALLIC = metal;
		AO = shadow;
		SPECULAR = .31;
	}
}
