extends SceneTree
## F2 renderer regression. Follow the same points on the walking surface during
## normal camera sway. Band centres and parallel strips use the same material.
var game
var dest:String
var frames:FileAccess

func _initialize():
	_run.call_deferred()

func _run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2 or DisplayServer.get_name()=="headless": quit(2); return
	dest=args[1]
	frames=FileAccess.open(dest.path_join("floor.csv"),FileAccess.WRITE)
	frames.store_line("zone,frame,x,y,z,cam_x,cam_y,cam_z,pitch,yaw,roll,fov,rim_samples,control_rim,mean_delta,control_delta")
	game=load("res://main.tscn").instantiate()
	game.muted=true
	root.add_child(game)
	await process_frame
	game.maps.remember_path=false
	game.maps.last_path=args[0]
	for down in [true,false]:
		var f2=InputEventKey.new()
		f2.keycode=KEY_F2
		f2.physical_keycode=KEY_F2
		f2.pressed=down
		root.push_input(f2,true)
	if not game.maps.recent.is_visible_in_tree(): quit(2); return
	game.maps.recent.pressed.emit()
	if not game.maps.custom or game.maps.current_path!=args[0]: quit(2); return
	game.set_process(false)
	game.pointer.set_captured(false)
	game.maps.toast.hide()
	print("F2 map loaded ",game.walker.plan.data.title)
	for i in 6: await RenderingServer.frame_post_draw
	# Probe the floor and the join where two halls meet, plus an outdoor
	# section beyond the eighth exit. All are in the edited Mangpo fixture.
	await _track("hall",Vector3(1.75,5.40,3.5),Vector3.BACK,false)
	await _track("crossing",Vector3(8.46,5.40,-29.70),Vector3.RIGHT,true)
	await _track("pavement",Vector3(-30.30,10.80,-92.),Vector3.BACK,true)
	await _track("platform",Vector3(2.25,0.,1.6),Vector3.BACK,false)
	frames.close()
	await _escalator_lanes()
	print("FLOOR REPLAY COMPLETE")
	quit()

func _escalator_lanes():
	# Repeat the player's uphill approach from both lanes of each island.
	for index in 2:
		for lane in [-1,1]:
			var x=16.92*index+lane*.80
			game.enter_edited_view({"eye":Vector3(x,1.62,10.90),"yaw":PI})
			game.pitch=.14
			for i in 112:
				game.drive(1./60.,Vector3.FORWARD,true)
				if i not in [91,101,111]: continue
				await RenderingServer.frame_post_draw
				var file="up-%d-%s-%03d.png"%[index,"left" if lane>0 else "right",i]
				if root.get_texture().get_image().save_png(dest.path_join(file))!=OK: quit(2); return
			if game.motion.anchor.y<3.5: push_error("Blocked escalator at x="+str(x))

func _sample(img:Image,q:Vector2)->Color:
	var i=Vector2i(q)
	var f=q-Vector2(i)
	var a=img.get_pixel(i.x,i.y).lerp(img.get_pixel(i.x+1,i.y),f.x)
	var b=img.get_pixel(i.x,i.y+1).lerp(img.get_pixel(i.x+1,i.y+1),f.x)
	return a.lerp(b,f.y)

func _track(label:String,center:Vector3,axis:Vector3,sprint:bool):
	var start=center+Vector3(.17,1.62,6.3 if sprint else 4.8)
	game.enter_edited_view({"eye":start,"yaw":0.})
	game.pitch=-.35
	var last=[[],[]]
	var rim=[0,0]
	var delta=[0.,0.]
	var samples=[0,0]
	var across=axis.cross(Vector3.UP)
	for i in 44:
		game.drive(1./60.,Vector3.FORWARD,sprint)
		if i<26: continue
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		if i in [26,32,33,34,43]:
			if img.save_png(dest.path_join("%s-%02d.png"%[label,i]))!=OK: quit(2); return
		var ratio=Vector2(img.get_size())/root.get_visible_rect().size
		var cam=game.cam
		var changes=[0.,0.]
		var tinted=[0,0]
		for side in 2:
			var now=[]
			for index in 64:
				var at=center+axis*(float(index)-31.5)*.017+across*.095*side
				var uv=cam.unproject_position(at)*ratio-Vector2(.5,.5)
				if not Rect2(Vector2.ONE,Vector2(img.get_size())-Vector2(2,2)).has_point(uv):
					push_error("Floor sample off camera "+str(uv))
					quit(2)
					return
				var c=_sample(img,uv)
				now.append(c)
				if (c.r-c.b>.135 if label=="pavement" else c.b-c.r>.06): tinted[side]+=1
				if not last[side].is_empty(): changes[side]+=absf(c.get_luminance()-last[side][index].get_luminance())*255.
				samples[side]+=1
			last[side]=now
			rim[side]+=tinted[side]
			delta[side]+=changes[side]
		var a=game.motion.anchor
		var b=cam.position
		var rot=cam.rotation
		frames.store_line("%s,%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.7f,%.7f,%.7f,%.4f,%d,%d,%.4f,%.4f"%[label,i,a.x,a.y,a.z,b.x,b.y,b.z,rot.x,rot.y,rot.z,cam.fov,tinted[0],tinted[1],changes[0]/64.,changes[1]/64.])
	print("%s n=%d rim=%d control=%d temporal_delta=%.3f control=%.3f"%[label,samples[0],rim[0],rim[1],delta[0]/(samples[0]-64),delta[1]/(samples[1]-64)])
