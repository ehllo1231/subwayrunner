extends SceneTree
const P=preload("res://editor/plan.gd")
const Links=preload("res://editor/connections.gd")
var viewer
var total=0
var errors=0
var directory=""

func _initialize():
	run.call_deferred()

func check(ok:bool,msg:String):
	total+=1
	if ok: print("PASS ",msg)
	else:
		errors+=1
		push_error(msg)

func key(k,ctrl:=false):
	for down in [true,false]:
		var event=InputEventKey.new()
		event.keycode=k
		event.physical_keycode=k
		event.pressed=down
		event.ctrl_pressed=ctrl
		root.push_input(event,true)

func snap(label):
	if directory=="": return
	await viewer.shot(directory.path_join(label+".png"),10)

func mouse_button(button):
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=button
		event.pressed=down
		event.position=root.get_visible_rect().get_center()
		root.push_input(event,true)

func pad_button(button:int,down:bool):
	var e=InputEventJoypadButton.new()
	e.button_index=button
	e.pressed=down
	root.push_input(e,true)

func stick(axis:int,value:float):
	var e=InputEventJoypadMotion.new()
	e.axis=axis
	e.axis_value=value
	root.push_input(e,true)

func check_pad():
	var p=viewer.pointer
	var eye=viewer.motion.anchor
	var before=Vector2(viewer.yaw,viewer.pitch)
	pad_button(JOY_BUTTON_B,true)
	pad_button(JOY_BUTTON_B,false)
	for i in 14: viewer._process(1./60.)
	check(not viewer.motion.airborne and viewer.motion.height==0.,"B no longer jumps")
	stick(JOY_AXIS_LEFT_X,.09)
	check(p.pad_move()==Vector3.ZERO,"stick deadzone")
	stick(JOY_AXIS_LEFT_X,0.)
	stick(JOY_AXIS_LEFT_Y,-.6)
	check(p.pad_move().z<-.4 and p.pad_move().z>-.6,"analog pace")
	stick(JOY_AXIS_LEFT_Y,-1.)
	stick(JOY_AXIS_RIGHT_X,.7)
	stick(JOY_AXIS_RIGHT_Y,-.6)
	pad_button(JOY_BUTTON_RIGHT_SHOULDER,true)
	check(not p.pad_run,"RB does not sprint")
	pad_button(JOY_BUTTON_RIGHT_SHOULDER,false)
	stick(JOY_AXIS_TRIGGER_LEFT,1.)
	stick(JOY_AXIS_TRIGGER_RIGHT,.49)
	check(not p.pad_run,"LT and partial RT do not sprint")
	stick(JOY_AXIS_TRIGGER_RIGHT,.5)
	check(p.pad_run,"RT engages at half travel")
	stick(JOY_AXIS_TRIGGER_RIGHT,.42)
	check(p.pad_run,"RT stays engaged across light trigger jitter")
	stick(JOY_AXIS_TRIGGER_RIGHT,.35)
	check(not p.pad_run,"RT returns to walk at release threshold")
	stick(JOY_AXIS_TRIGGER_RIGHT,1.)
	pad_button(JOY_BUTTON_A,true)
	pad_button(JOY_BUTTON_A,false)
	for i in 14: viewer._process(1./60.)
	check(viewer.motion.running_input and viewer.motion.anchor.distance_to(eye)>.1,"RT held and left stick drive player")
	check(viewer.motion.airborne and viewer.motion.height>.1,"A initiates jump")
	check(viewer.yaw<before.x and viewer.pitch>before.y,"right stick look")
	stick(JOY_AXIS_TRIGGER_RIGHT,0.)
	check(not p.pad_run,"RT release")
	stick(JOY_AXIS_TRIGGER_RIGHT,1.)
	key(KEY_F2)
	stick(JOY_AXIS_TRIGGER_RIGHT,1.)
	check(not p.pad_run and p.pad_move().is_zero_approx() and p.pad_right.is_zero_approx(),"map dialog clears and blocks pad")
	key(KEY_ESCAPE)
	stick(JOY_AXIS_LEFT_X,1.)
	stick(JOY_AXIS_TRIGGER_RIGHT,1.)
	Input.joy_connection_changed.emit(0,false)
	check(p.pad_move().is_zero_approx() and not p.pad_run,"disconnect clears stick and RT")
	viewer.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	pad_button(JOY_BUTTON_A,true)
	check(not p.captured,"pad cannot capture in background")
	viewer.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	pad_button(JOY_BUTTON_A,false)
	pad_button(JOY_BUTTON_A,true)
	check(p.captured,"A resumes in foreground")
	var held=InputEventJoypadButton.new()
	held.button_index=JOY_BUTTON_A
	held.pressed=true
	check(not p.read_pad(held),"holding resume A does not jump")
	pad_button(JOY_BUTTON_A,false)
	check(p.read_pad(held) and not p.read_pad(held),"next A press triggers exactly one jump")
	pad_button(JOY_BUTTON_A,false)
	viewer.goto_view(2)

func check_focus():
	var pointer=viewer.pointer
	check(pointer.captured,"foreground game starts in mouse look")
	for i in 3:
		viewer.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(not pointer.captured,"switch to editor releases game pointer")
		mouse_button(MOUSE_BUTTON_LEFT)
		check(not pointer.captured,"background click cannot capture")
		viewer.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		mouse_button(MOUSE_BUTTON_RIGHT)
		mouse_button(MOUSE_BUTTON_WHEEL_UP)
		check(not pointer.captured,"return, right button and wheel leave cursor free")
		mouse_button(MOUSE_BUTTON_LEFT)
		check(pointer.captured,"left click restores mouse look")
	for menu_key in [KEY_F2,KEY_TAB]:
		key(menu_key)
		check(not pointer.captured,"menu releases pointer")
		root.focus_exited.emit()
		root.focus_entered.emit()
		key(menu_key)
		check(not pointer.captured,"closing a menu after switching apps keeps cursor free")
		mouse_button(MOUSE_BUTTON_LEFT)
		check(pointer.captured,"mouse look works after closing menu")
	key(KEY_ESCAPE)
	check(not pointer.captured,"Esc releases cursor during normal play")
	mouse_button(MOUSE_BUTTON_LEFT)

func check_city(path:String):
	var City=preload("res://editor/city.gd")
	var Samples=preload("res://editor/samples.gd")
	var city=City.create()
	var sample=Samples.make(0)
	var first=City.place(city,City.placement(sample.data,Vector2(-175,120)))
	var second=City.place(city,City.placement(sample.data,Vector2(240,-120)))
	city.by_id[second].a=37.
	check(city.store(path)=="" and viewer.maps.open_map(path),"F2 opens a saved city")
	check(viewer.maps.nearby_station()==first,"start in first station")
	key(KEY_PAGEDOWN)
	check(viewer.maps.nearby_station()==second,"jump to next station")
	var start=viewer.motion.anchor
	key(KEY_1,true)
	var exit=viewer.walker.links.filter(func(r): return r.o.k=="exit" and r.o.city_id==second and r.o.num==1)[0]
	var goal=P.anchor(exit.o,1)+exit.d*1.5
	check(viewer.motion.anchor.distance_to(viewer.walker.start_pose(exit.o.id).eye)<.01,"numbered exit belongs to current station")
	for i in 750:
		viewer.drive(1./60.,Vector3.FORWARD,false)
		if Vector2(viewer.motion.anchor.x,viewer.motion.anchor.z).distance_to(goal)<.03: break
	check(viewer.motion.anchor.distance_to(Vector3(goal.x,12.42,goal.y))<.05,"walk up 37 degree rotated city exit")
	key(KEY_HOME)
	check(viewer.motion.anchor.distance_to(start)<.01,"Home returns to same station")
	key(KEY_PAGEUP)
	check(viewer.maps.nearby_station()==first,"previous station")
	key(KEY_R,true)
	check(viewer.walker.plan.city_starts.size()==2,"reload retains both independently scoped copies")
	viewer.maps.original()

func run():
	var sample=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map-captures="): directory=arg.trim_prefix("--map-captures=")
		if arg.begins_with("--sample-map="): sample=arg.trim_prefix("--sample-map=")
	viewer=load("res://main.tscn").instantiate()
	# Simulated walking finishes faster than the audio thread. step_test covers playback.
	viewer.muted=true
	root.add_child(viewer)
	await process_frame
	viewer.goto_view(2)
	var picker=viewer.maps
	picker.remember_path=false
	if DisplayServer.get_name()=="headless":
		check_focus()
		check_pad()
	var reference=viewer.walker
	var filename="user://출구 연결 검사 %s.station"%Time.get_ticks_usec()
	var plan=P.new()
	check(plan.store(filename)=="","save file with Korean name and space")
	key(KEY_F2)
	check(picker.busy() and viewer.stage.visible,"F2 opens chooser over reference")
	await snap("menu")
	key(KEY_ESCAPE)
	check(not picker.busy(),"escape from chooser")
	if DisplayServer.get_name()=="headless":
		check(viewer.pointer.captured,"closing chooser without switching restores mouse look")
		key(KEY_O,true)
		check(is_instance_valid(picker.dialog) and picker.dialog.file_mode==FileDialog.FILE_MODE_OPEN_FILE,"Ctrl+O opens file chooser")
		picker.dialog.canceled.emit()
		await process_frame
		key(KEY_ESCAPE)
		check(not picker.busy() and viewer.walker==reference,"cancel file chooser without changing map")
		viewer.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(picker.open_map(filename),"load .station from disk")
	if DisplayServer.get_name()=="headless":
		viewer.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		check(not viewer.pointer.captured,"loading map in background cannot trap editor pointer")
		mouse_button(MOUSE_BUTTON_LEFT)
		check(viewer.pointer.captured,"resume edited map with click")
	check(not viewer.stage.visible and picker.custom.visible and viewer.walker!=reference,"switch render and collision together")
	check(picker.custom.has_node("ExitDirections") and picker.custom.signs.any(func(b):return b.groups==[[4,5],[],[6,7]]),"game generates exit directions")
	check(viewer.walker.avatar==viewer.motion and viewer.walker.plan.data.items.size()==97,"shared motion and layout")
	if DisplayServer.get_name()=="headless":
		var saved=Engine.max_fps
		for limit in [0,120,10]:
			Engine.max_fps=limit
			root.focus_exited.emit()
			root.focus_exited.emit()
			check(Engine.max_fps==(10 if limit==10 else 15),"inactive edited map frame limit "+str(limit))
			root.focus_entered.emit()
			check(Engine.max_fps==limit,"foreground restores exact limit "+str(limit))
		Engine.max_fps=saved
	await snap("custom")
	key(KEY_8,true)
	var old_eye=viewer.motion.anchor
	var exit=plan.by_id[8]
	var passage=plan.by_id[11]
	var old=exit.duplicate()
	var end=P.anchor(passage,-1)+Vector2(0,32)
	P.segment(passage,end,P.anchor(passage,1))
	P.shift(exit,end+P.axis(exit)*exit.l*.5)
	Links.link(plan,exit,old)
	plan.data.title="짧은 8번 통로"
	check(plan.store(filename)=="","save changed map")
	key(KEY_R,true)
	check(viewer.walker.plan.data.title==plan.data.title,"Ctrl+R reads disk again")
	check(picker.custom.signs.any(func(b):return b.kind=="exit" and b.groups[1]==[8] and b.p.distance_to(end-P.axis(exit)*1.65)<.01),"reload moves overhead exit sign with edited stairs")
	key(KEY_8,true)
	check(absf(viewer.motion.anchor.z-old_eye.z-32.)<.02,"Ctrl+8 uses new exit")
	await snap("short-exit")
	var target=end+P.axis(exit)*(exit.l+1.5)
	for i in 960:
		viewer.drive(1./60.,Vector3.FORWARD,false)
		if Vector2(viewer.motion.anchor.x,viewer.motion.anchor.z).distance_to(target)<.03: break
	print("walked to ",viewer.motion.anchor)
	check(viewer.motion.anchor.distance_to(Vector3(target.x,12.42,target.y))<.03,"walk up moved exit in game")
	await snap("top-exit")
	key(KEY_F2)
	check(picker.reload_btn.visible and picker.return_btn.visible,"edited map menu")
	await snap("custom-menu")
	key(KEY_ESCAPE)
	var live=viewer.walker
	check(not picker.open_map("user://unknown-map-does-not-exist.station") and viewer.walker==live,"missing file keeps map")
	var blank=P.new(false)
	check(blank.store(filename)=="" and not picker.open_map(filename) and viewer.walker==live,"empty layout keeps map")
	key(KEY_ESCAPE)
	key(KEY_0,true)
	check(viewer.stage.visible and not picker.custom and viewer.walker==reference and viewer.current_view==2,"Ctrl+0 restores original scene")
	check(viewer.cam.environment==null and viewer.cam.far==280.,"reference camera restored")
	await snap("returned")
	check(plan.store(filename)=="","resave playable map")
	picker._dropped(PackedStringArray([filename]))
	check(picker.custom!=null and viewer.walker.plan.data.title==plan.data.title,"drop file from Explorer")
	var prior=Engine.max_fps
	if DisplayServer.get_name()=="headless": root.focus_exited.emit()
	picker.original()
	check(Engine.max_fps==prior,"leaving inactive edited map restores previous frame limit")
	check_city(filename)
	DirAccess.remove_absolute(filename)
	if sample!="":
		check(picker.open_map(sample) and picker.current_path==sample,"load requested map read-only")
		if picker.custom:
			print("Loaded ",viewer.walker.plan.data.items.size()," items / warnings ",viewer.walker.warnings)
			key(KEY_8,true)
			key(KEY_F2)
			await snap("sample")
			picker.original()
	print("GAME MAP CHECKS ",total," failures ",errors)
	quit(1 if errors else 0)
