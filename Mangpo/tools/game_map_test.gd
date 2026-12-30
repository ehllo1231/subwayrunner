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
	if DisplayServer.get_name()=="headless": check_focus()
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
