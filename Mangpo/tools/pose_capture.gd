extends SceneTree
## Reproducible first-person movement test. Record the joint samples at 60 Hz.
var scene
var folder:String
var log:FileAccess
var count:=0

func _initialize():
	run.call_deferred()

func capture(prefix:String, n:int):
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	var file=folder.path_join("%s%03d.jpg"%[prefix,n])
	if image.save_jpg(file,.94)!=OK: push_error("Failed to save "+file)
	count+=1

func sample(prefix:String, n:int):
	var m=scene.motion
	var data=[prefix,n,m.speed,m.phase,m.height,m.dip,scene.cam.position.y,scene.cam.fov]
	for id in ["ShirtL","UpperL","SleeveL","HandL","HandR","FootL","FootR"]:
		var part=scene.body.get_node(id)
		for v in [part.position.x,part.position.y,part.position.z]: data.append(v)
	log.store_csv_line(PackedStringArray(data))

func run():
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	log=FileAccess.open(folder.path_join("joints.csv"),FileAccess.WRITE)
	log.store_line("part,frame,speed,phase,height,dip,eye,fov,torsoX,torsoY,torsoZ,shoulderX,shoulderY,shoulderZ,elbowX,elbowY,elbowZ,wristX,wristY,wristZ,rightX,rightY,rightZ,lfX,lfY,lfZ,rfX,rfY,rfZ")
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.muted=true
	scene.pointer.set_captured(false)
	scene.showcase=self
	for part in ["idle","walk","run","ahead","gate","stairs"]:
		var pos=Vector3(2.12,1.62,8.03)
		var frames=165
		scene.pitch=-1.31
		scene.yaw=0.
		match part:
			"idle": frames=300
			"walk": frames=88
			"ahead":
				scene.pitch=-.08
				frames=139
			"gate":
				pos=Vector3(8.21,7.02,19.5)
				scene.yaw=PI*.5
				scene.pitch=-.32
				frames=70
			"stairs":
				pos=Vector3(.65,1.62,-10.46)
				scene.pitch=-1.32
				frames=121
		scene._reset_motion(pos,62.)
		scene.drive(0.,Vector3.ZERO,false)
		for k in (16 if part=="idle" else 4): await RenderingServer.frame_post_draw
		for i in frames:
			var axis=Vector3.FORWARD
			if part=="idle" or (part=="run" and i>=127): axis=Vector3.ZERO
			if part in ["run","ahead"] and i==82: scene.motion.request_jump()
			scene.drive(1./60.,axis,part!="walk" and (not part in ["run","ahead"] or i>=15))
			sample(part,i)
			match part:
				"idle":
					if i%24==0: await capture(part,i)
				"walk":
					if i>=23 and i%4==0: await capture(part,i)
				"run","ahead":
					if (i<=45 and i%6==0) or (i>=46 and i<=82 and i%2==0) or (i>82 and i%4==0) or (i>=110 and i<=119):
						await capture(part,i)
				"gate":
					if i%7==0: await capture(part,i)
				"stairs":
					if i>=63 and i%3==0: await capture(part,i)
		print("Pose ",part," cumulative frames ",count)
	log.close()
	quit()
