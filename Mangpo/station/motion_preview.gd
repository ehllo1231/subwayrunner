extends RefCounted
## Give the same player controller a repeatable set of 30 Hz inputs for
## frame captures and Movie Maker. Each cut changes the starting point.
const DT := 1./30.
const CLIPS := [
	[Vector3(2.12,1.62,8.03), 0., 62., 204, 13, 79, 178, 129,
		{3:"idle",47:"walk",82:"start",104:"sprint",109:"sprint2",130:"load",138:"air",147:"impact",180:"stop"}],
	[Vector3(14.65,1.62,-8.4), PI, 67., 146, 8, 61, 122, 91,
		{4:"stance",34:"stride",42:"stride2",69:"push",83:"run",87:"run2",98:"lift",108:"land",131:"rest"}],
	[Vector3(8.21,7.02,19.5), PI*.5, 65., 68, 3, 14, 38, -1,
		{16:"approach",32:"gate",39:"gateend",49:"passed"}],
	[Vector3(.66,1.62,-10.46), 0., 65., 156, 2, 5, 132, 52,
		{31:"stairs",40:"upreach",42:"stairsfeet",45:"upstride",61:"stairjump",70:"upimpact",97:"climb",138:"top"}],
	[Vector3(-56.97,12.42,55.9), -PI/2, 66., 157, 2, 20, 127, -1,
		{10:"exit",48:"down",86:"downfeet",88:"downreach",90:"downstride",98:"down2",143:"hall"}]
]

func tilt(clip:int, frame:int) -> float:
	match clip:
		0: return -.067 - .125*sin(smoothstep(11.,85.,frame)*PI) - .09*sin(smoothstep(106.,161.,frame)*PI)
		1: return -1.33 + .35*smoothstep(43.,82.,frame) + .75*smoothstep(111.,145.,frame)
		2: return -.145 - .23*sin(smoothstep(0.,57.,frame)*PI)
		3: return .145 - .34*smoothstep(101.,145.,frame)
		_: return -.23 - .34*smoothstep(3.,43.,frame) + .45*smoothstep(101.,146.,frame)

func record(scene, path:String):
	var film := path.is_empty()
	var errors := 0
	if not film:
		DirAccess.make_dir_recursive_absolute(path)
		scene.muted=true
	for clip in CLIPS.size():
		var info=CLIPS[clip]
		scene.yaw=info[1]
		scene.pitch=tilt(clip,0)
		scene._reset_motion(info[0],info[2])
		scene.drive(0.,Vector3.ZERO,false)
		if clip==0:
			for frame in 18: await scene.get_tree().process_frame
			if film:
				# Demonstrate the same live controls in a throwaway session.
				# Never reset or save the player's personal preferences here.
				scene.toggle_panel()
				for f in 139:
					if f<49:
						scene.tuning.sliders[0].value=lerpf(1.76,2.30,smoothstep(12.,38.,f))
					if f==53: scene.tuning.select_page(1)
					if f==92: scene.tuning.select_page(2)
					scene.drive(DT,Vector3.FORWARD if f<115 else Vector3.ZERO,false)
					scene.refresh_hud()
					await scene.get_tree().process_frame
				scene.tuning.reset_all()
				scene.close_panel()
				scene._reset_motion(info[0],info[2])
		if film and clip==1:
			for f in 125:
				scene.drive(DT,Vector3.ZERO,false)
				await scene.get_tree().process_frame
		for frame in info[3]:
			var axis := Vector3.FORWARD if frame>=info[4] and frame<info[6] else Vector3.ZERO
			scene.pitch=tilt(clip,frame)
			if clip==2: scene.yaw=info[1]-1.47*smoothstep(36.,67.,frame)
			if not film and info[8].get(frame,"") in ["stairsfeet","downfeet","upimpact","upreach","upstride","downreach","downstride"]:
				scene.pitch=-1.35
			if frame==info[7]: scene.motion.request_jump()
			scene.drive(DT,axis,frame>=info[5])
			if film:
				await scene.get_tree().process_frame
			elif info[8].has(frame):
				var label=info[8][frame]
				print(label," phase=",snappedf(scene.motion.phase,.01)," y=",snappedf(scene.motion.height,.01)," speed=",snappedf(scene.motion.speed,.01)," dip=",snappedf(scene.motion.dip,.01))
				if await scene.shot(path.path_join(label+".png"),6): errors+=1
		var eye:Vector3=scene.motion.anchor
		print("Movement clip ",clip," end ",eye)
		if (clip==2 and eye.x>3.7) or (clip==3 and eye.y<7.) or (clip==4 and eye.y>8.23):
			push_error("Incomplete clip %d"%clip)
			errors+=1
	await scene.get_tree().process_frame
	scene.get_tree().quit(errors)
