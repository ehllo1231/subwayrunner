extends SceneTree
## Run via tools/playtest.ps1 -Tag <fresh-tag> -Script tools/gamepad_playtest.gd.
## F2 shortened Mangpo fixture. Inject Godot events, never move the player directly.
const DT = 1.0 / 60.0
var game
var out:String
var trace:FileAccess
var tick:=0
var failed:=0
var total:=0
var peaks:=0.0
var jumps:=0

func _initialize():
	run.call_deferred()

func check(ok:bool,label:String):
	total+=1
	if not ok: failed+=1
	print("PASS " if ok else "FAIL ",label)

func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e,true)

func axis(which:int,value:float):
	var e=InputEventJoypadMotion.new()
	e.axis=which
	e.axis_value=value
	root.push_input(e,true)

func button(which:int,down:bool):
	var e=InputEventJoypadButton.new()
	e.button_index=which
	e.pressed=down
	root.push_input(e,true)

func tap(which:int):
	button(which,true)
	button(which,false)

func click(control:Control):
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=control.get_global_rect().get_center()
		e.global_position=e.position
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)

func capture(label:String):
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(out.path_join(label+".png"))!=OK:
		check(false,"capture "+label)

func advance(count:int,label:String):
	for i in count:
		game._process(DT)
		tick+=1
		var m=game.motion
		peaks=maxf(peaks,m.height)
		trace.store_line("%s,%d,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%d"%[
			label,tick,m.anchor.x,m.anchor.y,m.anchor.z,m.speed,m.height,game.yaw,game.pitch,int(m.running_input)])

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2 or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=args[1]
	game=load("res://main.tscn").instantiate()
	game.muted=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.maps.remember_path=false
	game.maps.last_path=args[0]
	key(KEY_F2)
	if not game.maps.recent.is_visible_in_tree():
		quit(2)
		return
	game.maps.recent.pressed.emit()
	if not game.maps.custom or game.maps.current_path!=args[0]:
		quit(2)
		return
	await capture("start")
	print("F2 ",args[0].get_file()," focus=",root.has_focus()," captured=",game.pointer.captured)
	if not root.has_focus() or not game.pointer.captured:
		push_error("Game window must have focus for controller replay")
		quit(2)
		return
	trace=FileAccess.open(out.path_join("pad.csv"),FileAccess.WRITE)
	trace.store_line("leg,tick,x,y,z,speed,height,yaw,pitch,running")
	game.motion.takeoff.connect(func(_speed): jumps+=1)
	var start:Vector3=game.motion.anchor
	var look=Vector2(game.yaw,game.pitch)
	axis(JOY_AXIS_RIGHT_X,.09)
	axis(JOY_AXIS_LEFT_Y,-.08)
	advance(24,"dead")
	check(start==game.motion.anchor and look==Vector2(game.yaw,game.pitch),"centred sticks stay still")
	axis(JOY_AXIS_LEFT_Y,0.)
	axis(JOY_AXIS_RIGHT_Y,-.6)
	advance(8,"tilt")
	check(game.pitch>look.y,"right stick vertical look")
	axis(JOY_AXIS_RIGHT_Y,0.)
	axis(JOY_AXIS_RIGHT_X,1.)
	advance(29,"turn")
	axis(JOY_AXIS_RIGHT_X,0.)
	check(absf(angle_difference(game.yaw,PI))<.05,"right stick turns from train toward escalator")
	await capture("turn")
	axis(JOY_AXIS_LEFT_Y,-.6)
	tap(JOY_BUTTON_B)
	advance(45,"slow")
	check(jumps==0 and not game.motion.airborne and not game.motion.running_input,"B leaves movement unchanged")
	var slow=game.motion.speed
	axis(JOY_AXIS_LEFT_Y,-1.)
	# Keep the same 50 walk and 26 acceleration ticks as the original replay.
	advance(10,"walk")
	button(JOY_BUTTON_RIGHT_SHOULDER,true)
	advance(20,"walk")
	check(not game.motion.running_input and absf(game.motion.speed-1.76)<.02,"RB alone leaves player walking")
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	axis(JOY_AXIS_TRIGGER_RIGHT,.49)
	advance(20,"walk")
	check(not game.motion.running_input,"RT below 0.50 does not start sprint")
	var walk=game.motion.speed
	check(slow>.1 and slow<walk and absf(walk-1.76)<.02,"analog walk %.3f to %.3f m/s"%[slow,walk])
	axis(JOY_AXIS_TRIGGER_RIGHT,.5)
	advance(14,"run")
	check(game.motion.running_input and game.motion.speed>walk,"RT at 0.50 starts sprint")
	axis(JOY_AXIS_TRIGGER_RIGHT,.36)
	# Accelerating 1.76 -> 6.05 m/s at 10.9 m/s² needs 24 ticks.
	advance(12,"run")
	check(game.motion.running_input and absf(game.motion.speed-6.05)<.02,"RT still sprinting at 0.36: %.3f m/s"%game.motion.speed)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	button(JOY_BUTTON_A,true)
	advance(15,"launch")
	for i in 5:
		advance(1,"peak")
		await capture("jump-%02d"%i)
	advance(28,"land")
	button(JOY_BUTTON_A,false)
	check(game.motion.running_input,"full RT remains held through jump")
	axis(JOY_AXIS_TRIGGER_RIGHT,.35)
	axis(JOY_AXIS_LEFT_Y,0.)
	advance(1,"brake")
	check(not game.motion.running_input,"RT at 0.35 releases sprint")
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	advance(39,"brake")
	check(jumps==1 and absf(peaks-.4894)<.01 and not game.motion.airborne,"one A hold gives one jump %.4f m"%peaks)
	check(game.motion.speed<.01 and not game.motion.running_input and game.motion.anchor.z-start.z>7.0,"release stops on platform")
	await capture("brake")
	key(KEY_H)
	advance(1,"hud")
	await capture("hud")
	var help=game.hud.text
	check(game.hud.visible and not game.maps.toast.visible and "A 점프" in help and "B 점프" not in help and "RT 달리기" in help and "RB 달리기" not in help and "A / Start" in help,"H shows RT sprint, A jump and resume controls without old toast")
	key(KEY_F4)
	await capture("hud-notice")
	check(game.maps.toast.visible and not game.hud.get_global_rect().intersects(game.maps.toast.get_global_rect()),"new notice does not cover HUD")
	key(KEY_H)
	for menu in [KEY_F2,KEY_TAB]:
		axis(JOY_AXIS_TRIGGER_RIGHT,1.)
		axis(JOY_AXIS_LEFT_Y,-1.)
		key(menu)
		var at:Vector3=game.motion.anchor
		if menu==KEY_TAB:
			await process_frame
			click(game.tuning.tabs[2])
			await capture("sensitivity")
			check(game.tuning.page==2 and "패드" in game.tuning.labels[2].text,"shared sensitivity label visible in camera tab")
		tap(JOY_BUTTON_A)
		axis(JOY_AXIS_LEFT_Y,-1.)
		advance(20,"menu")
		key(KEY_ESCAPE)
		advance(20,"resume")
		check(at==game.motion.anchor and jumps==1 and not game.motion.running_input,"menu blocks and clears pad "+OS.get_keycode_string(menu))
		check(game.pointer.captured,"foreground resumes after "+OS.get_keycode_string(menu))
	axis(JOY_AXIS_LEFT_Y,-1.)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	Input.joy_connection_changed.emit(0,false)
	advance(15,"disconnect")
	check(game.motion.speed<.01 and not game.motion.running_input,"disconnect clears held input")
	game.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	tap(JOY_BUTTON_A)
	tap(JOY_BUTTON_START)
	axis(JOY_AXIS_LEFT_Y,-1.)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	tap(JOY_BUTTON_B)
	advance(15,"background")
	check(game.motion.speed<.01 and jumps==1 and not game.motion.running_input and not game.pointer.captured,"inactive window blocks pad")
	game.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	axis(JOY_AXIS_LEFT_Y,0.)
	axis(JOY_AXIS_LEFT_Y,-1.)
	advance(15,"return")
	print("Focus return with stick only: OS focus=",root.has_focus()," speed=",game.motion.speed," captured=",game.pointer.captured)
	check(root.has_focus() and not game.pointer.captured and game.motion.speed<.01,"no automatic capture from stick drift")
	for resume in [JOY_BUTTON_A,JOY_BUTTON_START]:
		var label="A" if resume==JOY_BUTTON_A else "Start"
		if resume==JOY_BUTTON_START: key(KEY_ESCAPE)
		check(not game.pointer.captured,"awaiting "+label)
		tap(resume)
		axis(JOY_AXIS_LEFT_Y,-1.)
		advance(15,label)
		check(game.pointer.captured and game.motion.speed>1.7 and jumps==1 and not game.motion.running_input,label+" resumes walking without jumping or sprinting")
		await capture("resume-"+label)
		axis(JOY_AXIS_LEFT_Y,0.)
		advance(15,"stop")
	# The first 456 ticks are shared with the previous RT replay.
	key(KEY_ESCAPE)
	tap(JOY_BUTTON_B)
	advance(8,"cursor")
	check(not game.pointer.captured and jumps==1,"B neither captures the cursor nor jumps")
	button(JOY_BUTTON_A,true)
	advance(12,"resume-held")
	check(game.pointer.captured and jumps==1 and not game.motion.airborne,"A press resumes without takeoff")
	button(JOY_BUTTON_A,true)
	advance(12,"resume-held")
	check(jumps==1,"repeated down without release cannot jump")
	button(JOY_BUTTON_A,false)
	button(JOY_BUTTON_A,true)
	advance(18,"jump-again")
	check(jumps==2 and game.motion.airborne and game.motion.height>.4,"new A press jumps after resume")
	await capture("jump-after-resume")
	advance(36,"land-again")
	button(JOY_BUTTON_A,false)
	check(jumps==2 and not game.motion.airborne,"holding A through landing cannot retrigger jump")
	trace.close()
	print("PAD REPLAY COMPLETE ",tick," ticks ",total," checks failures ",failed)
	quit(1 if failed else 0)
