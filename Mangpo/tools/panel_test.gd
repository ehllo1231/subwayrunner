extends SceneTree
## Real GUI events in an isolated instance. Never open or edit the user's settings.
var scene
var panel
var shots:=""
var errors:=0
var checks:=0

func _initialize(): run.call_deferred()

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		errors+=1
		push_error(msg)

func send(e):
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func key(k:int,down:=true):
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=down
	send(ev)

func tap(k:int):
	key(k)
	key(k,false)

func click(c:Control, fraction:=.5, code:=MOUSE_BUTTON_LEFT):
	var r:=c.get_global_rect()
	for press in [true,false]:
		var e:=InputEventMouseButton.new()
		e.pressed=press
		e.position=root.get_final_transform()*(r.position+r.size*Vector2(fraction,.5))
		e.global_position=e.position
		e.button_index=code
		send(e)

func snap(file:String):
	if shots!="":
		for frame in 4: await RenderingServer.frame_post_draw
		var err=root.get_texture().get_image().save_png(shots.path_join(file+".png"))
		check(err==OK,"screenshot "+file)

func run():
	if not OS.get_cmdline_user_args().is_empty():
		shots=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(shots)
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.muted=true
	scene.controls.path=""
	panel=scene.tuning
	await process_frame
	scene.goto_view(0)
	scene.drive(0.,Vector3.ZERO,false)
	check(not panel.visible,"startup")
	var initial_mode=Input.mouse_mode
	tap(KEY_TAB)
	await process_frame
	check(panel.visible and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"open")
	check(panel.position.x>root.get_visible_rect().size.x*.5 and panel.position.y<40,"top-right")
	for c in panel.get_children():
		if c is Control: check(c.position.x>=0. and c.position.x+c.size.x<=panel.size.x and c.position.y+c.size.y<=panel.size.y,"layout overflow "+str(c.name))
	scene.refresh_hud()
	await snap("move")
	var fov=scene.base_fov
	click(panel.sliders[0],.76)
	check(scene.controls.values.walk>2.25,"slider input")
	click(panel.fields[0])
	panel.fields[0].text="5.00"
	tap(KEY_ENTER)
	check(is_equal_approx(scene.controls.values.walk,5.),"maximum speed walk")
	for i in 42:scene.drive(1./60.,Vector3.FORWARD,false)
	check(is_equal_approx(scene.motion.speed,5.) and scene.motion.sprint==0. and not scene.motion.running_input,"5 m/s walk")
	scene.refresh_hud()
	await snap("walk5")
	click(panel.sliders[1],.6,MOUSE_BUTTON_WHEEL_DOWN)
	check(scene.base_fov==fov,"FOV wheel")
	click(panel.fields[1])
	check(panel.editing(),"edit focus")
	tap(KEY_7)
	tap(KEY_0)
	check(scene.current_view==0,"numbers switched preset")
	panel.fields[1].text="7.20"
	tap(KEY_ENTER)
	check(not panel.editing() and is_equal_approx(scene.controls.values.run,7.2),"confirm text")
	key(KEY_W)
	key(KEY_SHIFT)
	for frame in 60: scene._process(1./60.)
	check(absf(scene.motion.speed-7.2)<.01,"live pace")
	await snap("live")
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	for frame in 25: scene._process(1./60.)
	click(panel.tabs[1])
	check(panel.page==1,"jump tab")
	click(panel.fields[0])
	panel.fields[0].text="0.72"
	tap(KEY_ENTER)
	click(panel.fields[1])
	panel.fields[1].text="12.3"
	tap(KEY_ENTER)
	scene.goto_view(0)
	tap(KEY_SPACE)
	var peak:=0.
	for frame in 72:
		scene._process(1./60.)
		peak=maxf(peak,scene.motion.height)
	check(absf(peak-.72)<.01,"jump height")
	await snap("jump")
	click(panel.tabs[2])
	check(panel.page==2,"camera tab")
	await snap("camera")
	click(panel.fields[0])
	panel.fields[0].text="99"
	tap(KEY_ENTER)
	check(scene.controls.values.fov==14.,"clamped")
	click(panel.fields[1])
	panel.fields[1].text="15"
	tap(KEY_ESCAPE)
	check(panel.visible and not panel.editing() and scene.controls.values.shake==100.,"cancel numeric")
	scene.goto_view(7)
	check(is_equal_approx(scene.motion.tuning.run,7.2),"keep after teleport")
	tap(KEY_TAB)
	check(not panel.visible and Input.mouse_mode==initial_mode,"restore look")
	await snap("closed")
	tap(KEY_TAB)
	panel.reset_all()
	check(scene.controls.values.run==6.05 and scene.controls.values.height==.49 and scene.controls.values.fov==5.6,"reset")
	tap(KEY_ESCAPE)
	check(not panel.visible,"Escape")
	var tmp="user://motion-test-%d.cfg"%Time.get_ticks_usec()
	var settings=scene.Settings.new(tmp)
	settings.assign(scene.Settings.ROWS[0][0],2.1)
	check(settings.save()==OK,"write test slot")
	var loaded=scene.Settings.new(tmp,true)
	check(is_equal_approx(loaded.values.walk,2.1),"reload test slot")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	print("Movement panel checks ",checks,", failed ",errors)
	scene.free()
	quit(1 if errors else 0)
