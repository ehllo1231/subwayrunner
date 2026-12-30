extends RefCounted
## A repeatable inspection run from exit 5 to the near face of platform 4.
## Distances follow our model, not the edit timings of the source recording.
const WAYPOINTS = [
	Vector2(-55.89,55.9),Vector2(-31.52,55.9),Vector2(-30.2,52.52),Vector2(7.69,52.52),
	Vector2(7.69,41.75), Vector2(7.53,40.24), Vector2(7.53,19.50),
	Vector2(2.94,19.50), Vector2(2.94,26.10), Vector2(.79,26.10),
	Vector2(.79,10.57), Vector2(-2.24,10.27), Vector2(-2.24,-5.38)
]
var path=Curve2D.new()
var distance:=0.
var length:=0.
var eye=Vector3(-55.89,12.42,55.9)
var yaw:=-PI/2.
var pitch:=-.32
var blocked:=false

func _init():
	path.bake_interval=.045
	path.add_point(WAYPOINTS.front())
	for i in range(1,WAYPOINTS.size()-1):
		var p:Vector2=WAYPOINTS[i]
		var a=p.direction_to(WAYPOINTS[i-1])
		var b=p.direction_to(WAYPOINTS[i+1])
		var radius=1.21 if i<=3 else (.63 if i in [7,8,9,10] else .55)
		path.add_point(p+a*radius,Vector2.ZERO,-a*radius*.63)
		path.add_point(p+b*radius,-b*radius*.63)
	path.add_point(WAYPOINTS.back())
	length=path.get_baked_length()

func tick(walker,delta:float) -> bool:
	var speed=1.56
	var incline=.065
	if eye.x< -42.2:
		speed=1.16
		incline=.41
	elif eye.z<41. and eye.z>36.5 and eye.x>6.:
		speed=1.17
		incline=.36
	elif eye.z<27. and eye.z>12.6 and abs(eye.x)<1.4:
		speed=.92
		incline=.446
	elif eye.x<6.73 and eye.x>3.35 and eye.z<21. and eye.z>18.:
		speed=1.04
		incline=.27
	distance=minf(length,distance+speed*delta)
	var at=path.sample_baked(distance)
	eye=walker.move(eye,Vector3(at.x-eye.x,0,at.y-eye.z))
	if at.distance_to(Vector2(eye.x,eye.z))>.08:
		blocked=true
		return false
	var look=path.sample_baked(minf(length,distance+1.91))-path.sample_baked(maxf(0.,distance-.38))
	var heading=atan2(-look.x,-look.y)
	# Glance towards the blue-topped gates, then at the screen doors on the left.
	if eye.x>6.9 and eye.z<29. and eye.z>21.:
		heading+=.39*sin((eye.z-21.)*PI/8.)
	if eye.y<3. and eye.x< -1.8 and eye.z<7.8:
		heading+=.69*smoothstep(0.,6.,6.-length+distance)
	yaw=lerp_angle(yaw,heading,1.-exp(-4.3*delta))
	pitch=lerpf(pitch,-incline,1.-exp(-2.74*delta))
	return distance<length
