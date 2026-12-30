extends RefCounted
## A fixed sequence of real inputs plus two exterior establishing shots.
const DT=1./30.
func start(scene,p,yaw,pitch,fov):
	scene.yaw=yaw
	scene.pitch=pitch
	scene._reset_motion(p,fov)
	scene.drive(0.,Vector3.ZERO,false)
func run(scene):
	scene.capturing=true
	for i in 88:
		var t=smoothstep(18.,89.,i)
		scene.cam.position=Vector3(4.91+.84*t,1.04+.32*t,-63.9+.42*t)
		scene.cam.look_at(Vector3(6.02,.872,-59.37))
		scene.cam.fov=49.
		scene.sync_mirror()
		await scene.get_tree().process_frame
	scene.capturing=false
	start(scene,Vector3(1.39,1.62,2.475),-PI/2.,-.105,63.)
	for i in 131:
		scene.yaw=lerpf(-PI/2.,0.,smoothstep(91.,130.,i))
		scene.pitch=-.095-.34*sin(PI*smoothstep(15.,82.,i))
		scene.drive(DT,Vector3.FORWARD if i>=9 and i<88 else Vector3.ZERO,false)
		await scene.get_tree().process_frame
	print("Boarded at ",scene.motion.anchor)
	if absf(scene.motion.anchor.x-6.02)>.17:push_error("Boarding failed")
	for i in 107:
		scene.pitch=-.086
		scene.drive(DT,Vector3.FORWARD if i<97 else Vector3.ZERO,false)
		await scene.get_tree().process_frame
	print("Gangway to ",scene.motion.anchor)
	if scene.motion.anchor.z> -2.:push_error("Gangway blocked")
	start(scene,Vector3(6.02,1.62,12.375),-.42,-.226,69.)
	for i in 126:
		scene.yaw=lerpf(-.42,PI/2.,smoothstep(19.,68.,i))
		scene.pitch=-.198+.144*smoothstep(18.,73.,i)
		scene.drive(DT,Vector3.FORWARD if i>61 else Vector3.ZERO,false)
		await scene.get_tree().process_frame
	print("Alighted at ",scene.motion.anchor)
	if scene.motion.anchor.x>3.9:push_error("Alighting failed")
	start(scene,Vector3(2.27,1.62,23.6),0.,-.091,63.)
	scene.toggle_panel()
	for i in 207:
		if i<92:
			scene.tuning.sliders[0].value=lerpf(3.,5.,smoothstep(29.,59.,i))
			scene.refresh_hud()
		if i==92:scene.close_panel()
		if i==154:scene.motion.request_jump()
		scene.pitch=-.11-.974*sin(smoothstep(91.,190.,i)*PI)
		scene.drive(DT,Vector3.FORWARD if i<195 else Vector3.ZERO,i>99)
		await scene.get_tree().process_frame
	print("End run at ",scene.motion.anchor)
	scene.tuning.reset_all()
	scene.capturing=true
	for i in 99:
		var t=smoothstep(0.,109.,i)
		scene.cam.position=Vector3(38.-18.*t,35.-5.*t,91.+8.*t)
		scene.cam.look_at(Vector3(-5.,11.,46.))
		scene.cam.fov=55.
		scene.sync_mirror()
		await scene.get_tree().process_frame
	scene.capturing=false
	start(scene,Vector3(-59.64,12.42,55.9),-PI/2.,.03,69.)
	for i in 306:
		scene.pitch=.036-.495*smoothstep(29.,100.,i)+.381*smoothstep(237.,302.,i)
		scene.drive(DT,Vector3.FORWARD if i<284 else Vector3.ZERO,i>=105 and i<199)
		await scene.get_tree().process_frame
	print("Exit 5 at ",scene.motion.anchor)
	if scene.motion.anchor.x< -43. or absf(scene.motion.anchor.y-8.22)>.04:push_error("Exit 5 landing missed")
	scene.get_tree().quit()
