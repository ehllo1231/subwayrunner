extends SceneTree
var app
var total=0
var errors=0
func _initialize():
	test.call_deferred()

func expect(ok,message):
	total+=1
	if not ok:
		printerr("FAIL ",message)
		errors+=1
	else: print("PASS ",message)

func wait_frames(count:=2):
	for i in count: await process_frame

func mouse(p:Vector2,down:bool,index:=1,double:=false,ctrl:=false,shift:=false):
	var e=InputEventMouseButton.new()
	e.ctrl_pressed=ctrl
	e.shift_pressed=shift
	e.button_index=index
	e.button_mask=(1<<(index-1)) if down else 0
	e.position=p
	e.global_position=p
	e.double_click=double
	e.pressed=down
	root.push_input(e,true)

func motion(p,mask=0,shift:=false,ctrl:=false):
	var e=InputEventMouseMotion.new()
	e.button_mask=mask
	e.shift_pressed=shift
	e.ctrl_pressed=ctrl
	e.position=p
	e.global_position=p
	root.push_input(e,true)

func click(p,twice:=false,ctrl:=false):
	motion(p)
	mouse(p,true,1,twice,ctrl)
	mouse(p,false)
	await wait_frames()

func tap(button):
	await click(button.get_global_rect().get_center())

func drag(a,b,ctrl:=false,shift:=false):
	motion(a)
	mouse(a,true,1,false,ctrl,shift)
	motion(b,1,shift,ctrl)
	mouse(b,false,1,false,ctrl,shift)
	await wait_frames()

func send_key(code,down:bool,ctrl:=false,shift:=false):
	var e=InputEventKey.new()
	e.pressed=down
	e.keycode=code
	e.ctrl_pressed=ctrl
	e.shift_pressed=shift
	root.push_input(e,true)

func key(code,ctrl:=false,shift:=false):
	for down in [true,false]: send_key(code,down,ctrl,shift)
	await wait_frames()

func check_modes(view):
	var P=load("res://editor/plan.gd")
	var map=P.new(false)
	var id=map.add("passage",1,Vector2.ZERO,32.,5.,12.).id
	app.install_plan(map,"")
	await key(KEY_T)
	view.scale_m=42.
	view.refresh()
	await wait_frames()
	var c=view.get_global_rect().get_center()
	await click(c)
	expect(app.selected==id,"flat picking selects an angled passage")
	for edit in ["resize","move","turn"]:
		await tap(app.actions[edit])
		for background in ["select","pan"]:
			await tap(app.actions[background])
			var grip={"resize":"end","move":"axis_x","turn":"turn"}[edit]
			var handles=view.handles(map.by_id[id])
			expect(app.selected==id and app.drag_mode==background and app.edit_mode==edit and handles.has(grip) and view.handle_at(handles[grip])==grip,background+" + "+edit+" toolbar choices")
	var original=map.data.duplicate(true)
	var pivot=view.global_position+view.turn_center()
	var start=pivot+Vector2.UP*view.TURN_RADIUS
	var end=pivot+Vector2.LEFT*view.TURN_RADIUS
	mouse(start,true)
	motion(end,1)
	await wait_frames()
	expect(view.grab=="turn" and is_equal_approx(view.ghost.a,122.) and map.data==original,"rotation preview on the ring keeps source intact")
	mouse(end,false)
	await wait_frames()
	expect(is_equal_approx(map.by_id[id].a,122.) and P.center(map.by_id[id])==Vector2.ZERO and app.history.size()==1,"ring rotation fixes center and commits once")
	await key(KEY_Z,true)
	expect(map.data==original and app.edit_mode=="turn" and app.drag_mode=="pan","undo rotation retains independent modes")
	await key(KEY_3)
	for sign_dir in [1.,-1.]:
		var o=map.by_id[id]
		var fixed=P.anchor(o,-sign_dir)
		var from=view.global_position+view.handles(o)["end" if sign_dir>0 else "begin"]
		var off=P.axis(o)*sign_dir*3.35+P.right(o)*4.
		var to=from+view.screen(off,0)-view.screen(Vector2.ZERO,0)
		mouse(from,true)
		motion(to,1)
		expect(not is_equal_approx(view.ghost.a,32.),"passage endpoint bends without Shift")
		send_key(KEY_SHIFT,true,false,true)
		expect(is_equal_approx(view.ghost.a,32.) and absf(view.ghost.l-15.35)<.002,"Shift changes preview immediately without new motion")
		send_key(KEY_SHIFT,false)
		expect(not is_equal_approx(view.ghost.a,32.),"Shift release restores bending during drag")
		motion(to,1,true)
		mouse(to,false,1,false,false,true)
		await wait_frames()
		expect(map.by_id[id].a==32. and absf(map.by_id[id].l-15.35)<.002 and P.anchor(map.by_id[id],-sign_dir).distance_to(fixed)<.001,"locked direction and fixed opposite end "+str(sign_dir))
		await key(KEY_Z,true)
	var focus=view.focus
	var angle=view.yaw
	mouse(c,true,MOUSE_BUTTON_RIGHT,false,false,true)
	motion(c+Vector2(47,19),MOUSE_BUTTON_MASK_RIGHT,true)
	expect(view.yaw!=angle and view.elevation==PI*.5 and view.focus==focus,"Shift + right drag rotates drawing without tilting or panning")
	motion(c,MOUSE_BUTTON_MASK_RIGHT,true)
	mouse(c,false,MOUSE_BUTTON_RIGHT)
	await wait_frames()
	expect(not app.context_menu.visible and app.selected==id and app.edit_mode=="resize","returning to right drag origin does not open context menu")
	var scale_before=view.scale_m
	await tap(app.actions.iso)
	expect(not app.flat_view and app.model.get_child_count()>0 and not app.viewport.disable_3d and app.selected==id,"3D toggle restores meshes and selection")
	await key(KEY_T)
	expect(app.flat_view and view.focus==focus and view.scale_m==scale_before and app.selected==id and app.model.get_child_count()==0,"2D toggle returns to work area without meshes")
	await key(KEY_PAGEDOWN)
	expect(app.active==0 and view.pick(c-view.global_position)==-1 and view.scale_m==scale_before,"2D step down changes drawing only")
	await key(KEY_PAGEUP)
	await key(KEY_PAGEUP)
	await tap(app.actions.underlay)
	expect(app.active==2 and app.underlay and view.floor_plan.below==1 and view.pick(c-view.global_position)==-1 and view.floor_plan.reference.size()==1,"lower floor reference cannot be picked")
	await tap(app.actions.underlay)
	await key(KEY_PAGEDOWN)
	expect(app.active==1 and view.pick(c-view.global_position)==id and map.data==original,"floor round trip preserves map")
	map=P.new()
	app.install_plan(map,"",true)
	await key(KEY_5,true)
	await key(KEY_2)
	var base=P.anchor(map.by_id[5],-1.)
	pivot=view.global_position+view.turn_center()
	await drag(pivot+Vector2.UP*view.TURN_RADIUS,pivot+Vector2.LEFT*view.TURN_RADIUS)
	expect(P.anchor(map.by_id[5],-1.).distance_to(base)<.001 and is_zero_approx(map.by_id[5].a) and app.layout.warnings.is_empty(),"exit rotation keeps foot and automatic connections")
	await key(KEY_3)

func check_clipboard(view):
	var P=load("res://editor/plan.gd")
	var map=P.new(false)
	var a=map.add("pillar",1,Vector2(-3.,0.),15.,2.,2.).id
	var b=map.add("pillar",1,Vector2(3.,0.),35.,2.,2.).id
	var hall=map.add("hall",1,Vector2.ZERO,0.,13.,10.).id
	app.install_plan(map,"")
	await key(KEY_T)
	await key(KEY_V)
	await key(KEY_1)
	view.scale_m=40.
	view.refresh()
	await wait_frames()
	var c=view.get_global_rect().get_center()
	var start=view.global_position+view.screen(Vector2(-3.,0.),0.)
	var end=view.global_position+view.screen(Vector2(3.,0.),0.)
	await click(start)
	await click(end,false,true)
	expect(app.selection=={a:true,b:true},"Ctrl selects multiple 2D items above a hall")
	mouse(start,true,MOUSE_BUTTON_RIGHT)
	motion(start+Vector2(1,1),MOUSE_BUTTON_MASK_RIGHT)
	mouse(start,false,MOUSE_BUTTON_RIGHT)
	await wait_frames()
	var popup=app.context_menu
	expect(popup.visible and popup.item_count==9 and popup.get_item_metadata(4)=="group" and not popup.is_item_disabled(4) and popup.is_item_disabled(5),"short right click exposes group menu")
	popup.hide()
	await wait_frames()
	await key(KEY_G,true)
	var group=map.by_id[a].get("group",-1)
	expect(group>0 and map.by_id[b].get("group",0)==group and not map.by_id[hall].has("group"),"Ctrl+G binds only selected items")
	await key(KEY_ESCAPE)
	await click(end)
	expect(app.selection.size()==2,"select whole group from second item")
	await click(start,false,true)
	expect(app.selection.is_empty(),"Ctrl click toggles entire group off")
	await click(start)
	await key(KEY_C,true)
	var snapshot=map.data.duplicate(true)
	await key(KEY_2)
	var pivot=view.global_position+view.turn_center()
	await drag(pivot+Vector2.UP*view.TURN_RADIUS,pivot+Vector2.LEFT*view.TURN_RADIUS)
	expect(P.center(map.by_id[a]).distance_to(Vector2(0,3))<.001 and map.by_id[b].a==125. and P.center(map.by_id[hall])==Vector2.ZERO,"rotate group about its center")
	await key(KEY_Z,true)
	expect(map.data==snapshot,"one undo restores group rotation")
	await key(KEY_1)
	var pt=view.global_position+view.screen(Vector2(0,10),0.)
	mouse(pt,true,MOUSE_BUTTON_RIGHT)
	mouse(pt,false,MOUSE_BUTTON_RIGHT)
	await wait_frames()
	expect(popup.visible and popup.item_count==1 and popup.get_item_metadata(0)=="paste" and not popup.is_item_disabled(0),"right click empty canvas offers paste here")
	popup.hide()
	popup.index_pressed.emit(0)
	await wait_frames()
	expect(app.selection.size()==2 and map.data.items.size()==5 and not app.selection.has(a) and not app.selection.has(b),"context paste selects copies only")
	if app.selection.size()!=2 or map.data.items.size()!=5: return
	var copies=app.selection.keys()
	var first=map.by_id[copies[0]]
	var second=map.by_id[copies[1]]
	expect(first.group==second.group and first.group!=group and P.center(first)==Vector2(-3,10) and P.center(second)==Vector2(3,10),"paste at cursor preserves spacing and creates separate group")
	await key(KEY_Z,true)
	expect(map.data==snapshot and app.selection=={a:true,b:true},"paste is one undo")
	await key(KEY_Y,true)
	await key(KEY_G,true,true)
	expect(not map.by_id[copies[0]].has("group") and map.by_id[a].group==group,"Ctrl+Shift+G ungroups copy only")
	await key(KEY_Z,true)
	await key(KEY_D,true)
	expect(map.data.items.size()==7 and app.selection.size()==2 and map.by_id[app.selected].group!=group,"Ctrl+D duplicates multiple objects")
	await key(KEY_DELETE)
	expect(map.data.items.size()==5 and app.selection.is_empty(),"delete selected group as a unit")
	await key(KEY_Z,true)
	expect(map.data.items.size()==7 and app.selection.size()==2,"undo restores deleted group")
	var path="user://stationlab-group-"+str(Time.get_ticks_usec())+".station"
	expect(app.save_map(path) and app.load_map(path),"save and reload grouped plan")
	DirAccess.remove_absolute(path)
	app.select_object(a)
	expect(app.selection=={a:true,b:true},"saved group persists and does not bind copies")
	await key(KEY_PAGEDOWN)
	await key(KEY_V,true)
	expect(app.plan.data.items.size()==9 and app.selection.size()==2 and app.plan.by_id[app.selected].level==0 and app.drag_mode=="select","keyboard paste on another 2D floor keeps drag mode")
	await key(KEY_Z,true)
	await key(KEY_Y,true)
	expect(app.flat_view and app.active==0 and app.selection.size()==2,"redo on destination floor")
	map=P.new()
	app.install_plan(map,"",true)
	await key(KEY_5,true)
	await key(KEY_R)
	var before=map.data.items.size()
	var previous=map.data.items.filter(func(o):return o.get("owner",0)==5)
	await key(KEY_D,true)
	var exit_id=app.selected
	var attached=map.data.items.filter(func(o):return o.get("owner",0)==exit_id)
	expect(exit_id!=5 and map.by_id[exit_id].num==9 and not previous.is_empty() and attached.size()==previous.size(),"exit duplicate remaps number and generated landings")
	var delta=P.center(map.by_id[exit_id])-P.center(map.by_id[5])
	expect((Vector2(map.by_id[exit_id].dock[0],map.by_id[exit_id].dock[1])-Vector2(map.by_id[5].dock[0],map.by_id[5].dock[1])-delta).length()<.001,"copied exit carries only its own dock")
	await key(KEY_DELETE)
	expect(map.data.items.size()==before and map.by_id.has(5),"deleting copied exit preserves original pieces")
	await key(KEY_3)

func check_background_pan(view):
	var mode="top" if view.elevation>1.56 else "3D"
	var start=Vector2(44,48)
	var pos=view.global_position+start
	var offset=Vector2(75,43)
	var mark=view.intersect(start,view.plane())
	var selection=app.selected
	var original=app.plan.data.duplicate(true)
	var rev=app.rev
	var focus=view.focus
	motion(pos)
	mouse(pos,true)
	motion(pos+Vector2(2,1),1)
	expect(view.focus==focus and app.selected==selection,mode+" small pointer movement holds selection")
	motion(pos+offset*.5,1)
	motion(pos+offset,1)
	mouse(pos+offset,false)
	await wait_frames()
	expect(view.screen(mark,view.plane()).distance_to(start+offset)<.25,mode+" background pan follows cursor")
	expect(view.drag=="" and app.selected==selection and app.rev==rev and app.plan.data==original,mode+" pan preserves selection and layout")

func check_group(view):
	var P=load("res://editor/plan.gd")
	var map=P.new(false)
	var a=map.add("pillar",1,Vector2(-3,0),0.,2.,2.).id
	var b=map.add("pillar",1,Vector2(3,0),35.,2.,2.).id
	var c=map.add("pillar",1,Vector2(8,0)).id
	var hidden=map.add("pillar",0,Vector2(-3,0)).id
	app.install_plan(map,"")
	app.change_floor(1)
	await key(KEY_V)
	await key(KEY_1)
	await key(KEY_T)
	view.scale_m=35.
	view.refresh()
	await wait_frames()
	var rect=Rect2(view.corners(map.by_id[a])[0],Vector2.ZERO)
	for id in [a,b]:
		for pt in view.corners(map.by_id[id]): rect=rect.expand(pt)
	rect=rect.grow(16)
	var start=view.global_position+rect.end
	var end=view.global_position+rect.position
	var focus=view.focus
	motion(start)
	mouse(start,true)
	motion(end,1)
	await wait_frames()
	expect(view.box_ids.size()==2 and app.selection.is_empty(),"live reverse marquee preview")
	mouse(end,false)
	await wait_frames()
	expect(app.selection=={a:true,b:true} and view.focus==focus and not app.changed,"V selects enclosed objects on visible layer")
	var before=map.data.duplicate(true)
	var from=view.global_position+view.screen(P.center(map.by_id[b]),view.plane())
	var to=from+Vector2(65,39)
	mouse(from,true)
	motion(to,1)
	await wait_frames()
	expect(app.plan.data==before and view.triggered,"group preview waits for release")
	mouse(to,false)
	await wait_frames()
	var delta=P.center(map.by_id[a])-Vector2(-3,0)
	expect(delta.length()>1 and P.center(map.by_id[b])==Vector2(3,0)+delta,"drag second member translates both equally")
	expect(P.center(map.by_id[c])==Vector2(8,0) and P.center(map.by_id[hidden])==Vector2(-3,0),"unselected and hidden objects stay fixed")
	expect(app.history.size()==1 and app.selection.size()==2,"one history entry per group move")
	var moved=map.data.duplicate(true)
	await key(KEY_Z,true)
	expect(map.data==before and app.selection.size()==2 and not app.changed,"undo group and retain selection")
	await key(KEY_Y,true)
	expect(map.data==moved and app.selection.size()==2,"redo group")
	await key(KEY_M)
	await check_background_pan(view)
	var ax=view.global_position+view.handles(map.by_id[a]).axis_x
	var old=P.center(map.by_id[a])
	await drag(ax,ax+Vector2(32,56))
	var diff=P.center(map.by_id[a])-old
	expect(absf(diff.x)>0 and diff.y==0 and P.center(map.by_id[b])-P.center(map.by_id[a])==Vector2(6,0),"axis moves group with pan + move")
	old=P.center(map.by_id[b])
	await key(KEY_RIGHT)
	expect(P.center(map.by_id[b])!=old and P.center(map.by_id[b])-P.center(map.by_id[a])==Vector2(6,0),"arrow nudge preserves spacing")
	await key(KEY_V)
	var hit=view.global_position+view.screen(P.center(map.by_id[c]),view.plane())
	await click(hit,false,true)
	expect(app.selection.size()==3,"Ctrl adds to selection")
	await click(hit,false,true)
	expect(app.selection.size()==2 and not app.selection.has(c),"Ctrl removes from selection")
	await key(KEY_ESCAPE)
	expect(app.selection.is_empty(),"Esc clears selection")
	map=P.new(false)
	var floor_id=map.add("hall",1,Vector2.ZERO,0.,30.,32.).id
	a=map.add("pillar",1,Vector2(-3,0),0.,2.,2.).id
	b=map.add("pillar",1,Vector2(3,0),0.,2.,2.).id
	app.install_plan(map,"")
	app.change_floor(1)
	await key(KEY_I)
	rect=Rect2(view.corners(map.by_id[a])[0],Vector2.ZERO)
	for id in [a,b]:
		for pt in view.corners(map.by_id[id]): rect=rect.expand(pt)
	rect=rect.grow(12)
	await drag(view.global_position+rect.position,view.global_position+rect.end,true)
	expect(app.selection.size()==2 and not app.selection.has(floor_id),"Ctrl marquee over hall selects only pillars in 3D")
	var shaft=view.global_position+view.screen(P.center(map.by_id[b]),view.plane()+.18)
	await drag(shaft,shaft+Vector2(46,18))
	expect(P.center(map.by_id[a])!=Vector2(-3,0) and (P.center(map.by_id[b])-P.center(map.by_id[a])).is_equal_approx(Vector2(6,0)) and P.center(map.by_id[floor_id])==Vector2.ZERO,"grab pillar side to move group without floor")

func check_resize(view):
	var P=load("res://editor/plan.gd")
	var map=P.new(false)
	var id=map.add("hall",1,Vector2.ZERO,32.,8.,12.).id
	app.install_plan(map,"")
	app.change_floor(1)
	await key(KEY_3)
	app.select_object(id)
	await key(KEY_T)
	view.scale_m=38.
	view.refresh()
	await wait_frames()
	for side in ["wide","narrow","begin","end","limit"]:
		var o=map.by_id[id]
		var width=side in ["wide","narrow","limit"]
		var normal=P.right(o) if width else P.axis(o)
		if side in ["narrow","begin"]: normal=-normal
		var dim="w" if width else "l"
		var fixed=P.center(o)-normal*o[dim]*.5
		var edge=view.handles(o)["wide" if side=="limit" else side]
		if side=="wide": edge=edge.lerp(view.corners(o)[1],.55)
		var pull=-10. if side=="limit" else 2.
		var drag_by=view.screen(normal*pull,view.plane())-view.screen(Vector2.ZERO,view.plane())
		var target=.5 if side=="limit" else o[dim]+pull
		await drag(view.global_position+edge,view.global_position+edge+drag_by)
		o=map.by_id[id]
		expect(absf(o[dim]-target)<.001 and o.a==32.,side+" edge changes only requested dimension")
		expect((P.center(o)-normal*o[dim]*.5).distance_to(fixed)<.001,side+" opposite edge fixed")
		await key(KEY_Z,true)

func check_exit_reattach(view):
	var P=load("res://editor/plan.gd")
	app.install_plan(P.new(),"",true)
	app.change_floor(1)
	app.select_object(11)
	await key(KEY_T)
	view.scale_m=108.
	view.refresh()
	await wait_frames()
	var passage=app.plan.by_id[11]
	var exit=app.plan.by_id[8]
	var from=view.global_position+view.handles(passage).begin
	var end=P.anchor(passage,-1)+Vector2(0,32)
	var target=view.global_position+view.screen(end,view.plane()+.09)
	await drag(from,target)
	end=P.anchor(app.plan.by_id[11],-1)
	expect(app.plan.by_id[11].l<64. and app.plan.by_id[11].l>62.,"shorten exit 8 approach with handle")
	await key(KEY_M)
	from=view.global_position+view.screen(P.center(exit),view.plane()+2.7)
	target=from+view.screen(end,view.plane())-view.screen(P.anchor(exit,-1),view.plane())
	await drag(from,target)
	exit=app.plan.by_id[8]
	expect(P.anchor(exit,-1).distance_to(end)<.002,"exit foot snaps to edited end")
	expect(app.plan.data.items.filter(func(o):return o.get("owner",0)==8 and o.k=="passage").is_empty(),"no ghost passage after exit drag")
	await key(KEY_Z,true)
	expect(P.anchor(app.plan.by_id[8],-1).distance_to(end)>30.,"undo exit drag")
	await key(KEY_Y,true)
	expect(P.anchor(app.plan.by_id[8],-1).distance_to(end)<.002,"redo exit drag")
	var path="user://stationlab-short-"+str(Time.get_ticks_usec())+".station"
	expect(app.save_map(path) and app.load_map(path) and not app.changed,"reopen shortened approach")
	DirAccess.remove_absolute(path)
	expect(app.plan.data.items.filter(func(o):return o.get("owner",0)==8 and o.k=="passage").is_empty(),"no ghost passage after reopening")

func check_focus(view):
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(2560,1369)
	await wait_frames(4)
	var pos=view.get_global_rect().end-Vector2(72,62)
	var original=app.plan.data.duplicate(true)
	var selection=app.selection.duplicate()
	expect(pos.x>1600 and pos.y>900,"test point beyond game resolution")
	motion(pos)
	mouse(pos,true,1,false,true)
	motion(pos-Vector2(60,45),1)
	expect(view.drag=="box" and view.triggered,"marquee at far corner of maximized editor")
	app.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	mouse(pos,false)
	app.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	root.focus_entered.emit()
	await wait_frames()
	expect(view.drag=="" and app.selection==selection and app.plan.data==original,"switch cancels unfinished drag without changing selection or data")
	var focus=view.focus
	mouse(pos,true,MOUSE_BUTTON_MIDDLE)
	motion(pos-Vector2(50,45),MOUSE_BUTTON_MASK_MIDDLE)
	mouse(pos-Vector2(50,45),false,MOUSE_BUTTON_MIDDLE)
	expect(view.focus!=focus and not app.pointer.captured,"pan beyond game bounds after switching back")
	await key(KEY_F5)
	expect(app.playing and app.pointer.captured,"F5 after switching starts mouse look")
	app.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not app.pointer.captured,"preview releases cursor on focus loss")
	mouse(pos,true)
	mouse(pos,false)
	app.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	for button in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_RIGHT]:
		mouse(pos,true,button)
		mouse(pos,false,button)
	expect(not app.pointer.captured,"background clicks, scrolling and right clicks do not lock cursor")
	await click(pos)
	expect(app.pointer.captured,"left click resumes preview")
	await key(KEY_ESCAPE)
	expect(not app.playing and not app.pointer.captured and app.plan.data==original,"Esc restores editor pointer without changing map")

func test():
	app=load("res://editor/editor.tscn").instantiate()
	root.add_child(app)
	await wait_frames(6)
	# Test edits must never replace the user's live recovery file.
	app.autosave.timeout.disconnect(app._backup)
	app.autosave.stop()
	var view=app.overlay
	var orig=app.plan.data.duplicate(true)
	expect(app.catalog.item_count==97,"original visible, list populated")
	expect(app.drag_mode=="pan" and app.edit_mode=="resize","default is pan + resize")
	expect(app.flat_view and app.mode==3 and app.active==1 and app.viewport.disable_3d,"starts on the B1 floor plan without rendering 3D")
	await key(KEY_I)
	await key(KEY_5,true)
	expect(app.selected==5,"keyboard find exit 5")
	await key(KEY_M)
	await check_background_pan(view)
	await key(KEY_V)
	var pan_focus=view.focus
	await click(view.global_position+Vector2(44,48))
	expect(app.selected==-1 and view.focus==pan_focus,"background click clears selection without panning")
	await key(KEY_5,true)
	await key(KEY_R)
	expect(app.plan.by_id[5].a==0. and app.layout.warnings.is_empty(),"rotate with connecting pieces")
	await key(KEY_Z,true)
	expect(app.plan.data==orig and not app.changed,"undo exit rotation and restore clean status")
	await tap(app.actions.redo)
	expect(app.plan.by_id[5].a==0.,"redo")
	await tap(app.views[1])
	expect(app.active==1 and app.mode==1,"indoor layer consistency")
	var field=app.settings.w
	await tap(field)
	field.text="5.35"
	await key(KEY_ENTER)
	expect(is_equal_approx(app.plan.by_id[5].w,5.35),"inspector input")
	var path="user://station-test-"+str(Time.get_ticks_usec())+".station"
	expect(app.save_map(path),"save edited map")
	await tap(app.actions.delete)
	expect(not app.plan.by_id.has(5),"delete")
	app.load_map(path)
	await wait_frames()
	DirAccess.remove_absolute(path)
	expect(is_equal_approx(app.plan.by_id[5].w,5.35) and app.plan.by_id[5].a==0.,"reload")
	await tap(app.actions.new)
	await wait_frames()
	expect(app.plan.data.items.is_empty(),"new map")
	await tap(app.actions.top)
	await tap(app.tools.hall)
	var c=view.get_global_rect().get_center()
	await drag(c-Vector2(100,90),c+Vector2(90,90))
	expect(app.plan.data.items.size()==1 and app.plan.data.items[0].k=="hall","draw new hall")
	var id=app.selected
	var o=app.plan.by_id[id]
	var l=o.l
	var handle=view.global_position+view.handles(o).end
	await drag(handle,handle+Vector2(-54,0))
	print("handle ",handle," before ",l," after ",app.plan.by_id[id].l)
	expect(app.plan.by_id[id].l>l+1.,"length handle")
	var old=app.plan.by_id[id].x
	await drag(c,c+Vector2(0,32))
	expect(app.plan.by_id[id].x>old,"drag-move")
	await key(KEY_M)
	await key(KEY_1)
	var grip=view.handles(app.plan.by_id[id]).axis_z+view.global_position
	var old_corner=Vector2(app.plan.by_id[id].x,app.plan.by_id[id].z)
	await drag(grip,grip+Vector2(32,22))
	expect(app.plan.by_id[id].x==old_corner.x and app.plan.by_id[id].z!=old_corner.y,"move along one axis")
	await check_background_pan(view)
	await key(KEY_V)
	await key(KEY_D,true)
	expect(app.plan.data.items.size()==2,"duplicate")
	await key(KEY_DELETE)
	expect(app.plan.data.items.size()==1,"delete via key")
	await tap(app.actions.addfloor)
	expect(app.dialog!=null,"add-floor dialog")
	app.dialog.confirmed.emit()
	await wait_frames(4)
	expect(app.plan.data.levels.size()==4 and app.active==3,"create floor")
	app.change_floor(0)
	await wait_frames(3)
	await tap(app.tools.platform)
	await drag(c-Vector2(200,0),c+Vector2(200,0))
	expect(app.plan.data.items[-1].k=="platform" and app.plan.data.items[-1].level==0,"platform placement")
	await key(KEY_F5)
	expect(app.playing and app.player.anchor.is_finite(),"start playable preview")
	await key(KEY_ESCAPE)
	expect(not app.playing and app.plan.data.items.size()==2,"return to editing")
	app.autosave.stop()
	app.install_plan(load("res://editor/plan.gd").new(),"",true)
	await key(KEY_I)
	await wait_frames()
	app.find.text="5번 출구"
	app.refresh_list()
	expect(app.catalog.item_count==1,"text filter")
	await wait_frames(3)
	var hit=app.catalog.global_position+Vector2(50,14)
	print("list ",app.catalog.get_global_rect()," hit ",hit," item ",app.catalog.get_item_rect(0))
	await click(hit)
	print("selected ",app.selected," hover ",root.gui_get_hovered_control())
	expect(app.selected==5,"select filtered item")
	await click(hit,true)
	expect(view.scale_m<35.,"double click focus")
	var before=view.scale_m
	mouse(c,true,MOUSE_BUTTON_WHEEL_UP)
	mouse(c,false,MOUSE_BUTTON_WHEEL_UP)
	expect(view.scale_m<before,"cursor zoom")
	var yaw=view.yaw
	mouse(c,true,MOUSE_BUTTON_RIGHT)
	motion(c+Vector2(30,0),2)
	mouse(c+Vector2(30,0),false,MOUSE_BUTTON_RIGHT)
	expect(view.yaw!=yaw,"orbit")
	app.find.clear()
	await tap(app.views[2])
	app.select_object(5)
	await key(KEY_R)
	expect(app.active==2 and app.mode==2,"street exit keeps working layer")
	await key(KEY_Z,true)
	app.change_floor(1)
	await wait_frames(3)
	app.select_object(11,true)
	await key(KEY_T)
	await key(KEY_3)
	await key(KEY_B)
	var piece=app.plan.by_id[11]
	var next=app.plan.data.items[-1]
	expect(next.k=="passage" and absf(piece.l-next.l)<.01,"split passage")
	var middle=view.global_position+view.handles(piece).end
	await drag(middle,middle+Vector2(0,49))
	var plan=load("res://editor/plan.gd")
	var corner=plan.anchor(piece,1.)
	expect(plan.anchor(next,-1.).distance_to(corner)<.002 and absf(piece.a-next.a)>2.,"linked bend")
	var g=load("res://editor/layout.gd").new(app.plan,true)
	var point=plan.center(piece)
	var end=plan.center(next)
	var eye=Vector3(point.x,7.02,point.y)
	for dest in [corner,end]:
		var target=Vector3(dest.x,7.02,dest.y)
		eye=g.move(eye,target-eye)
		expect(eye.distance_to(target)<.015,"walk through bend")
	app.autosave.stop()
	await key(KEY_Z,true)
	await key(KEY_Z,true)
	expect(app.plan.data.items.size()==97,"undo split with bend")
	app.autosave.stop()
	app.perform("new")
	await wait_frames()
	for k in app.plan.TYPES:
		app.change_floor(0 if k not in ["road","walk"] else 2)
		await wait_frames()
		app.set_tool(k)
		await wait_frames()
		motion(c+Vector2(14,0))
		await drag(c-Vector2(68,0),c+Vector2(68,0))
		expect(app.selected>0 and app.plan.by_id[app.selected].k==k,"place "+k)
		app.autosave.stop()
	await check_group(view)
	await check_resize(view)
	await check_modes(view)
	await check_clipboard(view)
	await check_exit_reattach(view)
	if DisplayServer.get_name()=="headless": await check_focus(view)
	expect(app.model.signs.is_empty() and not app.model.has_node("ExitDirections"),"no play signs left in lightweight editor")
	print("INPUT CHECKS ",total," failures ",errors)
	quit(1 if errors else 0)
