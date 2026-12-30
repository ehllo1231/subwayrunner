extends SceneTree
## Godot --headless --path . --script res://tools/walk_test.gd
## The route tests are model-space checks, independent of capture camera paths.
const Walk=preload("res://station/walk.gd")
const Hall=preload("res://station/hall.gd")
const Palette=preload("res://station/palette.gd")
const EYE=1.62
var walker
var failed=0
var checked=0
var routes=0
var length_walked=0.0

func _initialize():
	_run.call_deferred()

func _run():
	var floor_root=Node3D.new()
	root.add_child(floor_root)
	floor_root.position.y=5.4
	var hall=Hall.new(floor_root,Palette.new().materials(GradientTexture2D.new()))
	hall.build()
	if hall.keep_out.size()<40:
		push_error("Incomplete B1 geometry")
		quit(1)
		return
	walker=Walk.new(hall.keep_out)
	var scene=Node3D.new()
	floor_root.add_child(scene)
	var road=preload("res://station/road.gd").new(scene,hall.m)
	road.build(walker)
	print("Built street with ",walker._street.size()," obstacles")
	print("Built B1 with ",hall.keep_out.size()," physical obstacles")
	for island in [0.,16.92]:
		for sign_z in [-1,1]:
			for id in range(1,9):
				_round_trip(island,sign_z,id)
	_blocks()
	print("Round trips ",routes,"/32, checks ",checked,", failed ",failed,", travelled ",roundi(length_walked)," m")
	floor_root.free()
	quit(0 if failed==0 and routes==32 else 1)

func _point(x:float,z:float,y:=5.4) -> Vector3:
	return Vector3(x,y+EYE,z)

func _round_trip(island:float,s:int,id:int):
	var name="island=%.2f core=%d exit=%d" % [island,s,id]
	var inner=1 if island==0 else -1
	var cx=island+(-.8 if s>0 else .70)
	var target:Vector3=Walk.EXITS[id]
	var d=Walk.forward(id)
	var right=Walk.right_of(id)
	var side=island>0 and id in [1,8]
	var base=target+right*(-1.38 if side else 0.)+Vector3.UP*EYE
	var mid=3.66 if s>0 else 2.88
	var through=[
		_point(island+2.12,0.,0.),
		_point(island+2.12,10.72*s,0.),
		_point(cx,10.72*s,0.),
		_point(cx,12.75*s,0.),
		_point(cx,(12.75+mid)*s,1.35),
		_point(cx,18.75*s,2.7),
		_point(cx,(24.75-mid)*s,4.05),
		_point(cx,24.75*s),
		_point(cx,26.1*s),
		_point(island+2.94*inner,26.1*s),
		_point(island+2.94*inner,19.5*s),
		_point(island+4.8*inner,19.5*s),
		_point(8.46,19.5*s)
	]
	if id in [1,8]:
		var x=27.46 if id==1 else -10.54
		through.append_array([_point(8.46,-32.1),_point(x,-32.1),_point(x,-44.),_point(base.x,-44.)])
	elif id in [2,3]:
		through.append_array([_point(8.46,32.1),_point(14.31 if id==2 else 30.9,32.1)])
		if id==2: through.append(_point(14.31,43.4))
	else:
		var slope_x=10.06 if s<0 else 7.39
		through.append_array([
			_point(8.46,36.1),_point(slope_x,36.1),_point(slope_x,37.),
			_point(slope_x,38.2,6.),_point(slope_x,39.4,6.6),_point(slope_x,40.2,6.6),
			_point(7.69 if s>0 else 9.23,40.2,6.6),_point(7.69 if s>0 else 9.23,43.,6.6),_point(7.69 if s>0 else 9.23,52.5,6.6),
			_point(-30.2,52.5,6.6)
		])
		if id in [4,5]: through.append(_point(-31.,55.9,6.6))
		if id==4: through.append(_point(-32.6,55.9,6.6))
		if id==6: through.append(_point(-30.2,29.2,6.6))
	var rise=10.8-target.y
	var quarter=3.66 if side else 2.88
	for pair in [[0.,0.],[quarter,.25],[6.,.5],[12.-quarter,.75],[12.,1.],[14.3,1.]]:
		through.append(base+d*pair[0]+Vector3.UP*rise*pair[1])
	var here:Vector3=through[0]
	for leg in 2:
		for j in range(1,through.size()):
			var end:Vector3=through[j]
			var delta=Vector3(end.x-here.x,0,end.z-here.z)
			var actual=walker.move(here,delta)
			checked+=1
			if actual.distance_to(end)>.008:
				failed+=1
				printerr(name," leg ",leg," waypoint ",j,": ",here," => ",actual,", expected ",end)
				return
			length_walked+=actual.distance_to(here)
			here=actual
		through.reverse()
	routes+=1
	print("PASS ",name,"  ",(through.size()-1)*2," waypoints")

func _stop(name:String, start:Vector3, delta:Vector3, min_d:float, max_d:float):
	var end=walker.move(start,delta)
	var actual=start.distance_to(end)
	checked+=1
	if actual<min_d or actual>max_d:
		failed+=1
		printerr(name,": moved ",actual," m from ",start," to ",end)

func _blocks():
	for cx in [0.,16.92]:
		_stop("central pillar",_point(cx+2,0,0),Vector3.LEFT*8,1.,1.19)
		_stop("information cabinet",_point(cx+2,1.24,0),Vector3.LEFT*3,1.38,1.48)
		_stop("air filter",_point(cx-2,-8.79,0),Vector3.RIGHT*3,.50,.60)
		_stop("bin",_point(cx+2,5.54,0),Vector3.LEFT*3,1.43,1.55)
		_stop("screen door",_point(cx+2,0,0),Vector3.RIGHT*8,1.83,2.)
		_stop("lift B2",_point(cx+2.92,34.,0),Vector3.LEFT*8,1.34,1.52)
		_stop("lift B1",_point(cx,32.),Vector3.BACK*4,.56,.71)
		for s in [-1,1]:
			_stop("B2 side",_point(cx+3,s*19.,0.),Vector3.LEFT*3,.91,1.11)
			_stop("B1 guard",_point(cx+3,s*19.),Vector3.LEFT*3,.91,1.11)
			_stop("B2 back",_point(cx+.7,s*26.4,0),Vector3.FORWARD*s*4.,1.34,1.54)
		_stop("escalator divider",_point(cx+.8,18.75,2.7),Vector3.LEFT*3,.36,.48)
	_stop("waiting bench",_point(7.35,23.72),Vector3.LEFT*3.,1.45,1.58)
	_stop("book locker",_point(7.35,26.71),Vector3.LEFT*3.,1.44,1.57)
	_stop("post box",_point(-42.37,30.69,10.8),Vector3.BACK*4.,.91,1.02)
	_stop("gate housing",_point(2.94,20.04),Vector3.RIGHT*6.,.65,.83)
	_stop("rail",_point(2.95,2.82),Vector3.RIGHT*8.,1.48,1.7)
	_stop("underpass glass",_point(7.0,41.,6.6),Vector3.BACK*5,1.62,1.82)
	for side in [-1,1]:
		_stop("underpass stile",_point(8.46+side*1.25,41.,6.6),Vector3.BACK*4,1.62,1.82)
		_stop("underpass opening",_point(8.46+side*.76,41.,6.6),Vector3.BACK*4,3.99,4.01)
	_stop("door center",_point(8.46,41.,6.6),Vector3.BACK*4.,1.62,1.82)
	_stop("stair divider",_point(7.6,38.2,6.),Vector3.RIGHT*4,1.02,1.17)
	for id in Walk.EXITS:
		var p=Walk.EXITS[id]
		var f=Walk.forward(id)
		var r=Walk.right_of(id)
		var base=_point(p.x,p.z,10.8)
		_stop("side of exit "+str(id),base+f*(2.1 if id==8 else 6.)+r*3.65,-r*7,.86,1.1)
		_stop("rear of exit "+str(id),base-f*1.32,f*9.,1.,1.18)
	for z in [29.,74.]:
		_stop("crosswalk EW",_point(-24.,z,10.8),Vector3.RIGHT*40.6,40.5,40.7)
	_stop("crosswalk N",_point(-29.,33.6,10.8),Vector3.BACK*18.,17.9,18.1)
	_stop("crosswalk S",_point(21.,49.6,10.8),Vector3.BACK*20.,19.9,20.1)
	for i in range(-12,12):
		var z=(i+.5)*4.95
		_stop("board "+str(i),_point(3.,z,0.),Vector3.RIGHT*3.02,3.01,3.03)
		_stop("exit "+str(i),_point(6.02,z,0.),Vector3.LEFT*3.02,3.01,3.03)
		_stop("closed door",_point(6.02,z,0.),Vector3.RIGHT*3.,1.,1.18)
		_stop("jamb",_point(3.,z+.86,0.),Vector3.RIGHT*4.,.89,.96)
	_stop("through all cars",_point(6.02,-57.,0.),Vector3.BACK*114.,113.98,114.02)
	_stop("cab",_point(6.02,57.,0.),Vector3.BACK*4.,.38,.46)
	_stop("bench seat",_point(6.02,9.9,0.),Vector3.RIGHT*2.,.57,.66)
