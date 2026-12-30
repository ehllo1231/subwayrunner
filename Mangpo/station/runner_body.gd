extends Node3D
## Camera-relative athlete. All pivots are modelled in metres from the proximal
## joint. Playback is driven by actual travel, so a blocked player cannot cycle.
const KIT := preload("res://runner/kit.glb")
const CLOTH := preload("res://runner/cloth.gdshader")
const COLORS := {
	"rib":["d1ccc2",.89,.94], "shell":["dfdad1",.87,.80],
	"pants":["34363b",.86,.84], "skin":["e5b497",.57,0.], "nail":["efc1ab",.44,0.],
	"binding":["596676",.74,.75], "sock":["171c28",.88,1.],
	"signal":["f7a531",.58,.2], "suede":["546479",.86,.84],
	"outsole":["1f222b",.86,.1],
	"foam":["e1dfd6",.8,.11], "sole":["aab0b1",.55,.12],
	"weld":["697581",.61,.2], "mesh":["bcc5cb",.79,1.6], "offwhite":["f3eee3",.88,1.25]
}
var _parts := {}
var _travel := Vector3.FORWARD
var _previous := [Vector3.ZERO,Vector3.ZERO]
var _wrists := [Vector3.ZERO,Vector3.ZERO]
var _first := true

func _init():
	name = "Runner"
	var kit := KIT.instantiate()
	var mats := {}
	for key in COLORS:
		var data:Array = COLORS[key]
		var mat := ShaderMaterial.new()
		mat.shader = CLOTH
		mat.set_shader_parameter("tint",Color(data[0]))
		mat.set_shader_parameter("rough",data[1])
		mat.set_shader_parameter("weave",data[2])
		if key in ["skin","nail"]: mat.set_shader_parameter("dermis",1.)
		if data.size()>=4:
			mat.set_shader_parameter("metal",data[3])
		mats[key] = mat
	for source:MeshInstance3D in kit.find_children("*","MeshInstance3D",true,false):
		var part := String(source.name)
		var pair := []
		for i in (1 if part in ["Hip","Shirt"] else 2):
			var item := MeshInstance3D.new()
			item.name = part + ("L" if i==0 else "R")
			item.mesh = source.mesh
			item.layers = 256
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			item.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			for j in item.mesh.get_surface_count():
				var slot := item.mesh.surface_get_material(j).resource_name
				item.set_surface_override_material(j,mats[slot])
			add_child(item)
			pair.append(item)
		_parts[part] = pair
	kit.free()

func _place(part:String, i:int, p:Vector3, rot:Basis):
	_parts[part][i].transform = Transform3D(rot,p)

func _mirror(i:int, scale_y:=1.) -> Basis:
	return Basis.from_scale(Vector3(1. if i else -1.,scale_y,1.))

# Project the pole onto the elbow/knee plane. A small amount of lengthening
# keeps the ankle on a descending tread during the last part of push-off.
func _chain(a:String,b:String,i:int,start:Vector3,end:Vector3,pole:Vector3,l1:float,l2:float) -> Basis:
	var d := start.distance_to(end)
	var n := start.direction_to(end)
	var stretch := maxf(1.,d/(l1+l2-.0005))
	l1 *= stretch
	l2 *= stretch
	var along := (d*d + l1*l1 - l2*l2)/maxf(.00001,2.*d)
	var bend := (pole - n*n.dot(pole)).normalized()
	var j := start + n*along + bend*sqrt(maxf(0.,l1*l1-along*along))
	var first := Basis(Quaternion(Vector3.DOWN,start.direction_to(j)))
	var second := Basis(Quaternion(Vector3.DOWN,j.direction_to(end)))
	var mirror := _mirror(i,stretch)
	_place(a,i,start,first*mirror)
	_place(b,i,j,second*mirror)
	return second

func _surface(walker, local_pt:Vector3, ground:float, lead_in:float) -> float:
	var pt := transform * local_pt
	var h:float = walker._floor(Vector2(pt.x,pt.z),ground)
	if not is_finite(h) or absf(h-ground)>.47:
		return 0.
	# The collider interpolates between nosings. Feet stand on the individual
	# stone treads or escalator combs, while the camera follows the smooth slope.
	var rise := .15
	if h>0. and h<5.4 and pt.z>0.:
		rise = .2
	elif h>5.4 and pt.z<-35.4 and (absf(pt.x+9.16)<.54 or absf(pt.x-28.84)<.54):
		rise = .2
	elif pt.z>=37. and pt.z<=39.4 and pt.x>=8.93 and pt.x<11.:
		return h-ground
	# The toe has to clear the next riser before crossing its leading edge.
	# Fade this anticipation out during stance so the planted sole stays flat.
	var t := h/rise
	return (floorf(t)+smoothstep(.5-lead_in,.5,t-floorf(t)))*rise-ground

func _leg(s:Dictionary, walker, i:int, hip:Vector3, dt:float):
	var side := 1. if i else -1.
	var t := fposmod(s.phase + (PI if i else 0.),TAU)/TAU
	var run:float = s.sprint
	var amount:float = s.moving
	var slope := absf(s.stairs)
	var stride:float = s.stride
	# Stride is the distance between alternate footfalls. The planted foot
	# travels back at exactly the ground speed for constant rate motion.
	var reach := lerpf(.362,.382,run) - .106*slope + .068*maxf(0.,s.stairs)
	var stance := minf(.505,reach/stride)
	var u := clampf((t-stance)/(1.-stance),0.,1.)
	var swing := sin(u*PI)
	var along := (1.-2.*t/stance) if t<stance else -cos(u*PI)
	# While in flight each shoe swings back, then reaches forward. Match
	# the speed of the belt of ground at both ends of the support phase.
	var recovery := u*(1.-u)*pow(1.-2.*u,5.)
	var lead_out := 2.*(1.-stance)/stance * recovery
	along -= .67 * run * (1.-slope) * lead_out
	var centre := Vector3((.119+.021*slope-.014*run)*side,0.,.005+(.105+.064*run*(1.-slope)-.065*slope)*amount)
	var p := centre + _travel * (stride*stance*along*amount)
	# Keep the shins apart on a sidestep. The passing foot moves forward.
	if p.x * side < .075:
		p.z -= minf(.16,(.075-side*p.x)*.48)
		p.x = .075*side
	var elevation:float = s.pos.y-s.ground_y
	var air:float = minf(s.air,smoothstep(0.,.21,elevation))
	var lead := .5-.5*side*cos(s.phase)
	var tuck := smoothstep(-4.,-1.,s.vy)
	# Reach beyond the nosing during swing. On the return path, open the hip
	# slightly so the raised knee and the boot do not move in the same plane.
	var kick := smoothstep(.45,.87,u)*(1.-smoothstep(.89,1.,u))
	p += _travel*((.066+.046*slope)*kick*amount)
	p = p.lerp(Vector3(side*.142,0.,.137-.373*lead+.068*(1.-tuck)),air)
	if not _first:
		var last:Vector3 = _previous[i]
		p = Vector3(last.x,0.,last.z).move_toward(p,lerpf(9.,5.65,s.air)*dt)
	var roll := (.13*exp(-17.*t) - (.39+.22*slope)*smoothstep(.72,1.,t/stance)*(1.-smoothstep(.14,.82,u))) * amount
	roll = lerpf(roll+.115*kick*slope*amount,-.13-.37*(1.-lead)*tuck,air)
	var yaw := -side*.1 + clampf(-_travel.x*.24*amount,-.23,.23)
	var heading := Basis(Vector3.UP,yaw)
	var angle := heading * Basis(Vector3.RIGHT,roll)
	var lead_in := .001+.47*maxf(s.air,amount*lerpf(.38,1.,smoothstep(.01,.24,swing)))
	var floor_y := _surface(walker,p+heading*Vector3.FORWARD*.065,s.ground_y,lead_in)
	var clearance := .098*cos(roll) + maxf(.049*sin(roll),-.151*sin(roll))
	var flex := swing*(1.+.37*run*(1.-slope)*cos(u*PI))
	var lift := flex*(.092+.142*run+.083*slope)*amount*(1.-.42*kick*slope)
	p.y = lerpf(floor_y+clearance+lift,clearance+.035+tuck*(.078+lead*.155),air)
	var contact := floor_y + clearance
	if slope>.02 or absf(floor_y)>.018:
		for end in [Vector3(0.,-.096,-.152),Vector3(0.,-.098,.047)]:
			var edge:Vector3 = angle*end
			contact = maxf(contact,_surface(walker,p+edge,s.ground_y,lead_in)-edge.y)
	# Let the trailing heel lift from its tread before over-extending a knee.
	var lateral_sq := Vector2(p.x-hip.x,p.z-hip.z).length_squared()
	p.y = maxf(p.y,hip.y-sqrt(maxf(0.,.855*.855-lateral_sq)))
	if not _first:
		# Bound the displacement introduced by changing treads and touchdown.
		var old_y:float = _previous[i].y
		if absf(old_y-p.y)<.62:
			p.y = move_toward(old_y,p.y,6.2*dt)
	p.y = maxf(p.y,contact-elevation)
	_previous[i] = p
	var open := smoothstep(.095,.24,p.y)*.12+.053*slope+.14
	_chain("Thigh","Shin",i,hip,p,Vector3(open*side,0.,-1.),.423,.416)
	_place("Foot",i,p,angle*_mirror(i))

func _arm(s:Dictionary, i:int, shoulder:Vector3, dt:float):
	var side := 1. if i else -1.
	var phase:float = s.phase
	var counter := side*cos(phase-.16)
	var swing := counter * (1.-1.8*maxf(0.,_travel.z))
	var hang := Vector3(side*.053,-.552,-.130)
	var walk := Vector3(side*(.051-.024*swing),-.485+.052*swing+.054*swing*swing,-.133-.249*swing)
	# Drive the elbow from the shoulder. The forearm stays braced across
	# the reversal instead of dropping almost straight at the bottom.
	var climb := maxf(s.stairs,0.)
	var effort := minf(1.,s.sprint*(1.+.22*climb))
	var watch := smoothstep(.38,1.22,-s.pitch)
	var stroke := phase+.065
	var drive := side*(.963*cos(stroke)+.037*cos(3.*stroke))*(1.-1.79*maxf(0.,_travel.z))
	var amp:float = s.arm_gain
	var upper := deg_to_rad(-2.5-5.*watch+(37.5-3.*watch)*drive*amp)
	var flex := deg_to_rad(99.-4.*watch+4.5*drive+2.1*side*sin(stroke)+climb*2.)
	var fore := upper+flex
	var across := .056+.008*watch+.057*absf(s.stairs)-.009*drive
	var elbow := Vector3(side*across,-.311*cos(upper),-.311*sin(upper))
	var inside := .034+.039*drive
	var radius := sqrt(.264*.264-inside*inside)
	var run := elbow+Vector3(-side*inside,-radius*cos(fore),-radius*sin(fore))
	run += Vector3(side*.009*watch+.031*absf(s.stairs),.107*(1.-watch),-.068*(1.-watch))*(.5+.5*drive)
	var delta := hang.lerp(walk.lerp(run,effort),smoothstep(0.,1.,s.moving))
	var fly := clampf(s.vy*.22,-1.,1.)
	var balance := sin(1.7*fly+side*.19)
	var jump := Vector3(side*(.149-.066*counter-.045*fly),
		-.118+.071*counter+.129*balance-.159*watch,-.352-.068*counter-.039*fly+.057*watch)
	var wrist := shoulder + delta.lerp(jump,smoothstep(0.,1.,s.air))
	var impact := clampf(s.dip/.103,0.,1.)
	wrist += Vector3(side*.056,-.123,.081)*impact
	if not _first: wrist = _wrists[i].move_toward(wrist,6.2*dt)
	wrist = shoulder + (wrist-shoulder).limit_length(.577)
	_wrists[i] = wrist
	var pump:float=effort*s.moving*(1.-s.air)
	var pole := Vector3(side*.30,-.87,1.).lerp(elbow.normalized(),pump)
	var hand := _chain("Upper","Sleeve",i,shoulder,wrist,pole,.316,.264)
	hand = hand*Basis(Vector3.UP,side*(.12+.23*pump+.04*drive*s.moving))*Basis(Vector3.RIGHT,-.105+.075*pump)
	_place("Hand",i,wrist,hand*_mirror(i))
	var curl:float=lerpf((.125+effort*(.852+.021*drive))*s.moving,.238+.067*fly,s.air)
	_parts["Hand"][i].set_blend_shape_value(0,curl)

func pose(state:Dictionary, walker, delta:float):
	if delta<=0.:
		_first = true
		_travel = Vector3.FORWARD
		_previous.fill(Vector3.ZERO)
		_wrists.fill(Vector3.ZERO)
	transform = Transform3D(Basis(Vector3.UP,state.yaw),state.pos)
	if state.speed>.05:
		var v:Vector3 = state.local
		_travel = _travel.lerp(v.normalized(),1. if _first else 1.-exp(-29.*delta))
	var gait:float = state.moving*(1.-state.air)
	var beat:float = cos(state.phase)
	var run:float = state.sprint
	var sway := (.022-.007*run)*sin(state.phase-.28)*gait
	var inhale:float=state.breathing
	var watch := smoothstep(.75,1.43,-state.pitch)
	var height:float = .908-state.dip-.016*gait-.039*run-.019*gait*cos(2.*state.phase-.4)
	var pelvis := Vector3(sway+.017*state.lean,height,.168+.024*watch+.022*run)
	var hips := Basis(Vector3.UP,-.10*beat*gait)
	var shoulders := lerpf(.095*beat,.115*cos(state.phase+.12),run)*gait
	var coat := Basis(Vector3.UP,shoulders) * Basis(Vector3.RIGHT,-.032-.111*run-.016*state.bracing+.008*inhale)
	var chest := pelvis + Vector3(0.,.005*inhale,-.002*inhale)
	coat = Basis(Vector3.FORWARD,.056*state.lean) * coat
	_place("Hip",0,pelvis,hips)
	_place("Shirt",0,chest,coat * Basis.from_scale(Vector3(1.+.004*inhale,1.+.006*inhale,1.+.018*inhale)))
	for i in 2:
		var side := 1. if i else -1.
		_leg(state,walker,i,pelvis + hips*Vector3(.088*side,0.,0.),delta)
		_arm(state,i,chest + coat*Vector3(.203*side,.463+.002*inhale,-.008),delta)
	_first = false
