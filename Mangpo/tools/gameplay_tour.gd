extends SceneTree
## Reproducible F2 gameplay review of the shortened Mangpo copy. No camera teleports.
## Arguments from tools/playtest.ps1 are the map copy and the QA output directory.
const DT=1./60.
const BURSTS={"platform":16,"escalator":3,"hall":5,"tunnel":3,"fork":3,"street":3}
var game
var dest:String
var trace:FileAccess
var frame=0
var peak=0.
var errors=0
var walked=0.
var shots=0

func _initialize():
	run.call_deferred()

func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e,true)

func capture(label:String):
	var file=dest.path_join(label+".png")
	if root.get_texture().get_image().save_png(file)!=OK:
		push_error("Could not save "+label)
		errors+=1
	shots+=1

func step(axis:Vector3,fast:bool,label:String,shot:=""):
	var start:Vector3=game.motion.anchor
	game.drive(DT,axis,fast)
	frame+=1
	var eye:Vector3=game.motion.anchor
	var cam:Vector3=game.cam.position
	walked+=start.distance_to(eye)
	peak=maxf(peak,game.motion.height)
	trace.store_csv_line(PackedStringArray([str(frame),label,shot,str(eye.x),str(eye.y),str(eye.z),str(cam.x),str(cam.y),str(cam.z),str(game.cam.rotation.x),str(game.cam.rotation.y),str(game.cam.rotation.z),str(game.cam.fov),str(game.motion.height),str(game.motion.speed)]))
	# Keep all 60 Hz movement samples even on machines without enough GPU
	# memory for the whole route. Render every frame within chosen bursts.
	if frame==240: game.maps.timer.timeout.emit()
	if not shot.is_empty():
		await RenderingServer.frame_post_draw
		capture(shot)

func turn_to(yaw:float,pitch:float,label:String):
	var initial=Vector2(game.yaw,game.pitch)
	var count=maxi(4,ceili(absf(angle_difference(game.yaw,yaw))*12))
	for i in count:
		var alpha=float(i+1)/count
		game.yaw=lerp_angle(initial.x,yaw,alpha)
		game.pitch=lerpf(initial.y,pitch,alpha)
		await step(Vector3.ZERO,false,label)

# Forward and Shift+forward. Stop under the game's own deceleration.
func leg(label:String,goal:Vector2,fast:bool,pitch:float,burst:=-1,jump:=-1):
	var here=Vector2(game.motion.anchor.x,game.motion.anchor.z)
	var direction=here.direction_to(goal)
	await turn_to(atan2(-direction.x,-direction.y),pitch,label)
	var previous=here
	var stalled=0
	for i in 1400:
		var left=direction.dot(goal-here)
		var speed=game.motion.speed
		var stop=speed*speed/(49. if fast else 31.6)
		if left<=stop+.025 and not game.motion.airborne: break
		if i==jump: key(KEY_SPACE)
		var snap=""
		if i>=burst and burst>=0 and i<burst+BURSTS[label]: snap="%s-seq%02d"%[label,i-burst]
		elif i==0 or (label=="tunnel" and i in [100,303]):
			snap="%s-%03d"%[label,i]
		await step(Vector3.FORWARD,fast,label,snap)
		here=Vector2(game.motion.anchor.x,game.motion.anchor.z)
		stalled=stalled+1 if here.distance_to(previous)<.0001 else 0
		if stalled>18:
			print("BLOCKED ",label," ",game.motion.anchor," goal ",goal)
			break
		previous=here
	for i in 23: await step(Vector3.ZERO,false,label,label+"-end" if i==22 and label in ["escalator","street"] else "")
	var arrived=Vector2(game.motion.anchor.x,game.motion.anchor.z)
	print("LEG ",label," ",frame," ",game.motion.anchor," miss ",arrived.distance_to(goal)," m")
	trace.flush()
	if arrived.distance_to(goal)>.4: errors+=1

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2: quit(2); return
	dest=args[1]
	game=load("res://main.tscn").instantiate()
	game.muted=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.maps.remember_path=false
	game.maps.last_path=args[0]
	key(KEY_F2)
	for i in 2: await RenderingServer.frame_post_draw
	if not game.maps.busy() or not game.maps.recent.is_visible_in_tree():
		push_error("F2 map selection unavailable")
		quit(2)
		return
	capture("f2")
	game.maps.recent.pressed.emit()
	if not game.maps.custom or game.maps.current_path!=args[0] or game.stage.visible:
		push_error("Expected the selected F2 map")
		quit(2)
		return
	game.pointer.set_captured(false)
	print("F2 recent map ",args[0].get_file()," start ",game.motion.anchor," warnings ",game.walker.warnings)
	trace=FileAccess.open(dest.path_join("motion.csv"),FileAccess.WRITE)
	trace.store_line("tick,leg,shot,x,y,z,cam_x,cam_y,cam_z,pitch,yaw,roll,fov,jump,speed")
	for i in 9: await step(Vector3.ZERO,false,"start","start" if i==8 else "")
	await leg("platform",Vector2(2.2,6.4),false,-.27,77)
	await leg("sprint",Vector2(2.2,10.9),true,-.21)
	await leg("approach",Vector2(-.8,10.9),false,-.08)
	await leg("escalator",Vector2(-.8,26.35),true,.14,100)
	await leg("landing",Vector2(2.85,26.35),false,-.05)
	await leg("gate-side",Vector2(2.85,19.5),true,-.17)
	await leg("gate",Vector2(8.46,19.5),false,.065)
	await leg("hall",Vector2(8.46,35.95),true,-.14,80)
	await leg("stair-side",Vector2(7.39,35.95),false,-.22)
	await leg("stairs",Vector2(7.39,52.5),true,.015)
	await leg("tunnel",Vector2(-30.2,52.5),true,-.18,165,85)
	await leg("fork",Vector2(-30.2,27.9),true,-.045,177)
	await leg("exit",Vector2(-30.2,10.6),true,.12)
	await leg("street",Vector2(-30.2,-10.),true,-.26,114)
	if peak<.1: errors+=1
	trace.close()
	print("F2 tour ",frame," ticks ",walked," metres peak ",peak," captures ",shots," route deviations ",errors)
	quit(1 if errors else 0)
