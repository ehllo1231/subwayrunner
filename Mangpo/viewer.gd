extends Node3D
const Lighting=preload("res://station/lighting.gd")
const Platform=preload("res://station/platform.gd")
const Palette=preload("res://station/palette.gd")
const Core=preload("res://station/core.gd")
var VIEWS=[
	["axis",Vector3(2.12,1.62,8.03),Vector3(2.39,1.39,-3.42),61.],
	["reverse",Vector3(1.70,1.62,-7.86),Vector3(2.24,1.42,1.82),59.],
	["door",Vector3(1.13,1.62,1.75),Vector3(6.02,1.27,2.60),58.],
	["name",Vector3(2.47,1.62,1.82),Vector3(.0,1.41,-.12),52.],
	["led",Vector3(2.86,1.62,-1.64),Vector3(2.64,2.28,-6.54),48.],
	["concourse_steps",Vector3(.8,6.96,25.62),Vector3(.8,2.15,14.),64.],
	["transfer",Vector3(.78,1.62,9.48),Vector3(0,2.,14.6),62.],
	["stairs",Vector3(.62,1.62,-10.11),Vector3(0,2.3,-16.),64.],
	["inbound",Vector3(18.94,1.62,7.4),Vector3(19.12,1.42,-4.),59.]
]
var cam=Camera3D.new()
var reflected=Camera3D.new()
var plane=SubViewport.new()
var env=Environment.new()
var hud=Label.new()
var yaw:=0.
var pitch:=0.
var free:=false
var _cab_return:=Vector2.ZERO
var _at_cab:=false
var compare:=false
var capturing:=false
var stats:=false
const Tour=preload("res://station/tour.gd")
var tour
var m:Dictionary
var shot_dir="user://screens"
var stage=Node3D.new()
var hall_root=Node3D.new()
var outside=Node3D.new()
var town
var entrances=[]
const Entry=preload("res://station/entrance.gd")
const Walk=preload("res://station/walk.gd")
var walker
var maps=preload("res://station/map_picker.gd").new()
const Locomotion=preload("res://station/locomotion.gd")
var motion
const Settings=preload("res://station/movement_settings.gd")
var tuning=preload("res://station/tuning_panel.gd").new()
var controls
var pref_path:="user://movement.cfg"
var pointer=preload("res://station/play_pointer.gd").new()
var _mouse_before_panel:=false
var body=preload("res://station/runner_body.gd").new()
var showcase
var steps=preload("res://station/footsteps.gd").new()
var base_fov:=61.
var reduced_motion:=false
var muted:=false
var ORIGINS=Walk.EXITS.values()
var hall
var platforms=[]
var mirrors={}
var island_x=0.0
var lights_on=true
var trim_steps:=0  # Tenths of a stop, session only. Zero uses the reference lighting.
var back_to_walk=Vector3.ZERO
var ext_views=[
	["entry",Vector3(8.47,7.02,28.73),Vector3(6.37,6.86,20.1),58.],
	["gate",Vector3(8.73,7.02,21.46),Vector3(4.85,6.56,19.91),61.],
	["library",Vector3(8.55,7.02,25.72),Vector3(5.1,6.8,24.1),60.],
	["shops",Vector3(6.77,7.02,8.44),Vector3(10.65,6.73,3.87),62.],
	["lobby",Vector3(7.4,7.02,-17.25),Vector3(10.,6.78,-23.9),60.],
	["passage",Vector3(8.1,8.22,47.5),Vector3(8.2,7.18,34.2),62.],
	["one",Vector3(14.8,1.62,-8.05),Vector3(14.5,1.35,1.),59.]
]
var current_view=0

func _ready():
	add_child(pointer)
	var world=WorldEnvironment.new()
	world.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("23262b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.5
	env.ssao_enabled=true
	env.ssao_radius=.68
	env.ssao_intensity=2.85
	env.ssao_power=1.64
	env.ssao_light_affect=.74
	env.ssao_ao_channel_affect=.58
	env.glow_enabled=true
	env.glow_intensity=.095
	env.glow_bloom=.0
	add_child(world)
	add_child(cam)
	cam.current=true
	cam.near=.037
	cam.far=280.
	plane.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	plane.world_3d=get_viewport().world_3d
	add_child(plane)
	plane.add_child(reflected)
	reflected.cull_mask=1|4|8|16
	cam.cull_mask=1|2|4|8|16|64|128|256
	reflected.near=cam.near
	reflected.far=cam.far
	reflected.current=true
	var cheap=env.duplicate()
	cheap.ssao_enabled=false
	cheap.glow_enabled=false
	reflected.environment=cheap
	m=Palette.new().materials(plane.get_texture())
	for s in [-1,1]:
		var vp=SubViewport.new()
		vp.world_3d=get_viewport().world_3d
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var mirror=Camera3D.new()
		vp.add_child(mirror)
		mirror.environment=cheap
		mirror.far=36.
		mirror.cull_mask=1|32|(4 if s<0 else 8)
		mirror.current=true
		mirrors[s]=mirror
		m["mirror"+str(s)]=Palette.new().shader(preload("res://station/reflected_glass.gdshader"),{"reflection":vp.get_texture()})
		m["mirror"+str(s)].render_priority=2
	add_child(stage)
	var headroom:Array[AABB]=[]
	VIEWS.append_array(ext_views)
	for x in [0.,16.92]:
		var platform=Node3D.new()
		platform.name="Up" if x==0 else "Down"
		stage.add_child(platform)
		platform.position.x=x
		var infra=Node3D.new()
		platform.add_child(infra)
		platforms.append(infra)
		var structure=Platform.new(infra,m)
		structure.build(x>0)
		if x==0:
			var railcar=Node3D.new()
			infra.add_child(railcar)
			railcar.position.x=6.02
			preload("res://station/train.gd").new(railcar,m).build()
		headroom.append_array(structure.overhead)
		platform.visible=x==0
		for s in [-1,1]:
			var shaft=Node3D.new()
			platform.add_child(shaft)
			shaft.position.z=s*12.75
			if s<0: shaft.rotation.y=PI
			var core=Core.new(shaft,m)
			core.up=x==0.
			core.build("escalator" if s>0 else "stairs")
			headroom.append_array(core.overhead)
		var lift=Node3D.new()
		platform.add_child(lift)
		lift.position.z=32.9
		var cabin=Core.new(lift,m)
		cabin.up=x==0
		cabin.build("lift")
	hall_root.name="Concourse"
	stage.add_child(hall_root)
	hall_root.position.y=5.4
	hall=preload("res://station/hall.gd").new(hall_root,m)
	hall.build()
	walker=Walk.new(hall.keep_out)
	walker.overhead=headroom
	walker.overhead.append_array(hall.overhead)
	for i in ORIGINS.size():
		var node=Node3D.new()
		stage.add_child(node)
		entrances.append(node)
		node.position=ORIGINS[i]
		node.rotation.y=Walk.Access.yaw(i+1)
		var entry=Entry.new(node,m)
		entry.build(i+1)
		walker.overhead.append_array(entry.overhead)
		var direction=Walk.forward(i+1)
		var mouth=Vector3(node.position.x,12.42,node.position.z)+direction*12.
		var eye=mouth+direction*3.6+Walk.right_of(i+1)*1.6
		VIEWS.append(["exit"+str(i+1),eye,mouth-direction*2.6-Vector3.UP*.14,64.])
	stage.add_child(outside)
	outside.position.y=10.8
	town=preload("res://station/road.gd").new(outside,m)
	town.build(walker)
	for item in outside.find_children("*","GeometryInstance3D",true,false): item.layers=128
	env.sky=town.sky
	outside.visible=false
	VIEWS.append_array([
		["five",Vector3(-53.22,11.71,55.9),Vector3(-42.7,7.77,55.9),67.],
		["junction",Vector3(-38.3,8.22,55.9),Vector3(-31.31,7.94,55.5),69.],
		["mall",Vector3(8.47,8.22,51.46),Vector3(-10.5,8.,52.3),62.],
		["street",Vector3(-56.3,12.42,55.9),Vector3(-66.,12.81,51.),64.],
		["landing",Vector3(7.91,7.02,35.7),Vector3(7.54,8.18,40.),66.]])
	VIEWS.append(["saloon",Vector3(6.02,1.62,15.9),Vector3(6.02,1.34,-3.2),67.])
	VIEWS.append(["junction_road",Vector3(-25.8,12.42,55.9),Vector3(1.,11.8,43.),70.])
	add_child(body)
	add_child(steps)
	add_child(hud)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.position=Vector2(20,16)
	hud.add_theme_font_size_override("font_size",18)
	hud.add_theme_constant_override("outline_size",7)
	hud.visible=false
	# Keep scripted comparisons independent of personal settings.
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().is_empty():
		pref_path=""
	controls=Settings.new(pref_path,true)
	add_child(tuning)
	tuning.setup(controls)
	tuning.done.connect(close_panel)
	add_child(maps)
	maps.setup(self,pref_path!="")
	goto_view(0 if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().is_empty() else 2)
	sync_mirror()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map="):
			maps.open_map(arg.trim_prefix("--map="))
			return
		if arg=="--station-film":
			set_process(false)
			showcase=preload("res://station/station_preview.gd").new()
			showcase.run(self)
			return
		if arg.begins_with("--inspect="):
			set_process(false)
			capturing=true
			showcase=preload("res://station/inspection.gd").new()
			showcase.run(self,arg.trim_prefix("--inspect="))
			return
		if arg=="--movement" or arg.begins_with("--movement-shots="):
			showcase=preload("res://station/motion_preview.gd").new()
			set_process(false)
			var path="" if arg=="--movement" else arg.trim_prefix("--movement-shots=")
			showcase.record(self,path)
			return
		if arg.begins_with("--tour-shots="):
			record_tour(arg.trim_prefix("--tour-shots="))
			return
		if arg.begins_with("--bench="):
			benchmark(arg.trim_prefix("--bench="))
			return
		if arg.begins_with("--shots="):
			shot_dir=arg.trim_prefix("--shots=")
			series(true)
			return
		if arg.begins_with("--view="): goto_view(arg.trim_prefix("--view=").to_int()-1)
	pointer.set_captured(true)

func goto_view(i:int):
	tour=null
	if i<0 or i>=VIEWS.size(): return
	current_view=i
	_at_cab=false
	free=false
	var v=VIEWS[i]
	cam.position=v[1]
	back_to_walk=cam.position
	cam.look_at(v[2])
	cam.fov=v[3]
	yaw=cam.rotation.y
	pitch=cam.rotation.x
	_reset_motion(cam.position,cam.fov)
	sync_mirror()

func _reset_motion(eye:Vector3, fov:float):
	base_fov=fov
	cam.fov=fov
	motion=Locomotion.new(eye,controls)
	if maps.custom: walker.avatar=motion
	motion.footfall.connect(_footfall)
	motion.takeoff.connect(_takeoff)
	if not capturing: body.pose(motion.pose(yaw,pitch),walker,0.)

func enter_edited_view(pose:Dictionary):
	if not pose.eye.is_finite(): return
	tour=null
	_at_cab=false
	free=false
	walker.standing=0.
	yaw=pose.yaw
	pitch=-.09
	cam.position=pose.eye
	cam.rotation=Vector3(pitch,yaw,0)
	back_to_walk=cam.position
	_reset_motion(cam.position,68.)
	sync_mirror()

func _edited_shortcut(event:InputEventKey)->bool:
	var k=event.keycode
	var station=maps.nearby_station()
	if station>=0 and k in [KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_1] and not event.ctrl_pressed:
		maps.visit_station(station,1 if k==KEY_PAGEDOWN else (-1 if k==KEY_PAGEUP else 0))
		return true
	if event.ctrl_pressed and k>=KEY_1 and k<=KEY_8:
		var number=k-KEY_0
		for link in walker.links:
			if station>=0 and link.o.get("city_id",-1)!=station: continue
			if link.o.k=="exit" and link.o.get("num",0)==number:
				enter_edited_view(walker.start_pose(link.o.id))
				return true
		maps.notice("이 맵에는 %d번 출구가 없습니다."%number)
		return true
	if k in [KEY_HOME,KEY_1]:
		enter_edited_view(walker.start_pose())
		return true
	if k in [KEY_T,KEY_J]:
		for deck in walker.decks:
			if station>=0 and deck.o.get("city_id",-1)!=station: continue
			if (k==KEY_T and deck.o.k=="train") or (k==KEY_J and deck.o.k=="walk"):
				enter_edited_view(walker.start_pose(deck.o.id))
				return true
		maps.notice("이 맵에 해당 시설이 없습니다.")
		return true
	# Never apply fixed reference camera coordinates or its tour to a custom map.
	if k in [KEY_F4,KEY_F5,KEY_F6,KEY_F9,KEY_F10,KEY_PAGEUP,KEY_PAGEDOWN,KEY_P,KEY_L] or (k>=KEY_2 and k<=KEY_9):
		maps.notice("원본 망포역 전용 기능입니다.     Home   시작점     Ctrl+1~8   출구")
		return true
	return false

func _footfall(at:Vector3,left:bool,speed:float,impact:float):
	if not muted: steps.step(at,left,speed,impact,motion.running_input)

func _takeoff(speed:float):
	if not muted: steps.takeoff(speed)

func _stop_tour():
	tour=null
	back_to_walk=cam.position
	_reset_motion(cam.position,cam.fov)

func at_stair_lip(at:Vector3) -> bool:
	for id in Walk.EXITS:
		var p=Walk.Access.local(id,at)
		if absf(p.x)<5.6 and absf(p.z-14.)<9.: return true
	return false

func sync_mirror():
	body.visible=not (free or capturing or tour!=null)
	if maps.custom: return
	var size=Vector2i(get_viewport().get_visible_rect().size*.62)
	if plane.size!=size: plane.size=size
	var t=cam.global_transform
	# A floor change, not a head bob or jump, should change lighting and visible floors.
	var eye:Vector3=motion.anchor if not (free or capturing or tour!=null) else t.origin
	island_x=16.92 if eye.x>8.46 else 0.
	stage.get_node("Up").visible=eye.y<=8.5 and (island_x==0. or eye.y>=5.7)
	stage.get_node("Down").visible=eye.y<=8.5 and (island_x>0. or eye.y>=5.7)
	var upper=eye.y>5.8
	hall_root.visible=(eye.y>2. or abs(eye.x-island_x)<1.92 and abs(eye.z)>7.) and (eye.y<12.2 or at_stair_lip(eye))
	outside.visible=eye.y>8.46 or (eye.y>6.6 and (eye.x< -6. or eye.x>12.))
	reflected.far=28. if upper else 48.
	for e in entrances:
		e.visible=upper and (eye.y>=8.5 or e.position.distance_to(eye)<45.)
	env.background_mode=Environment.BG_SKY if outside.visible else Environment.BG_COLOR
	Lighting.apply(eye,env,reflected.environment,town.sun,lights_on,trim_steps*.1)
	var saloon=eye.y<3.8 and eye.x>4.62 and eye.x<8.4
	plane.render_target_update_mode=SubViewport.UPDATE_DISABLED if eye.y>9. or (saloon and -t.basis.z.x>0.14) else SubViewport.UPDATE_ALWAYS
	reflected.far=19. if saloon else reflected.far
	for platform in platforms: platform.visible=eye.y<6.1 or abs(eye.x-platform.get_parent().position.x)<2. and abs(eye.z)<28.
	var b=t.basis
	var flip=Vector3(1,-1,1)
	var plane_level=(6.6 if eye.z>39. else 5.4) if eye.y>5.7 else 0.
	reflected.global_transform=Transform3D(Basis(b.x*flip,-b.y*flip,b.z*flip),t.origin*flip+Vector3.UP*2.*plane_level)
	reflected.fov=cam.fov
	for side in mirrors:
		var camera:Camera3D=mirrors[side]
		var view=camera.get_parent()
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if eye.y<4. and -t.basis.z.x*side>-.71 and not compare and (not saloon or (side>0 and t.basis.z.x>.42)) else SubViewport.UPDATE_DISABLED
		var half=Vector2i(size*.83)
		if view.size!=half: view.size=half
		var axis=Vector3(-1,1,1)
		var through=t.origin*axis+Vector3.RIGHT*2.*(island_x+side*4.255)
		camera.global_transform=Transform3D(Basis(-b.x*axis,b.y*axis,b.z*axis),through)
		camera.fov=cam.fov

func start_tour():
	_at_cab=false
	free=false
	tour=Tour.new()
	cam.fov=64.
	update_tour(0.)

func update_tour(delta:float):
	var going=tour.tick(walker,delta)
	cam.position=tour.eye
	yaw=tour.yaw
	pitch=tour.pitch
	cam.rotation=Vector3(pitch,yaw,0)
	if not going:
		if tour.blocked: push_error("Blocked on tour at "+str(cam.position))
		_stop_tour()
	sync_mirror()

func record_tour(path:String):
	capturing=true
	DirAccess.make_dir_recursive_absolute(path)
	start_tour()
	var errors=0
	for meter in [3,9,14,20,30,39,46,52,61,66,69,73,77,80,84,90,96,103,108,111]:
		while tour!=null and tour.distance<float(meter): update_tour(1./60.)
		if await shot(path.path_join("walk%03d.png"%meter),25 if meter==3 else 6): errors+=1
		if tour==null: break
	await get_tree().process_frame
	get_tree().quit(errors)

func benchmark(path:String):
	# Moving-camera timing excludes the first shader compilations and all PNG I/O.
	capturing=true
	var log=FileAccess.open(path,FileAccess.WRITE)
	log.store_line("view,width,height,frames,mean_fps,median_ms,p95_ms,draws,primitives")
	for i in [0,9,20,14]:
		goto_view(i)
		var start=cam.position
		for frame in 28: await RenderingServer.frame_post_draw
		var durations=[]
		var last=Time.get_ticks_usec()
		var began=last
		for frame in 100:
			cam.position=start+cam.global_basis.z*(.6*sin(frame*PI/50.))
			sync_mirror()
			await RenderingServer.frame_post_draw
			var now=Time.get_ticks_usec()
			durations.append(float(now-last)*.001)
			last=now
		durations.sort()
		var size=get_viewport().get_visible_rect().size
		var line="%s,%d,%d,100,%.1f,%.2f,%.2f,%d,%d"%[VIEWS[i][0],size.x,size.y,1e8/(last-began),durations[49],durations[94],Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
		log.store_line(line)
		log.flush()
		print(line)
	log.close()
	await get_tree().process_frame
	get_tree().quit()

func shot(path:String,frames:=3):
	var vis=hud.visible
	hud.hide()
	for frame in frames: await RenderingServer.frame_post_draw
	var image=get_viewport().get_texture().get_image()
	var err=image.save_png(path)
	print("CAPTURE ",path," ",image.get_size()," error=",err," frames/s=",Engine.get_frames_per_second()," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	hud.visible=vis
	return err

func series(exit:bool):
	if capturing: return
	capturing=true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shot_dir))
	var original=cam.transform
	var saved_motion=motion
	var saved_fov=base_fov
	var facing=Vector2(yaw,pitch)
	var previous=current_view
	var base=back_to_walk
	var fov=cam.fov
	var errors=0
	for i in VIEWS.size():
		goto_view(i)
		var err=await shot(shot_dir.path_join(VIEWS[i][0]+".png"),29 if i==0 else 5)
		if err: errors+=1
	cam.transform=original
	current_view=previous
	back_to_walk=base
	motion=saved_motion
	base_fov=saved_fov
	yaw=facing.x
	pitch=facing.y
	cam.fov=fov
	capturing=false
	sync_mirror()
	if exit:
		await get_tree().process_frame
		get_tree().quit(errors)

func toggle_panel():
	if tuning.visible:
		close_panel()
		return
	if tour!=null: _stop_tour()
	if free:
		free=false
		_at_cab=false
		cam.position=back_to_walk
		_reset_motion(cam.position,base_fov)
	_mouse_before_panel=pointer.captured
	pointer.set_captured(false)
	tuning.show()
	tuning.readout(motion.speed,reduced_motion)

func close_panel():
	tuning.end_edit()
	tuning.flush()
	tuning.hide()
	pointer.set_captured(_mouse_before_panel)

func _exit_tree():
	if tuning!=null and is_instance_valid(tuning) and tuning.is_node_ready():
		tuning.end_edit()
		tuning.flush()

func _input(event):
	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		if capturing or showcase!=null or maps.busy() or tuning.visible: return
		var jump=pointer.read_pad(event)
		if tour!=null and (jump or not pointer.pad_move().is_zero_approx() or not pointer.pad_look(.1,100).is_zero_approx()): _stop_tour()
		if jump and not free: motion.request_jump()
		get_viewport().set_input_as_handled()
		return
	if capturing or showcase!=null or not event is InputEventKey or not event.pressed: return
	if not tuning.visible and maps.shortcut(event):
		get_viewport().set_input_as_handled()
		return
	# Handle Tab before GUI focus traversal. Numeric input never selects a viewpoint.
	if event.keycode==KEY_TAB or (event.keycode==KEY_ESCAPE and tuning.visible):
		if not event.echo:
			if event.keycode==KEY_ESCAPE and tuning.editing(): tuning.end_edit(true)
			else: toggle_panel()
		get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if capturing or showcase!=null or maps.busy(): return
	if tuning.visible:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT: tuning.end_edit()
			return
		if tuning.editing() or not event is InputEventKey: return
		if not event.keycode in [KEY_SPACE,KEY_N,KEY_M,KEY_F11]: return
	if event is InputEventMouseButton:
		if event.pressed:
			pointer.play_button(event)
			if tour==null:
				if event.button_index==MOUSE_BUTTON_WHEEL_UP: base_fov=maxf(30.,base_fov-3.)
				if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: base_fov=minf(88.,base_fov+3.)
				cam.fov=base_fov
	if event is InputEventMouseMotion and pointer.captured:
		if tour!=null: return
		yaw-=event.relative.x*.0022*controls.values.sensitivity*.01
		pitch=clamp(pitch-event.relative.y*.0022*controls.values.sensitivity*.01,-1.54,1.54)
		cam.rotation=Vector3(pitch,yaw,0)
	if not (event is InputEventKey and event.pressed and not event.echo): return
	var k=event.keycode
	if maps.custom and _edited_shortcut(event): return
	if k==KEY_F6:
		if tour!=null: _stop_tour()
		else: start_tour()
		return
	if tour!=null and k in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE,KEY_F,KEY_F4,KEY_F9,KEY_F10,KEY_ESCAPE]: _stop_tour()
	if k>=KEY_1 and k<=KEY_9:
		if event.ctrl_pressed and k!=KEY_9: goto_view(16+k-KEY_1)
		elif event.shift_pressed: goto_view(9+k-KEY_1)
		else: goto_view(k-KEY_1)
	match k:
		KEY_T: goto_view(2 if current_view==29 else 29)
		KEY_J: goto_view(30)
		KEY_F4:
			if _at_cab:
				yaw=_cab_return.x
				pitch=_cab_return.y
				_at_cab=false
				free=false
				cam.position=back_to_walk
				cam.rotation=Vector3(pitch,yaw,0.)
				_reset_motion(cam.position,base_fov)
			else:
				back_to_walk=motion.anchor
				free=true
				_cab_return=Vector2(yaw,pitch)
				_at_cab=true
				cam.position=Vector3(4.96,1.13,-63.4)
				cam.look_at(Vector3(6.,.83,-59.4))
				yaw=cam.rotation.y
				pitch=cam.rotation.x
				cam.fov=52.
		KEY_MINUS,KEY_KP_SUBTRACT: trim_steps=maxi(-10,trim_steps-1)
		KEY_EQUAL,KEY_PLUS,KEY_KP_ADD: trim_steps=mini(10,trim_steps+1)
		KEY_0,KEY_KP_0: trim_steps=0
		KEY_ESCAPE: pointer.set_captured(false)
		KEY_SPACE:
			if not free: motion.request_jump()
		KEY_M: reduced_motion=not reduced_motion
		KEY_N: muted=not muted
		KEY_F:
			_at_cab=false
			if not free:
				back_to_walk=motion.anchor
			else:
				cam.position=back_to_walk
			free=not free
			cam.rotation=Vector3(pitch,yaw,0.)
			_reset_motion(back_to_walk,base_fov)
		KEY_F3:
			stats=not stats
			hud.visible=stats
		KEY_PAGEUP: goto_view(posmod(current_view-1,VIEWS.size()))
		KEY_PAGEDOWN: goto_view(posmod(current_view+1,VIEWS.size()))
		KEY_H:
			hud.visible=not hud.visible
			if hud.visible: maps.toast.hide()
		KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_P:
			compare=not compare
			env.ssao_enabled=not compare
			env.glow_enabled=not compare
			env.tonemap_mode=Environment.TONE_MAPPER_LINEAR if compare else Environment.TONE_MAPPER_FILMIC
			for key in ["stonetrue","stonefalse","hall","upper"]:
				m[key].set_shader_parameter("reflectivity",0. if compare else {"hall":.37,"upper":.16}.get(key,1.))
			cam.set_cull_mask_value(5,not compare)
		KEY_L:
			lights_on=not lights_on
			for light in stage.find_children("*","Light3D",true,false): light.visible=lights_on
		KEY_F5:
			var cfg=ConfigFile.new()
			var grounded=Transform3D(Basis.from_euler(Vector3(pitch,yaw,0)),motion.anchor)
			cfg.set_value("cam","transform",cam.transform if free or tour!=null else grounded)
			cfg.set_value("cam","fov",cam.fov if free or tour!=null else base_fov)
			cfg.set_value("cam","flight",free)
			cfg.set_value("cam","base",back_to_walk)
			cfg.save("user://camera.cfg")
		KEY_F9:
			_at_cab=false
			var cfg=ConfigFile.new()
			if cfg.load("user://camera.cfg")==OK:
				cam.transform=cfg.get_value("cam","transform")
				cam.fov=cfg.get_value("cam","fov")
				free=cfg.get_value("cam","flight")
				back_to_walk=cfg.get_value("cam","base",VIEWS[0][1])
				yaw=cam.rotation.y
				pitch=cam.rotation.x
				_reset_motion(back_to_walk if free else cam.position,cam.fov)
		KEY_F10: series(false)
		KEY_F12:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shot_dir))
			capturing=true
			await shot(shot_dir.path_join("shot-%s.png"%Time.get_ticks_msec()))
			capturing=false

func drive(delta:float, axis:Vector3, running:bool):
	motion.advance(walker,delta,axis,yaw,running)
	body.pose(motion.pose(yaw,pitch),walker,delta)
	cam.position=motion.camera_position(yaw,reduced_motion)
	cam.rotation=motion.camera_rotation(yaw,pitch,reduced_motion)
	cam.fov=base_fov + (0. if reduced_motion else controls.values.fov*motion.sprint)
	sync_mirror()

func _process(delta):
	if capturing or maps.busy(): return
	if tour!=null:
		update_tour(minf(delta,.1))
		refresh_hud()
		return
	var lr=float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var fb=float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var move=Vector3.ZERO if tuning.editing() else Vector3(lr,0,fb)
	if pointer.captured and not tuning.visible:
		move+=pointer.pad_move()
		var look=pointer.pad_look(delta,controls.values.sensitivity)
		yaw-=look.x
		pitch=clampf(pitch-look.y,-1.54,1.54)
		if free and not look.is_zero_approx(): cam.rotation=Vector3(pitch,yaw,0)
	if free:
		move=cam.basis*move
		move.y+=float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q))
		cam.position+=move.normalized()*minf(delta,.12)*5.
		sync_mirror()
	else:
		drive(delta,move,Input.is_key_pressed(KEY_SHIFT) or pointer.pad_run)
	refresh_hud()

func refresh_hud():
	if tuning.visible: tuning.readout(motion.speed,reduced_motion)
	if hud.visible:
		var mode="TOUR" if tour!=null else ("FREE" if free else "%.1f m/s"%motion.speed)
		hud.text="K241    MANGPO     /     %s     •     %d°     %s\nTab   Movement settings       T   Train       J   Junction       F4   Cab       WASD   Move       Shift   Run       Space   Jump       M   Camera %s       N   Steps %s\nF   Fly       Q / E   Height       PgUp / PgDn   Views       Esc   Cursor       Ctrl 1–8   Exits\nF6   Exit 5 Tour       F5 / F9   Save / Load       P   FX       L   Lights       F10   Series       F12   PNG       H   Hide"%[mode,cam.fov,"RAW" if compare else "FILMIC","Steady" if reduced_motion else "Dynamic","Off" if muted else "On"]
		if maps.custom:
			hud.text="StationLab   %s    /    %s\nF2   Maps      Ctrl+O   Open      Ctrl+R   Reload      Ctrl+0   Original\nHome   Start      Ctrl+1–8   Exits      T   Train      J   Street      Tab   Settings      F   Fly      H   Hide"%[maps.current_path.get_file(),mode]
		else:
			hud.text+="\nExposure   - / +     %.1f EV       0   Reset      F2   Maps      Ctrl+O   Open .station"%[trim_steps*.1]
		if maps.custom and not walker.plan.city_starts.is_empty(): hud.text+="\nPage Up / Down   역 이동"
		hud.text+="\n패드     왼쪽 스틱 이동     오른쪽 스틱 시점     A 점프     RT 달리기     커서가 보이면 A / Start 재개"
		if stats: hud.text+="\n%d fps     %d draws     %d primitives     %s"%[Engine.get_frames_per_second(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),str(cam.position)]

