extends RefCounted
## Blend between the platform, ticket hall, upper passage and daylight.
## Elevations are the camera heights in this model, in metres.
const PLATFORM_AMBIENT := .301
const PLATFORM_EXPOSURE := .945
const HALL_AMBIENT := .267
const HALL_EXPOSURE := .91
const PASSAGE_AMBIENT := .253
const OUTDOOR_AMBIENT := .60
const OUTDOOR_EXPOSURE := .755

const Walk=preload("res://station/walk.gd")

static func canopy(eye:Vector3) -> float:
	var cover=0.
	for id in Walk.EXITS:
		var p=Walk.Access.local(id,eye)
		var z=p.z
		if absf(p.x)<2.86 and z>0. and z<13.7:
			cover=maxf(cover,(1.-smoothstep(1.78,2.86,absf(p.x)))*(1.-smoothstep(10.,13.7,z)))
	return cover

static func apply(eye:Vector3,env:Environment,reflection:Environment,sun:DirectionalLight3D,lights_on:bool,trim_ev:float):
	var upper=smoothstep(1.78,6.72,eye.y)
	var passage=smoothstep(35.5,41.5,eye.z)*upper
	var day=smoothstep(8.60,12.42,eye.y)
	var shelter=canopy(eye) if day>0. else 0.
	day*=1.-shelter*.82
	var indoor=lerpf(PLATFORM_AMBIENT,HALL_AMBIENT,upper)
	var ambient=lerpf(indoor,PASSAGE_AMBIENT,passage)
	var exposure=lerpf(PLATFORM_EXPOSURE,HALL_EXPOSURE,upper)
	env.ambient_light_color=Color("fff9f6").lerp(Color("eaf1ff"),day)
	env.ambient_light_energy=lerpf(ambient,OUTDOOR_AMBIENT,day)
	env.tonemap_exposure=lerpf(exposure,OUTDOOR_EXPOSURE,day)*pow(2.,trim_ev)
	# Reflections see the same fill as the main camera. They never include the sky.
	reflection.ambient_light_color=env.ambient_light_color
	reflection.ambient_light_energy=env.ambient_light_energy
	reflection.tonemap_exposure=lerpf(exposure,OUTDOOR_EXPOSURE,day)
	sun.light_energy=2.08*day
	sun.visible=day>.02 and lights_on
