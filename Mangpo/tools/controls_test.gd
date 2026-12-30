extends SceneTree
## Exercise live viewer bindings without writing to the player's saved pose.
var scene
var checks=0
var errors=0

func _initialize():
	_run.call_deferred()

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		errors+=1
		push_error(label)

func key(code:int,ctrl:=false,shift:=false):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	event.ctrl_pressed=ctrl
	event.shift_pressed=shift
	scene._unhandled_input(event)

func _run():
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	var lights=scene.stage.find_children("*","Light3D",true,false)
	check(lights.size()>8,"missing light fixtures")
	key(KEY_L)
	check(not lights[0].visible,"L did not turn off light")
	key(KEY_L)
	check(lights[0].visible,"L did not turn on light")
	key(KEY_P)
	check(not scene.env.ssao_enabled and scene.m.hall.get_shader_parameter("reflectivity")==0.,"raw comparison")
	key(KEY_P)
	check(scene.env.ssao_enabled and scene.m.hall.get_shader_parameter("reflectivity")>.3,"lit comparison")
	var base=scene.env.tonemap_exposure
	var mirrored=scene.reflected.environment.tonemap_exposure
	key(KEY_MINUS)
	scene.sync_mirror()
	check(scene.env.tonemap_exposure<base and is_equal_approx(scene.reflected.environment.tonemap_exposure,mirrored),"exposure and reflection")
	key(KEY_EQUAL)
	key(KEY_KP_ADD)
	scene.sync_mirror()
	check(scene.env.tonemap_exposure>base,"exposure up")
	for i in 14: key(KEY_PLUS)
	check(scene.trim_steps==10,"upper exposure bound")
	for i in 25: key(KEY_KP_SUBTRACT)
	check(scene.trim_steps==-10,"lower exposure bound")
	key(KEY_0)
	scene.sync_mirror()
	check(is_equal_approx(scene.env.tonemap_exposure,base),"default exposure")
	key(KEY_F3)
	scene.refresh_hud()
	check(scene.hud.visible and scene.stats and "0.0 EV" in scene.hud.text,"stats")
	key(KEY_H)
	check(not scene.hud.visible,"hide")
	key(KEY_5,true)
	check(scene.current_view==20,"Ctrl+5")
	key(KEY_F)
	scene.cam.position+=Vector3.UP*9.
	key(KEY_F)
	check(not scene.free and scene.cam.position==scene.VIEWS[20][1],"return to walk")
	key(KEY_1,false,true)
	check(scene.current_view==9,"Shift+1")
	key(KEY_PAGEUP)
	check(scene.current_view==8,"page up")
	key(KEY_PAGEDOWN)
	check(scene.current_view==9,"page down")
	for i in scene.VIEWS.size():
		scene.goto_view(i)
		var pos=scene.cam.position
		var can_move=false
		for v in [Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]:
			if (scene.walker.move(pos,v*.19)-pos).slide(Vector3.UP).length()>.02: can_move=true
		check(can_move,"View stuck "+str(scene.VIEWS[i][0])+" "+str(pos))
	key(KEY_T)
	check(scene.current_view==29 and absf(scene.cam.position.x-6.02)<.02,"T onboard")
	key(KEY_T)
	check(scene.current_view==2,"T platform")
	var p=scene.cam.position
	key(KEY_F4)
	check(scene.free and scene.cam.position.z< -60.,"cab inspection")
	key(KEY_F4)
	check(not scene.free and scene.cam.position.distance_to(p)<.01,"cab return")
	key(KEY_J)
	check(scene.current_view==30 and scene.cam.position.y>12.,"J crossing")
	key(KEY_F6)
	check(scene.tour!=null,"tour start")
	key(KEY_W)
	check(scene.tour==null,"tour interrupt")
	for fps in [10,30,60,165]:
		var run=scene.Tour.new()
		var frames=0
		while run.tick(scene.walker,1./fps):
			frames+=1
			if frames>fps*130: break
		check(not run.blocked and run.eye.distance_to(Vector3(-2.24,1.62,-5.38))<.025,"tour at "+str(fps)+" fps stopped at "+str(run.eye))
		print("Tour ",fps," Hz: ",snappedf(run.distance,.01)," m, ",snappedf(float(frames)/fps,.01)," s")
	print("Viewer checks ",checks,", failed ",errors)
	scene.free()
	quit(1 if errors>0 else 0)
