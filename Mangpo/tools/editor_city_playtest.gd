extends SceneTree
## Exercise StationLab through its real viewport. Run only in an isolated desktop.
## Pass a read-only legacy .station path and a fresh evidence directory after --.
var app
var output:String
var checked=0
var failures=0
var menu_entries={}

func _initialize():
	run.call_deferred()

func check(ok:bool,description:String)->bool:
	checked+=1
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",description)
	return ok

# JSON does not preserve Godot numeric types. Compare all fields, with a
# sub-micrometre tolerance on measurements, and print the first discrepancy.
func same_data(a,b,path:="city")->bool:
	if a is Dictionary and b is Dictionary:
		if a.size()==b.size():
			for k in a:
				if not b.has(k) or not same_data(a[k],b[k],path+"."+str(k)): return false
			return true
	elif a is Array and b is Array:
		if a.size()==b.size():
			for i in a.size():
				if not same_data(a[i],b[i],path+"["+str(i)+"]"): return false
			return true
	elif (a is float or a is int) and (b is float or b is int):
		if absf(float(a)-float(b))<.0000001: return true
	elif typeof(a)==typeof(b) and a==b: return true
	print("DIFF ",path," ",str(a).left(160)," -> ",str(b).left(160))
	return false

func frames(n:=3):
	for i in n: await process_frame

func capture(name:String):
	await frames()
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var path=output.path_join(name+".png")
	var img=root.get_texture().get_image()
	check(img.save_png(path)==OK,"capture "+name+" "+str(img.get_size()))

func mouse(at:Vector2,pressed:bool,double:=false):
	var e=InputEventMouseButton.new()
	e.position=at
	e.global_position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
	e.pressed=pressed
	e.double_click=double
	root.push_input(e,true)

func motion(at:Vector2,pressed:=false):
	var e=InputEventMouseMotion.new()
	e.position=at
	e.global_position=at
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(e,true)

func click(at:Vector2,double:=false):
	motion(at)
	mouse(at,true,double)
	mouse(at,false)
	await frames()

func tap(control:Control):
	await click(control.get_global_rect().get_center())

func key(code:int,ctrl:=false,shift:=false):
	for pressed in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.ctrl_pressed=ctrl
		e.shift_pressed=shift
		e.pressed=pressed
		root.push_input(e,true)
	await frames()

func pad_axis(axis:JoyAxis,value:float):
	var event=InputEventJoypadMotion.new()
	event.axis=axis
	event.axis_value=value
	root.push_input(event,true)

func pad_button(button:JoyButton,pressed:bool):
	var event=InputEventJoypadButton.new()
	event.button_index=button
	event.pressed=pressed
	root.push_input(event,true)

func check_pad_help():
	var strip=app.help_strip
	var visible=strip.is_visible_in_tree() and Rect2(Vector2.ZERO,root.size).encloses(strip.get_global_rect())
	check(visible and "Shift / RT 달리기" in strip.text and "Space / A 점프" in strip.text
		and "B 점프" not in strip.text and "RB" not in strip.text,
		"F5 help shows RT run and A jump at "+str(root.size))

func station_jump():
	if not app.pointer.captured: await click(root.get_visible_rect().get_center())
	if not check(app.pointer.captured,"F5 ready for jump at exit 1"): return
	var launches=[]
	app.player.takeoff.connect(func(_speed): launches.append(app.player.anchor))
	var start=app.player.anchor
	pad_button(JOY_BUTTON_B,true)
	await frames(12)
	pad_button(JOY_BUTTON_B,false)
	await frames(3)
	check(launches.is_empty() and not app.player.airborne and not app.player.running_input
		and app.player.anchor==start and app.pointer.captured,"F5 B does not jump or change movement")
	# Simulate focus changes without switching to a window on the user's desktop.
	for button in [JOY_BUTTON_START,JOY_BUTTON_A]:
		var label="Start" if button==JOY_BUTTON_START else "A"
		app.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await frames(2)
		app.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		await frames(2)
		check(not app.pointer.captured,"F5 cursor released before "+label)
		pad_button(button,true)
		await frames(12)
		pad_button(button,false)
		await frames(3)
		check(app.pointer.captured and launches.is_empty() and not app.player.airborne,
			"F5 "+label+" resumes without jumping")
	pad_button(JOY_BUTTON_A,true)
	await frames(15)
	await capture("11-a-jump")
	print("F5 A jump takeoffs ",launches.size()," height ",app.player.height," m, start ",start)
	check(launches.size()==1 and app.player.airborne and app.player.height>.4,"F5 next A press jumps")
	await frames(34)
	pad_button(JOY_BUTTON_A,false)
	await frames(3)
	check(launches.size()==1 and not app.player.airborne and app.player.height==0.
		and app.player.anchor==start,"F5 holding A gives one jump and lands at the same point")
	await capture("11-a-landed")

func rt_transition():
	if not app.pointer.captured: await click(root.get_visible_rect().get_center())
	if not check(app.pointer.captured,"F5 pad input on isolated desktop"): return
	# Keep walking forward throughout. Check real movement before reaching the barrier.
	pad_axis(JOY_AXIS_LEFT_Y,-1.)
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,.49)
	await frames(12)
	var walk=app.player.speed
	check(not app.player.running_input and walk>0.,"F5 RT 0.49 stays walking")
	pad_button(JOY_BUTTON_RIGHT_SHOULDER,true)
	await frames(2)
	check(not app.player.running_input and not app.player.airborne,"F5 old RB binding inactive")
	pad_button(JOY_BUTTON_RIGHT_SHOULDER,false)
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,.50)
	await frames(22)
	check(app.player.running_input and app.player.speed>walk,"F5 RT 0.50 starts accelerating")
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,.40)
	await capture("gangnam-rt-running")
	var running=app.player.speed
	check(app.player.running_input and running>walk*2.,"F5 RT 0.40 keeps running on release")
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,.35)
	await frames(19)
	var released=app.player.speed
	print("F5 RT walk ",walk," run ",running," released ",released," m/s at ",app.player.anchor)
	check(not app.player.running_input and is_equal_approx(released,walk),"F5 RT 0.35 returns to walking")
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	await capture("gangnam-rt-released")
	check(not app.player.running_input and is_equal_approx(app.player.speed,walk),"F5 released RT keeps walking")
	pad_axis(JOY_AXIS_LEFT_Y,0.)

func select_menu(id:String):
	if not check(menu_entries.has(id),"menu entry "+id): return false
	var entry=menu_entries[id]
	var menu=entry[0].get_popup()
	await tap(entry[0])
	check(menu.visible and not menu.is_item_disabled(entry[1]),"open menu "+entry[0].text+" / "+menu.get_item_text(entry[1]))
	menu.hide()
	menu.index_pressed.emit(entry[1])
	await frames(5)
	if app.dialog is ConfirmationDialog and not app.dialog is FileDialog:
		app.dialog.confirmed.emit()
		await frames(5)
	return true

func select_file(path:String):
	if not check(app.dialog is FileDialog,"file chooser "+path.get_file()): return false
	print("CHOOSER ",app.dialog.title," suggestion=",app.dialog.current_file)
	app.dialog.file_selected.emit(path)
	await frames(5)
	return true

func stations()->Array:
	if not app.city: return []
	return app.city.data.items.filter(func(item): return item.k=="station")

func place(path:String,offset:Vector2):
	var before=stations().size()
	await tap(app.actions.place_station)
	if not await select_file(path): return false
	if stations().size()==before:
		var p=app.overlay.get_global_rect().get_center()+offset
		motion(p)
		await capture("placing-"+str(before))
		await click(p)
	if not check(stations().size()==before+1,"place "+path.get_file()): return false
	await key(KEY_HOME)
	return true

func on_added(node:Node):
	# Avoid native dialogs on the user's desktop and bypass only file selection.
	if node is FileDialog: node.use_native_dialog=false

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:
		printerr("Expected a legacy map and a new QA directory")
		quit(2)
		return
	output=args[1]
	if DirAccess.make_dir_recursive_absolute(output)!=OK or FileAccess.file_exists(output.path_join("개봉역.station")):
		printerr("Use a fresh evidence directory")
		quit(2)
		return
	node_added.connect(on_added)
	root.mode=Window.MODE_WINDOWED
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1600,900)
	app=load("res://editor/editor.tscn").instantiate()
	root.add_child(app)
	# Never let simulated edits replace the user's recovery file.
	app.autosave.timeout.disconnect(app._backup)
	app.autosave.stop()
	await frames(8)
	check(app.plan.data.items.size()==101 and app.current_path==args[0],"legacy map intact (101 items)")
	await capture("01-legacy")
	for button in app.menu_top.get_children():
		if button is MenuButton:
			var menu=button.get_popup()
			for i in menu.item_count:
				if not menu.is_item_separator(i):
					menu_entries[menu.get_item_metadata(i)]=[button,i]
	if await samples():
		await city_flow()
	print("EDITOR CITY CHECKS ",checked," failures ",failures)
	quit(1 if failures else 0)

func samples():
	var counts=[]
	var expected={"medium":["망포역",8],"large":["강남역",12],"small":["청계산입구역",2]}
	for size in ["medium","large","small"]:
		if not await select_menu("sample_"+size): return false
		var sites=app.plan.data.items
		var exits=sites.filter(func(o): return o.k=="exit").size()
		print("SAMPLE ",size," ",app.plan.data.title," ",sites.size()," items ",exits," exits ",app.plan.data.levels.size()," levels ",app.layout.warnings)
		counts.append(sites.size())
		check(app.current_path=="" and exits>0 and app.layout.warnings.is_empty(),size+" independent sample, connected links")
		check(expected[size][0] in app.plan.data.title and exits==expected[size][1],size+" station reference and exit count")
		await capture("02-"+size)
		if size=="large": await gangnam(sites)
	check(counts[2]<counts[0] and counts[0]<counts[1],"small < medium < large")
	await key(KEY_1,true)
	var id=app.selected
	if not check(id>0,"select exit 1"): return false
	var angle=app.plan.by_id[id].a
	await key(KEY_R)
	check(not is_equal_approx(angle,app.plan.by_id[id].a),"rotate before Save As")
	await key(KEY_S,true,true)
	var path=output.path_join("개봉역.station")
	if not await select_file(path): return false
	if not check(FileAccess.file_exists(path) and not app.changed,"saved Korean station file"): return false
	print("SAVED ",app.plan.data.title," path=",app.current_path)
	await capture("03-saved")
	await key(KEY_Z,true)
	check(app.plan.data.title=="개봉역" and is_equal_approx(angle,app.plan.by_id[id].a),"undo geometry after Save As preserves new name")
	print("UNDO SAVE AS ",app.plan.data.title)
	await key(KEY_Y,true)
	check(app.plan.data.title=="개봉역" and not app.changed,"redo restores saved station")
	return true

func gangnam(sites:Array):
	var gate=sites.filter(func(o):return o.get("transfer_end",false))
	var platform=sites.filter(func(o):return o.k=="platform")
	var exits=[]
	for o in sites:
		if o.k=="exit" and app.plan.data.levels[o.level].name.begins_with("B1"): exits.append(int(o.num))
	exits.sort()
	check(exits==range(1,13),"Gangnam B1 exits 1–12")
	check(platform.size()==2 and platform.all(func(o):return app.plan.data.levels[o.level].name.begins_with("B4") and "신분당선" in app.plan.data.levels[o.level].name),"Gangnam B4 Shinbundang only")
	if DisplayServer.get_name()!="headless":
		await exit_labels()
		root.size=Vector2i(1070,640)
		await frames(6)
		await key(KEY_HOME)
		await capture("gangnam-b1-min")
		await exit_labels()
		root.size=Vector2i(1600,900)
		await frames(6)
		await key(KEY_HOME)
	if not check(gate.size()==1 and gate[0].k=="gate","one terminating transfer gate"): return
	var g=gate[0]
	await key(KEY_PAGEDOWN)
	await key(KEY_HOME)
	if not check(app.active==g.level and app.plan.data.levels[app.active].name.begins_with("B3"),"Gangnam B3 interchange"): return
	await capture("gangnam-b3")
	var floor_y=app.plan.y(g)
	var point=app.overlay.global_position+app.overlay.screen(app.plan.center(g),floor_y)
	await click(point)
	if not check(app.selected==g.id,"select Line 2 transfer gate from B3"): return
	await key(KEY_F)
	await capture("gangnam-selection")
	await key(KEY_F5)
	if not check(app.playing,"F5 selected transfer gate"): return
	var direction=app.plan.axis(g)
	var center=app.plan.center(g)
	var eye=app.player.anchor
	print("F5 gate initial ",eye," distance ",Vector2(eye.x,eye.z).distance_to(center)," yaw ",app.yaw)
	check((center-Vector2(eye.x,eye.z)).dot(direction)>3.0,"selected gate starts on approach with sign in sight")
	await capture("gangnam-gate-start")
	check_pad_help()
	if DisplayServer.get_name()!="headless": await rt_transition()
	await key(KEY_ESCAPE)
	if DisplayServer.get_name()=="headless": return
	# Start on the approach pavement through Shift+F5 and aim via a mouse event.
	await key(KEY_HOME)
	await key(KEY_F5,false,true)
	var approach=center-direction*6.5
	await click(app.overlay.global_position+app.overlay.screen(approach,floor_y))
	if not check(app.playing,"Shift+F5 approach pavement"): return
	if not app.pointer.captured: await click(root.get_visible_rect().get_center())
	if check(app.pointer.captured,"mouse look on isolated desktop"):
		var e=InputEventMouseMotion.new()
		var yaw_target=deg_to_rad(g.a)+PI
		e.relative=Vector2(angle_difference(yaw_target,app.yaw),app.pitch)/(.0022*app.move_set.values.sensitivity*.01)
		root.push_input(e,true)
		await capture("gangnam-sign")
		var start=app.player.anchor
		pad_axis(JOY_AXIS_LEFT_Y,-1.)
		pad_axis(JOY_AXIS_TRIGGER_RIGHT,1.)
		await frames(110)
		eye=app.player.anchor
		var meter=(Vector2(eye.x,eye.z)-center).dot(direction)
		print("GATE approach ",start," stopped ",eye," beyond midpoint ",meter)
		check(start.distance_to(eye)>2.0 and meter<.25,"walk to and stop at transfer gate")
		await frames(16)
		check(eye.distance_to(app.player.anchor)<.02,"transfer gate remains blocked")
		await capture("gangnam-stop")
		pad_axis(JOY_AXIS_TRIGGER_RIGHT,0.)
		pad_axis(JOY_AXIS_LEFT_Y,0.)
	await key(KEY_ESCAPE)

func exit_labels():
	var seen={}
	var overlaps=[]
	for hit in app.overlay.hits.duplicate():
		var o=app.plan.by_id[hit[1]]
		if o.k!="exit": continue
		var at=hit[0].get_center()
		for r in app.layout.links:
			if r.o.k!="exit" or o.id==r.o.id: continue
			for p in app.overlay.corners(r.o):
				if hit[0].has_point(p):
					overlaps.append([o.num,r.o.num])
					break
		await click(app.overlay.global_position+at)
		if app.selected==o.id: seen[o.num]=true
	print("LABELS ",root.size," ",seen.keys()," overlap ",overlaps)
	check(seen.size()==12,"click all twelve labels at "+str(root.size))
	check(overlaps.is_empty(),"exit labels clear neighboring stairs at "+str(root.size))
	await key(KEY_ESCAPE)

func city_flow():
	var path=output.path_join("개봉역.station")
	if not await select_menu("new_city"): return
	if not check(app.city!=null and stations().is_empty(),"new city"): return
	check(not "저장 완료" in app.footer.text,"new city clears previous file status")
	await capture("04-empty")
	await tap(app.actions.place_station)
	if not check(app.dialog is FileDialog,"placement chooser can be canceled"): return
	app.dialog.canceled.emit()
	await frames()
	check(stations().is_empty() and not app.changed,"canceled chooser keeps clean city")
	if not await select_menu("sample_medium"): return
	motion(app.overlay.get_global_rect().get_center())
	await key(KEY_R)
	await capture("04-pending")
	await key(KEY_ESCAPE)
	check(stations().is_empty() and app.tool=="" and not app.changed,"cancel rotated preview")
	if not await place(path,Vector2(-160,0)): return
	var first=stations()[0]
	check("개봉역" in first.n,"placement uses saved name")
	var id=first.id
	var original=app.plan.center(first)
	var p=app.overlay.global_position+app.overlay.screen(app.plan.center(first),app.plan.y(first))
	await key(KEY_1)
	await click(p)
	motion(p)
	mouse(p,true)
	motion(p+Vector2(-150,58),true)
	await capture("05-drag")
	mouse(p+Vector2(-150,58),false)
	await frames()
	check(app.selected==id and app.changed,"station selected after drag")
	var moved=app.plan.center(app.city.by_id[id])
	check(not original.is_equal_approx(moved),"drag changed station position")
	var angle=app.city.by_id[id].a
	var station=app.city.by_id[id].station.duplicate(true)
	await key(KEY_R)
	check(is_equal_approx(app.city.by_id[id].a,fposmod(angle+90.,360.)),"rotate whole station")
	check(station==app.city.by_id[id].station,"local coordinates unchanged by rotation")
	await key(KEY_Z,true)
	check(is_equal_approx(app.city.by_id[id].a,angle) and moved.is_equal_approx(app.plan.center(app.city.by_id[id])),"undo rotation preserves translation")
	await key(KEY_Y,true)
	check(is_equal_approx(app.city.by_id[id].a,fposmod(angle+90.,360.)),"redo rotation")
	await capture("06-rotated")
	if not await place(path,Vector2(210,-70)): return
	var second_id=stations()[1].id
	await capture("07-two")
	await key(KEY_I)
	await capture("08-city-3d")
	await key(KEY_T)
	root.size=Vector2i(1070,640)
	await frames(6)
	await key(KEY_HOME)
	await capture("09-small-window")
	for b in [app.actions.place_station,app.actions.city,app.station_picker,app.actions.play]:
		check(Rect2(Vector2.ZERO,root.size).encloses(b.get_global_rect()),"visible "+b.text+" at "+str(root.size))
	p=app.overlay.global_position+app.overlay.screen(app.plan.center(app.city.by_id[id]),app.plan.y(app.city.by_id[id]))
	await click(p,true)
	if not check(app.station_id==id,"double-click opens station"): return
	await capture("10-interior")
	var old_floor=app.active
	await key(KEY_PAGEDOWN)
	check(app.active!=old_floor,"switch floor within station")
	await key(KEY_1,true)
	await key(KEY_R)
	check(app.city.by_id[id].station!=station and app.city.by_id[second_id].station==station,"edit one station independently")
	await key(KEY_F5)
	check(app.playing,"F5 inside station")
	await capture("11-play")
	check_pad_help()
	if DisplayServer.get_name()!="headless" and app.playing: await station_jump()
	await key(KEY_ESCAPE)
	check(not app.playing and app.station_id==id,"Esc restores station editor")
	await tap(app.actions.city)
	check(app.station_id==-1 and stations().size()==2,"return to whole city")
	await key(KEY_Z,true)
	check(app.station_id==id and same_data(app.plan.data,station),"undo across station scopes")
	await key(KEY_Y,true)
	check(app.station_id==-1 and app.city.by_id[id].station!=station,"redo across station scopes")
	await tap(app.station_picker)
	var picker=app.station_picker
	check(picker.get_popup().visible,"station picker opens")
	picker.get_popup().hide()
	var i=picker.get_item_index(second_id)
	if not check(i>=0,"second station in picker"): return
	picker.select(i)
	picker.item_selected.emit(i)
	await frames()
	check(app.station_id==second_id and app.plan.data==station,"picker scopes second station")
	await tap(app.actions.city)
	await key(KEY_S,true,true)
	var save_path=output.path_join("통합 도시.station")
	if not await select_file(save_path): return
	if not check(FileAccess.file_exists(save_path) and not app.changed,"save city"): return
	var before=app.city.data.duplicate(true)
	await key(KEY_O,true)
	if not await select_file(save_path): return
	check(app.city!=null and stations().size()==2 and app.city.data==before,"city roundtrip incl. both stations")
	check(same_data(app.city.data,before),"city field values within 1e-7")
	await key(KEY_F5)
	check(app.playing,"F5 on whole city")
	await capture("12-city-play")
	await key(KEY_ESCAPE)
	await capture("13-reopened")
