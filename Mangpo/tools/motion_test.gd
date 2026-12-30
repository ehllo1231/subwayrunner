extends SceneTree
## Exercise the live controller over real platform, gate, stair and exit profiles.
const Move = preload("res://station/locomotion.gd")
const START := Vector3(2.12,1.62,8.03)
const F := Vector3.FORWARD
const STOP := Vector3.ZERO
var scene
var walker
var failures := 0
var checks := 0
var contacts := 0
var lands := 0

func _initialize():
	run.call_deferred()

func check(ok:bool, label:String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func on_step(_pos:Vector3, _left:bool, _speed:float, impact:float):
	contacts += 1
	if impact > 0.: lands += 1

func travel(m, axis:Vector3, sprint:bool, frames:int, hz:=60):
	for i in frames: m.advance(walker,1./hz,axis,0.,sprint)

func course(hz:int):
	var m=Move.new(START)
	m.footfall.connect(on_step)
	contacts=0
	lands=0
	travel(m,F,false,hz,hz)
	check(is_equal_approx(m.speed,Move.WALK),"walking pace")
	check(contacts==2,"walking steps %d at %d Hz"%[contacts,hz])
	travel(m,F,true,hz,hz)
	check(is_equal_approx(m.speed,Move.RUN),"running pace")
	var before:Vector3=m.anchor
	m.request_jump()
	var peak:=0.
	var landing_at:=0.
	var compression:=0.
	for frame in hz:
		if frame==roundi(.22*hz): m.request_jump()
		m.advance(walker,1./hz,F,0.,true)
		if m.airborne and frame>=hz*.3: landing_at=float(frame+1)/hz
		peak=maxf(peak,m.height)
		compression=maxf(compression,m.dip)
	check(lands==1 and peak>.44 and peak<.50 and landing_at>=.45 and landing_at<=.6,"ballistic arc or repeat")
	check(compression>.053 and compression<.13,"landing dip %.3f"%compression)
	check(m.height==0. and absf(m.anchor.distance_to(before)-Move.RUN)<.01,"preserve running speed")
	before=m.anchor
	travel(m,STOP,false,hz,hz)
	var coast:float=before.distance_to(m.anchor)
	check(coast>.45 and coast<1.1 and m.speed==0.,"braking distance")
	check(absf(m.anchor.z+5.75)<.20,"course final position "+str(m.anchor))
	print("%d Hz   peak %.3f   brake %.3f   z %.3f   dip %.3f"%[hz,peak,coast,m.anchor.z,compression])

func terrain():
	for island in [0.,16.92]:
		for side in [-1.,1.]:
			var m=Move.new(Vector3(island+.7,1.62,10.6*side))
			var dir=Vector3.BACK*side
			var jumped=false
			for i in 420:
				if not jumped and m.anchor.y>2.45:
					m.request_jump()
					jumped=true
				travel(m,dir,true,1)
				if absf(m.anchor.z)>25.1: break
			check(jumped and not m.airborne and absf(m.anchor.y-7.02)<.01,"ascent "+str(m.anchor))
			travel(m,STOP,false,38)
			jumped=false
			var peak:=0.
			for i in 420:
				if not jumped and m.anchor.y<6.2:
					m.request_jump()
					jumped=true
				travel(m,-dir,true,1)
				peak=maxf(peak,m.height)
				if absf(m.anchor.z)<11.6: break
			check(jumped and not m.airborne and absf(m.anchor.y-1.62)<.01 and peak<.85,"descent "+str(m.anchor)+" "+str(peak))
		var sign_x=1. if island==0. else -1.
		for z in [-19.5,19.5]:
			var through=Move.new(Vector3(island+2.94*sign_x,7.02,z))
			travel(through,Vector3.RIGHT*sign_x,true,18)
			through.request_jump()
			travel(through,Vector3.RIGHT*sign_x,true,55)
			check(absf(through.anchor.x-island)>7.4 and not through.airborne,"gate "+str(through.anchor))
			var post=Move.new(Vector3(island+2.94*sign_x,7.02,z+.54))
			travel(post,Vector3.RIGHT*sign_x,true,13)
			post.request_jump()
			travel(post,Vector3.RIGHT*sign_x,true,80)
			check(absf(post.anchor.x-island)<3.8 and post.speed==0.,"jump through housing "+str(post.anchor))
	var exit=Move.new(Vector3(-57.3,12.42,55.9))
	for i in 305:
		if i==60: exit.request_jump()
		travel(exit,Vector3.RIGHT,true,1)
		if exit.anchor.x> -43.1: break
	check(absf(exit.anchor.y-8.22)<.01 and exit.anchor.x> -43.1 and not exit.airborne,"exit 5 "+str(exit.anchor))

func response():
	var m=Move.new(START)
	m.footfall.connect(on_step)
	travel(m,F,false,3)
	check(m.speed>.25 and m.speed<1.,"walk acceleration")
	travel(m,F,true,60)
	travel(m,-F,true,2)
	check(m.velocity.z<0. and m.speed<Move.RUN,"reverse braces")
	travel(m,-F,true,20)
	check(m.velocity.z>0. and m.speed<Move.RUN,"reverse completed")
	m=Move.new(START)
	travel(m,Vector3(1,0,-1),true,38)
	check(m.speed<=Move.RUN,"diagonal acceleration")
	travel(m,Vector3.RIGHT,true,66)
	m=Move.new(Vector3(2.4,1.62,0.))
	travel(m,Vector3.RIGHT,true,66)
	var phase:float=m.phase
	contacts=0
	m.footfall.connect(on_step)
	travel(m,Vector3.RIGHT,true,120)
	check(m.speed==0. and m.phase==phase and contacts==0 and m.anchor.x<=3.94,"no gait at screen door %s"%str([m.anchor,m.speed,m.phase,phase,contacts]))
	m=Move.new(START)
	travel(m,F,true,40)
	m.request_jump()
	travel(m,F,true,9)
	travel(m,-F,true,10)
	check(m.airborne and m.velocity.z<-5.2,"midair steering limit")
	lands=0
	m.footfall.connect(on_step)
	travel(m,F,true,11)
	m.request_jump()
	travel(m,F,true,85)
	check(lands==2,"buffered landing jump")
	m=Move.new(START)
	m.request_jump()
	travel(m,STOP,false,3)
	check(m.dip>.02 and not m.airborne,"pre-jump loading")
	travel(m,STOP,false,80)
	check(m.anchor==START and m.height==0. and absf(m.dip)<.003,"standing jump recovery")

func key(k:int, echo:=false):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.pressed=true
	ev.echo=echo
	scene._unhandled_input(ev)

func viewer():
	scene.goto_view(14)
	key(KEY_N)
	key(KEY_SPACE)
	var exposure=scene.env.tonemap_exposure
	for i in 19: scene.drive(1./60.,STOP,false)
	check(scene.motion.height>.46 and scene.stage.get_node("Up").visible and not scene.outside.visible,"underpass layer")
	check(is_equal_approx(scene.env.tonemap_exposure,exposure),"jump exposure")
	key(KEY_F)
	key(KEY_F)
	check(not scene.free and scene.motion.height==0. and scene.cam.position==scene.VIEWS[14][1],"fly reset")
	scene.goto_view(0)
	for i in 50: scene.drive(1./60.,F,true)
	check(scene.cam.fov>scene.base_fov+4.,"speed FOV")
	key(KEY_M)
	scene.drive(.016,F,true)
	check(scene.cam.position==scene.motion.anchor and scene.cam.fov==scene.base_fov,"reduced motion")
	key(KEY_SPACE,true)
	scene.drive(.12,F,true)
	check(not scene.motion.airborne and scene.muted,"space echo and mute")
	key(KEY_F6)
	key(KEY_SPACE)
	scene.drive(.11,STOP,false)
	check(scene.tour==null and scene.motion.airborne,"tour to jump")

func send_key(code:int, down:bool):
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.physical_keycode=code
	ev.pressed=down
	ev.shift_pressed=down and code==KEY_SHIFT
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func bindings():
	scene.goto_view(0)
	send_key(KEY_W,true)
	for frame in 25: scene._process(1./60.)
	check(is_equal_approx(scene.motion.speed,Move.WALK),"W key")
	send_key(KEY_SHIFT,true)
	for frame in 38: scene._process(1./60.)
	check(is_equal_approx(scene.motion.speed,Move.RUN),"W + Shift")
	send_key(KEY_SPACE,true)
	for frame in 14: scene._process(1./60.)
	check(scene.motion.airborne and scene.motion.height>.25,"Space")
	for frame in 50: scene._process(1./60.)
	check(not scene.motion.airborne and scene.motion.height==0.,"no repeat")
	for code in [KEY_SPACE,KEY_SHIFT,KEY_W]: send_key(code,false)
	for frame in 25: scene._process(1./60.)
	check(scene.motion.speed==0.,"released keys")

func tuning_ranges():
	var settings=scene.Settings.new()
	for page in settings.ROWS:
		for spec in page:
			settings.assign(spec,-1234.)
			check(is_equal_approx(settings.values[spec[0]],spec[3]),"lower "+spec[0])
			settings.assign(spec,1234.)
			check(is_equal_approx(settings.values[spec[0]],spec[4]),"upper "+spec[0])
	# The same enhanced jump has its full height in clear space but is
	# limited by actual headroom when directly under the platform sign.
	settings.values.load_ms=0.
	for z in [2.33,8.03]:
		var high=Move.new(Vector3(2.13,1.62,z),settings)
		high.request_jump()
		var max_y=0.
		for frame in 180:
			travel(high,STOP,false,1,120)
			max_y=maxf(max_y,high.height)
		if z<3.: check(max_y>.48 and max_y<.58,"sign clearance "+str(max_y))
		else: check(absf(max_y-1.2)<.01,"unobstructed high jump")
		check(not high.airborne and high.anchor.y<1.63,"settled")
	settings.reset()
	for extreme in [3,4]:
		for page in settings.ROWS:
			for spec in page: settings.assign(spec,spec[extreme])
		var m=Move.new(START,settings)
		travel(m,F,false,150)
		check(is_equal_approx(m.speed,settings.values.walk),"changed walk")
		travel(m,F,true,150)
		check(is_equal_approx(m.speed,settings.values.run),"changed run")
		m.request_jump()
		travel(m,F,true,90)
		check(m.camera_position(0.,false).is_finite() and m.speed<=settings.values.run+.01 and not m.airborne,"extreme jump")
		travel(m,STOP,false,100)
		check(m.speed==0.,"extreme brake")

func boarding():
	# A single large translation can jump a seam between two collider ranges.
	# Walk each doorway at a speed below the collision subdivision threshold.
	for bay in range(-12,12):
		var z=(bay+.5)*4.95
		for pace in [1.76,3.,5.]:
			for side in [-1.,1.]:
				var pos=Vector3(3.18 if side>0 else 6.02,1.62,z)
				var hero=Move.new(pos)
				hero.tuning.walk=pace
				travel(hero,Vector3.RIGHT*side,false,ceili((2.84/pace+.24)*60.))
				check(side*(hero.anchor.x-pos.x)>2.76 and hero.sprint<.001,"door %d pace %s side %s"%[bay,pace,side])
	for hz in [30,60,144]:
		scene.goto_view(2)
		for frame in int(2.90*hz):scene.drive(1./hz,F,false)
		check(absf(scene.motion.anchor.x-6.02)<.15,"start to saloon at %d Hz"%hz)
	var ride=Move.new(Vector3(6.02,1.62,-57.))
	travel(ride,Vector3.BACK,false,5100)
	check(ride.anchor.z>57. and ride.anchor.z<57.46,"whole consist at walking speed")
	for x in range(310,719):
		check(walker._floor(Vector2(x*.01,2.475),0.)==0.,"door sweep x=%s"%x)

func run():
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	walker=scene.walker
	for hz in [10,30,60,120,165]: course(hz)
	terrain()
	response()
	viewer()
	bindings()
	tuning_ranges()
	boarding()
	print("Movement checks ",checks,", failed ",failures)
	scene.free()
	quit(1 if failures>0 else 0)
