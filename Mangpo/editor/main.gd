extends "res://editor/desk.gd"
const Connections=preload("res://editor/connections.gd")
const Motion=preload("res://station/locomotion.gd")
const Prefs=preload("res://station/movement_settings.gd")
const Body=preload("res://station/runner_body.gd")
const Steps=preload("res://station/footsteps.gd")
const BACKUP="user://stationlab/recovery.station"
var playing=false
var pointer=preload("res://station/play_pointer.gd").new()
var muted=false
var yaw=0.
var pitch=-.08
var player
var runner
var steps_audio
var history=[]
var future=[]
var rev=0
var seq=0
var saved=0
var dialog
var restore_panels=true
var plan_pose={}
var help_strip:Label
var autosave:Timer

var idle_saving=false
var move_set=Prefs.new("user://movement.cfg",true)


func _ready():
	add_child(pointer)
	Engine.max_fps=75
	idle_saving=not OS.has_feature("editor") and OS.get_cmdline_user_args().is_empty()
	OS.low_processor_usage_mode=idle_saving
	get_tree().auto_accept_quit=false
	get_window().files_dropped.connect(_on_drop)
	get_window().min_size=Vector2i(1070,640)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://stationlab"))
	desk()
	help_strip=label(overlay,"",14,Color.WHITE)
	help_strip.add_theme_stylebox_override("normal",S.box(Color("172c3ece"),13,7,Color.TRANSPARENT,3))
	help_strip.position=Vector2(16,16)
	help_strip.hide()
	autosave=Timer.new()
	add_child(autosave)
	autosave.one_shot=true
	autosave.timeout.connect(_backup)
	rebuild()
	await get_tree().process_frame
	await get_tree().process_frame
	initialized=true
	overlay.reset_view(true)
	refresh_buttons()
	update_status()
	for arg in OS.get_cmdline_user_args():
		if arg.ends_with(".station") and not arg.begins_with("--"): load_map(arg)
		if arg=="--play": begin_play()
		if arg.begins_with("--review=") and (OS.has_feature("editor") or arg.ends_with(".png")): review(arg.trim_prefix("--review="))

func _on_drop(files:PackedStringArray):
	if playing or dialog or not initialized: return
	for path in files:
		if path.get_extension().to_lower()!="station": continue
		if changed: confirm("현재 맵의 변경 사항을 버리고 다른 맵을 열까요?",load_map.bind(path))
		else: load_map(path)
		return
	hint(".station 맵 파일을 끌어 놓으세요.")

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and initialized:
		if playing: end_play()
		if not dialog: command("quit")
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and initialized and not playing:
		overlay.cancel()

func rebuild(recompute:=true):
	if playing: return
	overlay.cancel()
	if recompute or (not flat_view and layout.drawing_only):
		plan.index()
		layout=L.new(plan,false,flat_view)
	active=clampi(active,0,plan.data.levels.size()-1)
	if flat_view: mode=3
	viewport.get_parent().visible=not flat_view
	viewport.disable_3d=flat_view
	overlay.floor_plan.visible=flat_view
	model.build(layout,false,mode,active,exploded,flat_view)
	if flat_view: overlay.floor_plan.prepare()
	var hidden={}
	for id in selection.keys():
		if not plan.by_id.has(id): selection.erase(id)
		elif not model.allowed(plan.by_id[id]): hidden[id]=true
	for id in Ops.expanded(plan,hidden): selection.erase(id)
	refresh_levels()
	refresh_props()
	refresh_list()
	refresh_buttons()
	actions.undo.disabled=history.is_empty()
	actions.redo.disabled=future.is_empty()
	redraw()
	update_status()

func redraw():
	if initialized and not playing: overlay.refresh()

func update_status():
	if playing: return
	var p=overlay.status_pos
	coords.text="%s    X %.2f    Z %.2f m"%[plan.data.levels[active].name,p.x,p.y]
	if hint_time>Time.get_ticks_msec():
		footer.text=hint_message
	elif tool in P.TYPES:
		footer.text=P.TYPES[tool][0]+"    클릭 또는 드래그  ·  Ctrl 45° 고정  ·  Shift 맞춤 해제  ·  Esc 종료"
	elif tool=="spawn": footer.text="시작할 바닥을 클릭하세요.  Esc 취소"
	else:
		var background="빈 곳 드래그로 화면 이동" if drag_mode=="pan" else "빈 곳 드래그로 다중 선택"
		var action="오른쪽 드래그로 시점 회전  ·  F1 조작 안내"
		if selected>=0:
			var name_text=plan.by_id[selected].n if selection.size()==1 else "%d개 선택"%selection.size()
			match edit_mode:
				"move": action="시설을 끌어 이동  ·  화살표로 축 이동"
				"turn": action="원을 끌어 회전  ·  Ctrl 45° 단위  ·  Shift 자유 회전"
				"resize": action="변을 끌어 크기 조절  ·  Shift 방향 고정" if selection.size()==1 else "함께 이동  드래그 / 방향키  ·  크기 조절은 한 개씩"
			action=name_text+"    "+action
		footer.text=action+"    ·    "+background

func hint(msg:String):
	hint_message=msg
	hint_time=Time.get_ticks_msec()+3500
	update_status()

func snapshot():
	return [plan.data.duplicate(true),selection.duplicate(),active,rev]

func remember():
	history.append(snapshot())
	if history.size()>80: history.pop_front()
	future.clear()
	seq+=1
	rev=seq
	changed=true
	autosave.start(1.6)

func replay(from:Array,to:Array):
	if from.is_empty(): return
	to.append(snapshot())
	var s=from.pop_back()
	plan.data=s[0]
	plan.index()
	selection=s[1]
	active=s[2]
	rev=s[3]
	changed=rev!=saved
	working_dy=plan.by_id[selected].dy if selection.size()==1 and plan.by_id.has(selected) else 0.
	tool=""
	autosave.start(1.6)
	for id in selection:
		if plan.by_id.has(id) and not model.allowed(plan.by_id[id]):
			if flat_view and plan.by_id[id].level==active: continue
			if flat_view: switch_projection(false)
			mode=0
			break
	rebuild()

func switch_projection(flat:bool):
	if flat==flat_view: return
	if flat_view: plan_pose={"level":active,"focus":overlay.focus,"yaw":overlay.yaw,"scale":overlay.scale_m}
	flat_view=flat
	overlay.yaw=PI*.5 if flat else 1.24
	overlay.elevation=PI*.5 if flat else .58
	overlay.focus.y=plan.data.levels[active].y+working_dy
	mode=3

func set_view(flat:bool):
	var same=flat_view==flat
	if flat and selected>=0 and not (plan.by_id[selected].k in P.LINKS and plan.by_id[selected].to==active):
		active=plan.by_id[selected].level
	switch_projection(flat)
	if same:
		overlay.yaw=PI*.5 if flat else 1.24
		overlay.elevation=PI*.5 if flat else .58
		overlay.frame(selected)
	else:
		rebuild(false)
		if flat and plan_pose.get("level",-1)==active:
			overlay.focus=plan_pose.focus
			overlay.scale_m=plan_pose.scale
			overlay.yaw=plan_pose.yaw
			if selected>=0 and not Rect2(Vector2.ZERO,overlay.size).has_point(overlay.screen(P.center(plan.by_id[selected]),0.)):
				overlay.frame(selected)
			else: overlay.refresh()
		elif selected>=0: overlay.frame(selected)
		else: overlay.refresh()
	hint_time=0
	update_status()

func choose_mode(i:int):
	if flat_view and i!=3: switch_projection(false)
	mode=i
	if mode==2 and not plan.data.levels[active].outside:
		for j in plan.data.levels.size():
			if plan.data.levels[j].outside: active=j; break
	if mode in [0,1] and selected>=0 and not plan.outside(plan.by_id[selected]): active=plan.by_id[selected].level
	if mode==1 and plan.data.levels[active].outside:
		for j in plan.data.levels.size():
			if not plan.data.levels[j].outside: active=j
	working_dy=plan.by_id[selected].dy if selected>=0 and plan.by_id[selected].level==active else 0.
	tool=""
	rebuild(false)
	overlay.frame(-1,mode==0)

func change_floor(idx:int):
	active=idx
	working_dy=0.
	selected=-1
	if not flat_view:
		choose_mode(3)
		return
	tool=""
	hint_time=0
	overlay.focus.y=plan.data.levels[active].y
	rebuild(false)

func adjacent_floor(up:bool):
	var levels=plan.data.levels
	var indices=range(levels.size())
	indices.sort_custom(func(a,b):return levels[a].y<levels[b].y)
	var next=indices.find(active)+(1 if up else -1)
	if next>=0 and next<indices.size(): change_floor(indices[next])

func select_object(id:int,zoom:=false):
	var ids={}
	if plan.by_id.has(id): ids[id]=true
	select_objects(ids,zoom)

func select_objects(ids:Dictionary,zoom:=false):
	if playing: return
	selection=Ops.expanded(plan,ids)
	var id=selected
	tool=""
	hint_time=0
	if selection.size()==1:
		var o=plan.by_id[id]
		if not ((mode==2 and o.k=="exit") or (mode==3 and o.k in P.LINKS and active==o.to)):
			active=o.level
			working_dy=o.dy
		if not model.allowed(o):
			mode=3
			rebuild(false)
			zoom=true
	else:
		working_dy=0.
		for member in selection:
			if not model.allowed(plan.by_id[member]):
				var level=plan.by_id[id].level
				var shared=true
				for item in selection:
					var o=plan.by_id[item]
					if o.level!=level and o.to!=level: shared=false
				if shared:
					active=level
					mode=3
				else:
					switch_projection(false)
					mode=0
				rebuild(false)
				zoom=true
				break
	refresh_buttons()
	refresh_props()
	refresh_levels()
	refresh_list()
	scroll.scroll_vertical=0
	update_status()
	if zoom: overlay.frame(id)
	else: redraw()

func set_tool(k:String):
	overlay.cancel()
	hint_time=0
	if k in DRAG_MODES: drag_mode=k
	if k in EDIT_MODES: edit_mode=k
	tool=k if k in P.TYPES or k=="spawn" else ""
	if k in P.TYPES:
		selected=-1
		var was=active
		if k in P.STREET and not plan.data.levels[active].outside:
			for j in plan.data.levels.size():
				if plan.data.levels[j].outside: active=j; break
		if not k in P.STREET+P.SOLID and plan.data.levels[active].outside:
			for j in plan.data.levels.size():
				if not plan.data.levels[j].outside: active=j
		if was!=active:
			working_dy=0.
			mode=3
			rebuild(false)
			overlay.frame(-1)
		elif mode in [0,1] and exploded:
			var offset=model.lift(active)
			mode=3
			rebuild(false)
			overlay.focus.y-=offset
			if overlay.scale_m>190.: overlay.frame(-1)
		if k=="exit" and plan.nearest_higher(active,true)<0: hint("지상보다 낮은 출발 층을 선택하세요.")
	refresh_props()
	refresh_buttons()
	refresh_list()
	update_status()
	redraw()

func stamp(k:String,pos:Vector2,silent:=false):
	var target=-1
	if k in P.LINKS:
		target=plan.nearest_higher(active,k=="exit")
		if target<0:
			if not silent: hint("연결할 위층을 추가하거나 더 낮은 층을 선택하세요.")
			return {}
	var spec=P.TYPES[k]
	var obj={"k":k,"id":-1,"level":active,"x":pos.x,"z":pos.y,"w":spec[1],"l":spec[2],"h":spec[3],"a":0.,"dy":working_dy,"dh":0.,"to":target}
	return obj

func sizing(o):
	o.w=clampf(o.w,{"gate":1.05,"stairs":1.,"escalator":1.15,"exit":1.3,"train":1.8,"wall":.05,"pillar":.1}.get(o.k,.5),3000.)
	o.l=clampf(o.l,{"train":4.,"gate":.6,"pillar":.1,"wall":.05}.get(o.k,.5),3000.)
	o.a=fposmod(o.a,360.)
	o.h=clampf(o.h,0.,500.)
	if o.k in P.SOLID: o.h=maxf(.08,o.h)
	if o.get("mixed",false) and o.w<3.5: o.mixed=false

func move_selection(delta:Vector2):
	if selection.is_empty() or delta.is_zero_approx(): return
	remember()
	if selection.size()==1:
		var o=plan.by_id[selected]
		var old=o.duplicate()
		Connections.detach(plan,o)
		P.shift(o,P.center(o)+delta)
		Connections.link(plan,o,old)
	else:
		Connections.transform_group(plan,selection,delta)
	rebuild()

func turn_selection(degrees:float):
	if selection.is_empty() or is_zero_approx(degrees): return
	if selection.size()==1:
		edit_prop("a",fposmod(plan.by_id[selected].a+degrees,360.))
		return
	var center=overlay.turn_origin()
	remember()
	Connections.transform_group(plan,selection,Vector2.ZERO,degrees,Vector2(center.x,center.z))
	rebuild()

func commit_shape(o,create:bool):
	sizing(o)
	if not create and o==plan.by_id.get(o.id): return
	remember()
	if create:
		var obj=plan.add(o.k,o.level,P.center(o),o.a,o.w,o.l,"",o.dy,o.to)
		if o.k=="exit":
			var used={}
			for item in plan.data.items: used[int(item.get("num",0))]=true
			var num=1
			while used.has(num): num+=1
			obj.num=num
			obj.n=str(num)+"번 출구"
		selected=obj.id
		tool=""
	else:
		var old=plan.by_id[o.id].duplicate()
		if o.k=="passage" and overlay.grab in ["begin","end"] and not Input.is_key_pressed(KEY_ALT):
			Connections.bend(plan,old,o,1. if overlay.grab=="end" else -1.)
		Connections.detach(plan,o)
		plan.by_id[o.id].erase("owner")
		plan.by_id[o.id].merge(o,true)
		Connections.link(plan,plan.by_id[o.id],old)
		selected=o.id
	rebuild()

func edit_prop(key,value):
	if playing or not initialized: return
	if key=="active": change_floor(value); return
	var o=plan.by_id.get(selected)
	if key in ["n","title"]:
		value=value.strip_edges()
		if value.is_empty(): refresh_props.call_deferred(); return
	elif value is String:
		if not value.is_valid_float() or not is_finite(value.to_float()) or absf(value.to_float())>100000:
			hint("유효한 숫자를 입력하세요.")
			refresh_props.call_deferred()
			return
		value=value.to_float()
	if key=="offset":
		working_dy=clampf(value,-100.,100.)
		redraw()
		refresh_props.call_deferred()
		return
	if key=="title":
		if value==plan.data.title: return
		remember()
		plan.data.title=value
	elif o!=null and o.has(key):
		if selection.size()>1: return
		if o[key]==value: return
		remember()
		var old=o.duplicate()
		Connections.detach(plan,o)
		var base=P.anchor(o,-1)
		o[key]=value
		sizing(o)
		if key in ["l","a"] and o.k in P.LINKS:
			P.shift(o,base+P.axis(o)*o.l*.5)
		if mode==2 and o.k=="exit":
			active=o.to
			working_dy=o.dh
		elif mode==3 and o.k in P.LINKS and active==o.to and key!="level":
			working_dy=o.dh
		else:
			active=o.level
			working_dy=o.dy
			if key=="level": mode=3
		if key in ["w","l","x","z","a","dy","dh","level","to"]: Connections.link(plan,o,old)
	else: return
	rebuild.call_deferred()

func paste_items(clip:Dictionary,point:Vector2):
	# Paste single-floor geometry on the active sheet. Keep vertical links and
	# assemblies spanning levels on their original floors.
	var target_level=-1
	if flat_view and not clip.is_empty() and clip.items.all(func(o): return o.level==clip.level and o.k not in P.LINKS):
		target_level=active
	var problem=Ops.paste_error(plan,clip,target_level)
	if problem!="": hint(problem); return
	var level=target_level if target_level>=0 else clip.level
	var delta=clip.right*(clip.span+step)
	if point.is_finite() and Rect2(Vector2.ZERO,overlay.size).has_point(point):
		var height=plan.data.levels[level].y+clip.dy+model.lift(level)
		var target=overlay.intersect(point,height)
		if snap_on: target=target.snapped(Vector2.ONE*step)
		if target.distance_to(clip.center)>step or level!=clip.level: delta=target-clip.center
	remember()
	var ids=Ops.paste(plan,clip,delta,target_level)
	tool=""
	selected=-1
	rebuild()
	select_objects(ids)
	var pos=overlay.screen(clip.center+delta,plan.data.levels[level].y+clip.dy+model.lift(level))
	if not Rect2(Vector2.ZERO,overlay.size).has_point(pos): overlay.frame(selected)
	hint("시설 %d개를 붙여넣었습니다.  Ctrl+Z로 한 번에 되돌릴 수 있습니다."%ids.size())

func change_group(join:bool):
	var state=Ops.group_state(plan,selection)
	if join and (selection.size()<2 or state>0):
		hint("새 그룹으로 묶을 시설을 두 개 이상 선택하세요.")
		return
	if not join and state==0:
		hint("해제할 그룹을 선택하세요.")
		return
	remember()
	Ops.set_group(plan,selection,join)
	# Group membership only affects picking. The geometry stays unchanged.
	select_objects(selection)
	actions.undo.disabled=false
	actions.redo.disabled=true
	hint("시설 %d개를 한 그룹으로 묶었습니다."%selection.size() if join else "그룹을 해제했습니다.")

func command(id:String,point:=Vector2.INF):
	if not initialized or dialog: return
	if playing:
		if id=="play": end_play()
		return
	var f=get_viewport().gui_get_focus_owner()
	if f is LineEdit: f.release_focus()
	var o=plan.by_id.get(selected)
	overlay.cancel()
	if selection.size()>1 and id in ["split","autolink"]:
		hint("이 작업은 시설을 한 개만 선택한 뒤 사용할 수 있습니다.")
		return
	match id:
		"pan","select","move","turn","resize": set_tool(id)
		"home": overlay.reset_view()
		"fit","fit2": overlay.frame(selected)
		"top","iso": set_view(id=="top")
		"floor_up","floor_down": adjacent_floor(id=="floor_up")
		"explode","underlay":
			if flat_view:
				underlay=not underlay
			else:
				exploded=not exploded
				rebuild(false)
				overlay.frame(-1,true)
		"snap": snap_on=not snap_on
		"grid": grid=not grid
		"labels": labels_on=not labels_on
		"panel":
			sidebar_left.visible=not sidebar_left.visible
			sidebar_right.visible=sidebar_left.visible
		"split":
			if o and o.k=="passage" and o.l>=2.:
				remember()
				Connections.detach(plan,o)
				var mid=P.center(o)
				var tail=P.anchor(o,1)
				var next=plan.add(o.k,o.level,mid,o.a,o.w,o.l*.5,o.n+" 후반",o.dy)
				P.segment(next,mid,tail)
				P.segment(o,P.anchor(o,-1),mid)
				rebuild()
				hint("크기(3)에서 중간 손잡이를 끌어 경로를 꺾으세요.  Shift로 방향 고정  ·  Alt로 분리")
		"autolink":
			if o and o.k=="exit":
				remember()
				o.auto=not o.get("auto",false)
				if o.auto: Connections.link(plan,o,o)
				else:
					o.erase("dock")
					for child in plan.data.items:
						if child.get("owner",-1)==o.id: child.erase("owner")
				rebuild()
		"rotate":
			turn_selection(90.)
		"copy":
			if o:
				clipboard=Ops.capture(plan,selection)
				hint("시설 %d개 복사   ·   놓을 위치에서 Ctrl+V"%selection.size())
		"paste": paste_items(clipboard,point)
		"duplicate":
			if o: paste_items(Ops.capture(plan,selection),Vector2.INF)
		"group","ungroup": change_group(id=="group")
		"delete":
			if o:
				remember()
				Ops.remove(plan,selection)
				selected=-1
				rebuild()
		"undo": replay(history,future)
		"redo": replay(future,history)
		"play": begin_play(); return
		"place_spawn": set_tool("spawn")
		"help": message("조작 안내","\n".join([
			"빈 곳 왼쪽 드래그     M  화면 이동     V  다중 선택",
			"오른쪽 드래그  시점 회전     휠 드래그  화면 이동     휠 스크롤  확대와 축소",
			"Ctrl+클릭으로 선택을 더하거나 뺍니다. Ctrl+드래그로 바닥 위에서도 선택합니다.",
			"",
			"선택한 시설에서 우클릭하면 편집 메뉴가 열립니다.",
			"Ctrl+C / V  복사 / 포인터 위치에 붙여넣기     Ctrl+D  옆으로 복제",
			"Ctrl+G  그룹화     Ctrl+Shift+G  그룹 해제     방향키  한 칸 이동",
			"1  이동     시설을 끌어 이동합니다. 화살표를 끌면 한 축을 따라갑니다.",
			"2  회전     원을 끌어 각도를 바꿉니다. 계단과 출구는 아래쪽이 고정됩니다.",
			"3  크기     잡은 변만 움직입니다. Shift를 누른 채 끝을 끌면 방향이 유지됩니다.",
			"B  통로 나누기     Ctrl  45° 단위     Shift  스냅 해제     R  90° 회전     F  선택 확대",
			"배치할 때 계단과 출구는 낮은 쪽부터, 대합실은 대각선으로 그립니다.",
			"",
			"T  2D 평면     I  3D 입체     X  아래층 참조 / 층 분리     Page Up / Down  작업 층",
			"Home  전체 맞춤     Tab  패널     Ctrl+1~8  출구 찾기",
			"F5  선택 위치 테스트     Shift+F5  시작점 지정     Esc  복귀 / 취소",
			"WASD  이동     Shift  달리기     Space  점프     N  소리 전환",
			"Ctrl+S  저장     Ctrl+Z / Y  실행 취소 / 다시 실행"]))
		"about": message("StationLab","망포역 K241   /   3D 역 설계 에디터\n망포역 원본은 언제든 파일 메뉴에서 열 수 있습니다.\n층 분리는 편집용 표시입니다. 플레이할 때는 실제 높이로 돌아옵니다.\n플레이 테스트는 편집한 동선과 치수를 확인하는 간략화된 모델입니다.\n기본 이동 설정은 망포역의 movement.cfg에서 읽습니다.")
		"new","template","open","quit","restore":
			if changed: confirm("저장하지 않은 변경 사항을 버릴까요?",func(): perform(id))
			else: perform(id)
		"save","saveas":
			if current_path=="" or id=="saveas": browse(true)
			else: save_map(current_path)
		"addfloor","editfloor": floor_dialog(id=="addfloor")
		"issues": issues()
	refresh_buttons()
	redraw()

func perform(id):
	match id:
		"quit": get_tree().quit()
		"open": browse(false)
		"restore": load_map(BACKUP,true)
		"template","new":
			install_plan(P.new(id=="template"),"",id=="template")

func install_plan(other,path:String,original:=false):
	plan=other
	plan_pose={}
	active=mini(1,plan.data.levels.size()-1)
	selected=-1
	working_dy=0.
	mode=0
	exploded=true
	tool=""
	current_path=path
	changed=false
	autosave.stop()
	rev=0
	saved=0
	seq=0
	history.clear()
	future.clear()
	find.clear()
	rebuild()
	overlay.reset_view(original)

func _backup():
	if changed and current_path!=BACKUP:
		var err=plan.store(BACKUP)
		if err!="": hint("자동 저장 실패 · "+err)

func load_map(path:String,recovery:=false):
	var doc=P.load_file(path)
	if doc is String:
		message("맵 열기",doc if not recovery else "복구할 자동 저장 파일이 없습니다.")
		return false
	var new_plan=P.new(false)
	new_plan.data=doc
	new_plan.index()
	var repaired=Connections.repair_docks(new_plan)
	install_plan(new_plan,"" if recovery else path)
	if recovery or repaired>0:
		changed=true
		saved=-1
		refresh_buttons()
	hint("이전 출구 연결 %d곳을 정리했습니다. 저장하면 파일에 반영됩니다."%repaired if repaired else "맵을 열었습니다.")
	return true

func save_map(path:String):
	if path.get_extension().to_lower()!="station": path+=".station"
	var err=plan.store(path)
	if err!="": message("저장 오류",err); return false
	changed=false
	current_path=path
	saved=rev
	autosave.stop()
	refresh_buttons()
	hint("저장 완료   "+path.get_file()+"    ·    게임에서 Ctrl+O로 열기 / Ctrl+R로 다시 불러오기")
	return true

func dispose(d):
	d.hide()
	if dialog==d: dialog=null
	d.queue_free()

func browse(write:bool):
	var d=FileDialog.new()
	dialog=d
	d.access=FileDialog.ACCESS_FILESYSTEM
	d.file_mode=FileDialog.FILE_MODE_SAVE_FILE if write else FileDialog.FILE_MODE_OPEN_FILE
	d.use_native_dialog=true
	d.title="다른 이름으로 저장" if write else "맵 열기"
	d.add_filter("*.station","StationLab 맵")
	add_child(d)
	d.current_dir=current_path.get_base_dir() if current_path!="" else OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if write: d.current_file=plan.data.title.validate_filename()+".station"
	d.file_selected.connect(func(p):
		dispose(d)
		if write: save_map(p)
		else: load_map(p))
	d.canceled.connect(dispose.bind(d))
	d.popup_centered_ratio(.65)

func popup(title:String,action:Callable=Callable()):
	var d=ConfirmationDialog.new() if action.is_valid() else AcceptDialog.new()
	dialog=d
	d.title=title
	d.ok_button_text="확인"
	if action.is_valid(): d.cancel_button_text="취소"
	add_child(d)
	d.canceled.connect(dispose.bind(d))
	d.confirmed.connect(func():
		dispose(d)
		if action.is_valid(): action.call_deferred())
	return d

func confirm(text:String,action):
	var d=popup("변경 사항 확인",action)
	d.dialog_text=text
	d.ok_button_text="변경 버리기"
	d.popup_centered(Vector2i(410,125))

func message(title,text):
	var d=popup(title)
	d.dialog_text=text
	d.popup_centered()

func floor_dialog(create:bool):
	var name_edit=LineEdit.new()
	var height_edit=LineEdit.new()
	var category=OptionButton.new()
	var box_data={}
	var d=popup("층 추가" if create else "층 설정",func(): apply_floor(create,box_data))
	var panel_box=col(d,8)
	label(panel_box,"층 이름")
	panel_box.add_child(name_edit)
	label(panel_box,"기준 높이 (m)")
	panel_box.add_child(height_edit)
	category.add_item("역 내부")
	category.add_item("외부")
	panel_box.add_child(category)
	var lev=plan.data.levels[active]
	name_edit.text="새 층" if create else lev.name
	name_edit.max_length=26
	height_edit.text=str(plan.data.levels.map(func(item): return item.y).max()+5.4 if create else lev.y)
	category.select(0 if create or not lev.outside else 1)
	var sync=func():
		box_data.name=name_edit.text.strip_edges()
		box_data.y=height_edit.text
		box_data.outside=category.selected==1
		d.get_ok_button().disabled=box_data.name.is_empty() or not box_data.y.is_valid_float() or absf(box_data.y.to_float())>5000
	sync.call()
	name_edit.text_changed.connect(func(_s): sync.call())
	height_edit.text_changed.connect(func(_s): sync.call())
	category.item_selected.connect(func(_i): sync.call())
	if not create:
		var remove=button(panel_box,"","빈 층 삭제","delete","",false)
		remove.disabled=plan.data.levels.size()<2 or plan.data.items.any(func(o):return o.level==active or o.to==active)
		remove.pressed.connect(func():
			dispose(d)
			remember()
			plan.data.levels.remove_at(active)
			for o in plan.data.items:
				if o.level>active: o.level-=1
				if o.to>active: o.to-=1
			change_floor(0)
			rebuild())
	d.popup_centered(Vector2i(340,285))

func apply_floor(create,values):
	if create and plan.data.levels.size()>=64: hint("최대 64개 층을 지원합니다."); return
	remember()
	values.y=values.y.to_float()
	if create:
		plan.data.levels.append(values)
		active=plan.data.levels.size()-1
	else: plan.data.levels[active]=values
	selected=-1
	mode=3
	working_dy=0.
	rebuild()
	overlay.frame(-1)

func issues():
	if layout.warnings.is_empty():
		message("연결 검사","계단·에스컬레이터·출구 %d곳의 양 끝에서 바닥을 찾았습니다.\n경로 중간의 장애물과 통과 폭은 플레이로 확인하세요."%layout.links.size())
		return
	var d=popup("연결 검사 · 더블클릭으로 이동")
	var list=ItemList.new()
	d.add_child(list)
	for issue in layout.warnings:
		list.add_item(plan.by_id[issue[0]].n+"    "+issue[1])
	list.item_activated.connect(func(i):
		dispose(d)
		select_object(layout.warnings[i][0],true))
	d.popup_centered(Vector2i(500,330))

func begin_play(id:=-1,point=null):
	if id<0: id=selected
	var live=L.new(plan,true)
	var pose=live.start_pose(id,point,-1 if mode in [0,1] else active)
	var eye=pose.eye
	if not eye.is_finite(): hint("먼저 대합실이나 통로 등 걸을 바닥을 배치하세요."); return
	playing=true
	OS.low_processor_usage_mode=false
	overlay.cancel()
	layout=live
	yaw=pose.yaw
	pitch=-.09
	player=Motion.new(eye,move_set)
	layout.avatar=player
	runner=Body.new()
	viewport.add_child(runner)
	steps_audio=Steps.new()
	add_child(steps_audio)
	player.footfall.connect(_step)
	player.takeoff.connect(_jump)
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.near=.025
	camera.far=950.
	camera.fov=68.
	camera.position=eye
	camera.rotation=Vector3(pitch,yaw,0)
	restore_panels=sidebar_left.visible
	for item in [sidebar_left,sidebar_right,major,detail,status.get_parent(),views[0].get_parent().get_parent()]: item.hide()
	viewport.transparent_bg=false
	overlay.floor_plan.hide()
	viewport.get_parent().show()
	viewport.disable_3d=false
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	model.build(live,true,0,active,false)
	help_strip.text="플레이 테스트    |    WASD 이동    Shift 달리기    Space 점프    N 소리    Esc 편집기로"
	help_strip.show()
	overlay.grid_back.queue_redraw()
	overlay.queue_redraw()
	pointer.start_play()

func _step(pos,left,speed,impact):
	if not muted: steps_audio.step(pos,left,speed,impact,player.running_input)
func _jump(speed):
	if not muted: steps_audio.takeoff(speed)

func end_play():
	pointer.set_captured(false)
	playing=false
	OS.low_processor_usage_mode=idle_saving
	layout.avatar=null
	player=null
	runner.free()
	steps_audio.free()
	for item in [major,detail,status.get_parent(),views[0].get_parent().get_parent()]: item.show()
	sidebar_left.visible=restore_panels
	sidebar_right.visible=restore_panels
	viewport.transparent_bg=true
	help_strip.hide()
	tool=""
	rebuild()
	redraw.call_deferred()

func _process(dt):
	if not initialized: return
	if not playing:
		if hint_time>0 and Time.get_ticks_msec()>hint_time:
			hint_time=0
			update_status()
		return
	var axis=Vector3.ZERO
	if pointer.captured:
		axis.x=int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
		axis.z=int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	player.advance(layout,dt,axis,yaw,Input.is_key_pressed(KEY_SHIFT))
	player.height=minf(player.height,layout.jump_room(player.anchor))
	runner.pose(player.pose(yaw,pitch),layout,dt)
	camera.position=player.camera_position(yaw,false)
	camera.rotation=player.camera_rotation(yaw,pitch,false)
	camera.fov=68.+move_set.values.fov*player.sprint

func _input(e):
	if not initialized or dialog: return
	if playing:
		if e is InputEventMouseMotion and pointer.captured:
			yaw-=e.relative.x*.0022*move_set.values.sensitivity*.01
			pitch=clampf(pitch-e.relative.y*.0022*move_set.values.sensitivity*.01,-1.54,1.54)
		elif e is InputEventMouseButton: pointer.play_button(e)
		if e is InputEventKey and e.pressed and not e.echo:
			match e.keycode:
				KEY_ESCAPE,KEY_F5: end_play()
				KEY_SPACE: player.request_jump()
				KEY_N: muted=not muted
		get_viewport().set_input_as_handled()
		return
	if not e is InputEventKey: return
	if e.keycode in [KEY_SHIFT,KEY_CTRL] and overlay.drag=="edit" and not e.echo:
		overlay._preview(overlay.prev_mouse,e.pressed if e.keycode==KEY_SHIFT else e.shift_pressed,e.pressed if e.keycode==KEY_CTRL else e.ctrl_pressed)
	if not e.pressed: return
	if e.keycode==KEY_ESCAPE and not e.echo: pointer.refresh_free_cursor()
	var f=get_viewport().gui_get_focus_owner()
	if f is LineEdit:
		if e.keycode==KEY_ESCAPE:
			if f==find: find.clear()
			else:
				f.text=f.get_meta("original",f.text)
				f.release_focus()
			get_viewport().set_input_as_handled()
		elif not (e.keycode in [KEY_F5,KEY_F1] or (e.ctrl_pressed and e.keycode==KEY_S)): return
	var action=""
	if e.ctrl_pressed:
		if e.keycode>=KEY_1 and e.keycode<=KEY_8:
			for o in plan.data.items:
				if o.k=="exit" and o.get("num",0)==e.keycode-KEY_0: select_object(o.id,true); return
		action={KEY_N:"new",KEY_O:"open",KEY_S:"saveas" if e.shift_pressed else "save",KEY_Z:"redo" if e.shift_pressed else "undo",KEY_Y:"redo",KEY_D:"duplicate",KEY_C:"copy",KEY_V:"paste",KEY_G:"ungroup" if e.shift_pressed else "group"}.get(e.keycode,"")
	else:
		action={KEY_F1:"help",KEY_F5:"place_spawn" if e.shift_pressed else "play",KEY_V:"select",KEY_B:"split",KEY_M:"pan",KEY_1:"move",KEY_2:"turn",KEY_3:"resize",KEY_R:"rotate",KEY_DELETE:"delete",KEY_HOME:"home",KEY_F:"fit",KEY_T:"top",KEY_I:"iso",KEY_G:"grid",KEY_L:"labels",KEY_X:"explode",KEY_TAB:"panel"}.get(e.keycode,"")
		if e.keycode==KEY_ESCAPE:
			overlay.cancel()
			set_tool("")
			select_object(-1)
			get_viewport().set_input_as_handled()
			return
		if e.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
			action="floor_up" if e.keycode==KEY_PAGEUP else "floor_down"
		if selected>=0 and e.keycode in [KEY_RIGHT,KEY_DOWN,KEY_UP,KEY_LEFT]:
			var d={KEY_RIGHT:Vector2.RIGHT,KEY_LEFT:Vector2.LEFT,KEY_DOWN:Vector2.DOWN,KEY_UP:Vector2.UP}[e.keycode]
			move_selection(d.rotated(-overlay.yaw)*(step if not e.shift_pressed else .1))
			get_viewport().set_input_as_handled()
			return
	if action!="":
		get_viewport().set_input_as_handled()
		if not e.echo: command(action,overlay.get_local_mouse_position() if action=="paste" else Vector2.INF)

func review(path):
	if path.ends_with("test") and OS.has_feature("editor"):
		var tests=load("res://tools/editor_review.gd").new()
		await tests.run(self,path.get_base_dir())
		get_tree().quit()
		return
	pointer.set_captured(false)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
