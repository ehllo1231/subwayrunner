extends Control
const S=preload("res://editor/style.gd")
const P=preload("res://editor/plan.gd")
const L=preload("res://editor/layout.gd")
const Model=preload("res://editor/model.gd")
const Drawing=preload("res://editor/canvas.gd")
const Ops=preload("res://editor/selection_ops.gd")
const City=preload("res://editor/city.gd")
const Samples=preload("res://editor/samples.gd")
var city
var station_id=-1
var station_picker:OptionButton
var pending_station:Dictionary={}
var tool_groups={}
var city_tools
var layer_title
var plan=P.new()
var clipboard:Dictionary={}
var context_menu:PopupMenu
var context_point=Vector2.INF
var layout
var active=1
var selection:Dictionary={}
# Single-item tools use the first ID. Assigning an ID starts a new selection.
var selected:int:
	get: return -1 if selection.is_empty() else selection.keys()[0]
	set(id):
		selection={}
		if id>=0: selection[id]=true
var current_path=""
var changed=false
const DRAG_MODES=["pan","select"]
const EDIT_MODES=["move","turn","resize"]
const EDIT_ACTIONS=[
	["copy","복사",KEY_MASK_CTRL|KEY_C],["paste","붙여넣기",KEY_MASK_CTRL|KEY_V],
	["duplicate","복제",KEY_MASK_CTRL|KEY_D],[],
	["group","그룹화",KEY_MASK_CTRL|KEY_G],["ungroup","그룹 해제",KEY_MASK_CTRL|KEY_MASK_SHIFT|KEY_G],[],
	["rotate","90° 회전",KEY_R],["delete","삭제",KEY_DELETE]]
var drag_mode="pan"
var edit_mode="resize"
var tool="" # Temporary placement / play start tool. Leave the two choices intact.
var mode_labels=[]
var flat_view=true
var underlay=false
var floor_tabs:HBoxContainer
var mode=3
var exploded=true
var labels_on=true
var snap_on=true
var grid=true
var step=.5
var bold=S.font(true)
var regular=S.font()
var actions={}
var tools={}
var views=[]
var chrome:VBoxContainer
var viewbox:Control
var viewport:SubViewport
var camera:Camera3D
var model=Model.new()
var overlay
var mini
var location_box
var docname:Label
var footer:Label
var coords:Label
var count_label:Label
var issue_btn:Button
var layers:VBoxContainer
var inspector:VBoxContainer
var scroll:ScrollContainer
var catalog:ItemList
var find:LineEdit
var settings={}
var sidebar_left:Control
var sidebar_right:Control
var hs:HSplitContainer
var right_split:VSplitContainer
var menu_top:HBoxContainer
var bar:HBoxContainer
var status:HBoxContainer
var major:Control
var detail:Control
var hint_message=""
var hint_time=0
var working_dy=0.
var initialized=false

func command(_id:String,_point:=Vector2.INF): pass
func edit_prop(_key:String,_value): pass
func select_object(_id:int,_focus:=false): pass
func change_floor(_idx:int): pass
func choose_mode(_i:int): pass
func set_tool(_id:String): pass
func redraw(): pass

func on_ground()->bool:
	return city!=null and station_id<0

func document():
	return plan if city==null else city

func is_station()->bool:
	return selection.size()==1 and plan.by_id.has(selected) and plan.by_id[selected].k=="station"

func row(parent,gap:=0):
	var h=HBoxContainer.new()
	parent.add_child(h)
	h.add_theme_constant_override("separation",gap)
	return h

func col(parent,gap:=0):
	var v=VBoxContainer.new()
	parent.add_child(v)
	v.add_theme_constant_override("separation",gap)
	return v

func fill(node,vertical:=false):
	if vertical: node.size_flags_vertical=SIZE_EXPAND_FILL
	else: node.size_flags_horizontal=SIZE_EXPAND_FILL
	return node

func panel(parent,bg:Color,x:=0,y:=0):
	var v=PanelContainer.new()
	parent.add_child(v)
	v.add_theme_stylebox_override("panel",S.box(bg,x,y))
	return v

func line(parent,vertical:=false):
	var h=ColorRect.new()
	parent.add_child(h)
	h.color=S.HAIR
	h.custom_minimum_size=Vector2(1,0) if vertical else Vector2(0,1)
	return h

func space(parent,w:=0,h:=0):
	var n=Control.new()
	parent.add_child(n)
	n.custom_minimum_size=Vector2(w,h)
	return n

func label(parent,t:String,px:=14,color:=S.INK,strong:=false):
	var l=Label.new()
	parent.add_child(l)
	l.text=t
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",px)
	if strong: l.add_theme_font_override("font",bold)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return l

func decorate(b,on:=false,accent:=false):
	var pad=9 if b.text!="" else 7
	for state in ["normal","hover","pressed","disabled"]:
		var bg=Color.TRANSPARENT
		if on: bg=S.FOCUS
		if state=="hover": bg=Color("e0e8ee") if not on else Color("c1e4e8")
		if state=="pressed": bg=Color("bedde4")
		if accent: bg=S.BLUE if state=="normal" else Color("005561")
		var style=S.box(bg,pad,3,Color.TRANSPARENT,2)
		b.add_theme_stylebox_override(state,style)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,Color.WHITE if accent else (S.BLUE if on else S.INK))
	if b.icon and b.has_meta("glyph"):
		b.icon=S.icon(b.get_meta("glyph"),Color.WHITE if accent else (S.BLUE if on else S.NOTE),18)

func button(parent,id:String,title:String,glyph:String,tip:="",flat:=true)->Button:
	var b=Button.new()
	parent.add_child(b)
	b.text=title
	b.focus_mode=FOCUS_NONE
	b.tooltip_text=tip
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.custom_minimum_size.y=30
	if glyph!="":
		b.set_meta("glyph",glyph)
		b.icon=S.icon(glyph)
	if flat: decorate(b)
	if id!="":
		actions[id]=b
		b.pressed.connect(command.bind(id))
	return b

func heading(parent,title:String,glyph:String):
	var h=row(panel(parent,S.SOFT,9,2),7)
	h.custom_minimum_size.y=29
	var icon=TextureRect.new()
	h.add_child(icon)
	icon.stretch_mode=TextureRect.STRETCH_KEEP_CENTERED
	icon.texture=S.icon(glyph,S.NOTE,16)
	label(h,title,14,S.INK,true)
	fill(space(h))
	return h

func menu(title:String,entries:Array):
	var b=MenuButton.new()
	menu_top.add_child(b)
	b.text=title
	b.focus_mode=FOCUS_NONE
	b.switch_on_hover=true
	decorate(b)
	var popup=b.get_popup()
	for entry in entries:
		if entry.is_empty():
			popup.add_separator()
			continue
		var shortcut=entry[2] if entry.size()>2 else ""
		if shortcut is int: shortcut=OS.get_keycode_string(shortcut)
		popup.add_item(entry[1]+("     "+shortcut if shortcut!="" else ""))
		popup.set_item_metadata(-1,entry[0])
	popup.index_pressed.connect(func(i): command(popup.get_item_metadata(i)))
	return popup

func update_edit_menu(popup:PopupMenu):
	var state=Ops.group_state(plan,selection)
	for i in popup.item_count:
		if popup.is_item_separator(i): continue
		var disabled=selection.is_empty()
		match popup.get_item_metadata(i):
			"undo","redo": disabled=actions[popup.get_item_metadata(i)].disabled
			"paste": disabled=clipboard.is_empty()
			"group": disabled=selection.size()<2 or state>0
			"ungroup": disabled=state==0
			"split": disabled=selection.size()!=1 or plan.by_id[selected].k!="passage"
			"addfloor","editfloor": disabled=on_ground()
		popup.set_item_disabled(i,disabled)

func show_context(point:Vector2,over_selection:bool):
	if not over_selection and clipboard.is_empty(): return
	context_point=point
	context_menu.clear()
	for entry in EDIT_ACTIONS:
		if not over_selection and (entry.is_empty() or entry[0]!="paste"): continue
		if entry.is_empty():
			context_menu.add_separator()
			continue
		context_menu.add_item(entry[1],-1,entry[2])
		context_menu.set_item_metadata(-1,entry[0])
	update_edit_menu(context_menu)
	var base=overlay.global_position if context_menu.is_embedded() else overlay.get_screen_position()
	context_menu.reset_size()
	context_menu.popup(Rect2i(Vector2i(base+point),context_menu.size))

func desk():
	theme=S.create_theme()
	get_window().theme=theme
	var bg=ColorRect.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.color=Color("d1d9df")
	chrome=col(self)
	chrome.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	major=panel(chrome,Color("fcfdfe"),11,4)
	menu_top=row(major,2)
	var mark=TextureRect.new()
	menu_top.add_child(mark)
	mark.texture=S.icon("brand",S.BLUE,26)
	mark.stretch_mode=TextureRect.STRETCH_KEEP_CENTERED
	space(menu_top,2)
	label(menu_top,"StationLab",17,Color("184357"),true)
	space(menu_top,13)
	line(menu_top,true)
	space(menu_top,5)
	menu("파일",[["new_city","새 도시"],["new","새 역","Ctrl+N"],["template","망포역 원본 열기"],["open","맵 열기…","Ctrl+O"],[],["place_station","지상에 역 배치…"],["export_station","현재 역만 내보내기…"],[],["save","저장","Ctrl+S"],["saveas","다른 이름으로 저장…","Ctrl+Shift+S"],["restore","자동 저장 복구"],[],["quit","종료"]])
	menu("역 샘플",[["sample_small","소형역     "+Samples.DETAILS[0]],["sample_medium","중형역     "+Samples.DETAILS[1]],["sample_large","대형역     "+Samples.DETAILS[2]]])
	var edit_menu=menu("편집",[["undo","실행 취소","Ctrl+Z"],["redo","다시 실행","Ctrl+Y"],[]]+EDIT_ACTIONS+[[],["split","통로 나누기","B"],["addfloor","층 추가"],["editfloor","층 설정"]])
	edit_menu.about_to_popup.connect(update_edit_menu.bind(edit_menu))
	context_menu=PopupMenu.new()
	add_child(context_menu)
	context_menu.index_pressed.connect(func(i): command(context_menu.get_item_metadata(i),context_point))
	menu("보기",[["home","전체 맞춤","Home"],["fit","선택 항목 보기","F"],["top","2D 평면도","T"],["iso","3D 입체 보기","I"],[],["explode","아래층 참조 / 층 분리","X"],["labels","출구 번호와 층 표기","L"],["grid","격자 전환","G"],["panel","패널 접기 / 펼치기","Tab"]])
	menu("테스트",[["play","선택 위치에서 시작","F5"],["place_spawn","시작점 직접 지정","Shift+F5"],["issues","연결 검사"]])
	menu("도움말",[["help","조작 안내","F1"],["about","이 에디터에 대해"]])
	space(menu_top,6)
	line(menu_top,true)
	space(menu_top,6)
	button(menu_top,"city","전체 지상","layers","전체 지상 보기 · 단일 역에서는 이 역을 담은 도시 만들기")
	station_picker=OptionButton.new()
	menu_top.add_child(station_picker)
	station_picker.focus_mode=FOCUS_NONE
	station_picker.fit_to_longest_item=false
	station_picker.clip_text=true
	station_picker.tooltip_text="편집할 역을 선택하세요."
	station_picker.item_selected.connect(func(i): command("station_"+str(station_picker.get_item_id(i))))
	button(menu_top,"place_station","역 배치","plus","저장한 .station을 지상에 배치")
	docname=fill(label(menu_top,"",14,S.NOTE))
	docname.clip_text=true
	docname.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	docname.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	space(menu_top,12)
	decorate(button(menu_top,"play","플레이","play","선택한 위치에서 테스트  F5"),false,true)
	line(chrome)
	detail=panel(chrome,S.SOFT,6,4)
	bar=row(detail,2)
	for spec in [
		["new","새 역  Ctrl+N"],["open","열기  Ctrl+O"],["save","저장  Ctrl+S"],[],
		["undo","실행 취소  Ctrl+Z"],["redo","다시 실행  Ctrl+Y"],[],
		["드래그"],["pan","빈 곳을 끌어 화면 이동  M","화면 이동"],["select","빈 곳을 끌어 여러 시설 선택  V","다중 선택","marquee"],[],
		["시설"],["move","시설 이동  1 · 화살표를 끌어 한 축으로 이동","이동"],
		["turn","시설 회전  2 · 원을 끌어 각도 조절 · 90° 회전은 R","회전","rotate"],
		["resize","크기 조절  3 · 변을 끌어 조절 · Shift로 방향 고정","크기"],[],
		["duplicate","복제  Ctrl+D"],["delete","삭제  Del"],[],["snap","격자와 끝점에 맞춤 · Shift로 임시 해제","스냅"]]:
		if spec.is_empty():
			space(bar,5)
			line(bar,true)
			space(bar,5)
		elif spec.size()==1:
			mode_labels.append(label(bar,spec[0]+" ",13,S.NOTE))
		else: button(bar,spec[0],spec[2] if spec.size()>2 else "",spec[3] if spec.size()>3 else spec[0],spec[1])
	var snaps=OptionButton.new()
	bar.add_child(snaps)
	snaps.focus_mode=FOCUS_NONE
	for v in [.1,.25,.5,1.,2.,5.]: snaps.add_item(str(v)+" m")
	snaps.select(2)
	snaps.item_selected.connect(func(i): step=[.1,.25,.5,1.,2.,5.][i]; redraw())
	fill(space(bar))
	for s in [["grid","격자  G"],["top","2D 층별 평면도  T","2D"],["iso","3D 입체 보기  I","3D"],["home","전체 맞춤  Home"],["fit","선택 확대  F"],["panel","패널 접기  Tab"]]:
		button(bar,s[0],s[2] if s.size()>2 else "",s[0],s[1])
	line(chrome)
	hs=fill(HSplitContainer.new(),true)
	chrome.add_child(hs)
	sidebar_left=panel(hs,S.PAPER)
	sidebar_left.custom_minimum_size.x=196
	var left=col(sidebar_left)
	heading(left,"배치 도구","grid")
	var toolscroll=ScrollContainer.new()
	left.add_child(fill(toolscroll,true))
	toolscroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var opts=col(fill(panel(toolscroll,S.PAPER,6,4)))
	city_tools=col(opts,4)
	var place=button(city_tools,"","역 파일 배치…","station","저장한 역을 선택하고 지상에 클릭")
	place.pressed.connect(command.bind("place_station"))
	decorate(place,false,true)
	var guide=label(city_tools,"역을 더블클릭하면\n그 역의 층을 편집합니다.",13,S.NOTE)
	guide.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	space(city_tools,0,5)
	city_tools.hide()
	for k in P.TYPES:
		if k in ["platform","pillar","walk"]:
			var text={"platform":"역 시설","pillar":"구조물","walk":"외부"}[k]
			var group=row(opts,6)
			tool_groups[k]=group
			space(group,4)
			label(group,text,12,S.NOTE,true)
			group.custom_minimum_size.y=24
			var rule=fill(line(group))
			rule.size_flags_vertical=SIZE_SHRINK_CENTER
			rule.custom_minimum_size.y=1
		var b=button(opts,"",P.TYPES[k][0],k,"클릭 배치 · 드래그로 크기와 방향 지정")
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation",10)
		b.pressed.connect(set_tool.bind(k))
		tools[k]=b
	line(left)
	location_box=col(left)
	heading(location_box,"현재 층 위치","top")
	mini=preload("res://editor/navigator.gd").new()
	mini.host=self
	location_box.add_child(mini)
	line(location_box)
	var title=heading(left,"층 관리","layers")
	layer_title=title
	button(title,"editfloor","","pencil","현재 층 설정")
	button(title,"addfloor","","plus","층 추가")
	var container=ScrollContainer.new()
	left.add_child(container)
	container.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	layers=fill(col(container))
	var middle=fill(HSplitContainer.new())
	hs.add_child(middle)
	var center=fill(col(middle))
	var viewmenu=row(panel(center,S.PAPER,6,3),2)
	floor_tabs=row(viewmenu,2)
	for i in 4:
		var b=button(viewmenu,"",["전체","역 내부","지상","현재 층"][i],"")
		b.pressed.connect(choose_mode.bind(i))
		views.append(b)
	fill(space(viewmenu))
	button(viewmenu,"underlay","아래층 참조","layers","아래층 윤곽을 겹쳐 보기  X")
	button(viewmenu,"explode","층 분리","layers","층을 벌려서 보기  X · 실제 높이는 유지")
	button(viewmenu,"labels","표기","info","번호 및 층 이름  L")
	line(center)
	viewbox=fill(Control.new(),true)
	center.add_child(viewbox)
	viewbox.clip_contents=true
	var paper=ColorRect.new()
	viewbox.add_child(paper)
	paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	paper.color=Color("e6ebef")
	var holder=SubViewportContainer.new()
	viewbox.add_child(holder)
	holder.stretch=true
	holder.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	holder.mouse_filter=MOUSE_FILTER_IGNORE
	viewport=SubViewport.new()
	holder.add_child(viewport)
	viewport.transparent_bg=true
	viewport.msaa_3d=Viewport.MSAA_2X
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	camera=Camera3D.new()
	viewport.add_child(camera)
	viewport.add_child(model)
	camera.environment=Model.play_environment()
	overlay=Drawing.new()
	overlay.host=self
	viewbox.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sidebar_right=panel(middle,S.PAPER)
	sidebar_right.custom_minimum_size.x=266
	right_split=VSplitContainer.new()
	sidebar_right.add_child(right_split)
	var props=fill(col(right_split),true)
	props.custom_minimum_size.y=218
	props.size_flags_stretch_ratio=1.78
	var section=heading(props,"속성","pencil")
	button(section,"fit2","","fit","선택 항목 확대  F")
	scroll=ScrollContainer.new()
	props.add_child(fill(scroll,true))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var ipanel=fill(panel(scroll,S.PAPER,12,9))
	inspector=col(ipanel,4)
	var lower=fill(col(right_split),true)
	lower.custom_minimum_size.y=140
	var list_head=heading(lower,"배치 목록","list")
	count_label=label(list_head,"",13,S.NOTE)
	find=LineEdit.new()
	panel(lower,S.PAPER,7,5).add_child(find)
	find.placeholder_text="이름 또는 시설 검색"
	find.right_icon=S.icon("search",S.NOTE,15)
	find.clear_button_enabled=true
	find.text_changed.connect(func(_v): refresh_list())
	catalog=fill(ItemList.new(),true)
	lower.add_child(catalog)
	catalog.add_theme_font_size_override("font_size",13)
	catalog.item_selected.connect(func(i): select_object(catalog.get_item_metadata(i)))
	catalog.item_activated.connect(func(i): select_object(catalog.get_item_metadata(i),true))
	line(chrome)
	var bot=panel(chrome,Color("f4f7f9"),10,1)
	status=row(bot,9)
	footer=fill(label(status,"",13,S.NOTE))
	footer.clip_text=true
	coords=label(status,"",13,S.NOTE)
	line(status,true)
	issue_btn=button(status,"issues","연결 검사","check")
	issue_btn.add_theme_font_size_override("font_size",13)
	hs.split_offset=23
	middle.split_offset=-19
	right_split.split_offset=0
	get_viewport().size_changed.connect(resize_desk)
	resize_desk()

func resize_desk():
	var small=size.x<1340
	bar.add_theme_constant_override("separation",0 if size.x<1120 else 2)
	location_box.visible=size.y>=940
	mini.custom_minimum_size.y=clampf(size.y*.145,128,190)
	for l in mode_labels: l.visible=size.x>=1250
	actions.snap.text="" if small else "스냅"
	for k in ["top","iso"]:
		var b=actions[k]
		b.text=("2D" if k=="top" else "3D") if small else ("2D 평면" if k=="top" else "3D 입체")
		var on=flat_view if k=="top" else not flat_view
		b.icon=null if size.x<1180 else S.icon(k,S.BLUE if on else S.NOTE,18)
		decorate(b,on)
	docname.custom_minimum_size.x=92 if small else 194
	station_picker.custom_minimum_size.x=140 if small else 194
	for b in tools.values(): b.custom_minimum_size.y=27 if size.y<820 else 32
	layers.get_parent().custom_minimum_size.y=clampf(plan.data.levels.size()*32+3,52,minf(162,size.y*.19))
	if initialized: redraw.call_deferred()

func clear_group(node):
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func refresh_levels():
	clear_group(layers)
	clear_group(floor_tabs)
	station_picker.clear()
	station_picker.visible=city!=null
	if city!=null:
		station_picker.add_item("역 선택",0)
		station_picker.set_item_disabled(0,true)
		for item in city.data.items:
			if item.k!="station": continue
			station_picker.add_item("%s   ·   #%d"%[item.n,item.id],item.id)
			if station_id==item.id: station_picker.select(station_picker.item_count-1)
		station_picker.disabled=station_picker.item_count<=1
		if on_ground():
			station_picker.select(0)
			station_picker.set_item_text(0,"역 선택  (%d)"%(station_picker.item_count-1))
	for b in [actions.addfloor,actions.editfloor]: b.visible=not on_ground()
	layer_title.get_child(1).text="지상 지도" if on_ground() else "층 관리"
	city_tools.visible=on_ground()
	tool_groups.platform.visible=not on_ground()
	for k in tools: tools[k].visible=not on_ground() or k in P.GROUND_TYPES
	var indices=range(plan.data.levels.size())
	indices.sort_custom(func(a,b):return plan.data.levels[a].y>plan.data.levels[b].y)
	if indices.size()>3:
		var picker=OptionButton.new()
		floor_tabs.add_child(picker)
		picker.focus_mode=FOCUS_NONE
		picker.fit_to_longest_item=false
		picker.custom_minimum_size.x=165
		for i in indices: picker.add_item(plan.data.levels[i].name,i)
		picker.select(indices.find(active))
		picker.item_selected.connect(func(n): change_floor(picker.get_item_id(n)))
	for i in indices:
		var lvl=plan.data.levels[i]
		if indices.size()<=3:
			var tab=button(floor_tabs,"",lvl.name,"","%s  ·  %.2f m  ·  Page Up / Down"%[lvl.name,lvl.y])
			tab.clip_text=true
			tab.custom_minimum_size.x=clampf(regular.get_string_size(lvl.name,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+25.,64.,108.)
			decorate(tab,i==active)
			tab.pressed.connect(change_floor.bind(i))
		var b=button(layers,"",lvl.name,"floor","작업 층 선택 · %.2f m"%lvl.y)
		decorate(b,i==active)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text=true
		b.custom_minimum_size.y=32
		b.icon=S.icon("floor",Color("a57234" if lvl.outside else "466e94"),17)
		b.pressed.connect(change_floor.bind(i))
	resize_desk()

func refresh_list():
	catalog.clear()
	var q=find.text.strip_edges().to_lower()
	for o in plan.data.items:
		var typ="역" if o.k=="station" else P.TYPES[o.k][0]
		var lv=plan.data.levels[o.level].name.get_slice(" ",0)
		if o.k=="station": lv="#"+str(o.id)
		if not q.is_empty() and not (q in (o.n+" "+typ+" "+lv).to_lower()): continue
		var i=catalog.add_item(lv+"   "+o.n,S.icon(o.k,Color("98652c" if plan.outside(o) else "426986"),16))
		catalog.set_item_metadata(i,o.id)
		var group_info=" · 그룹 %d"%o.group if o.has("group") else ""
		catalog.set_item_tooltip(i,"%s · %s%s\n더블클릭으로 위치 보기"%[o.n,typ,group_info])
		if selection.has(o.id):
			if selection.size()==1: catalog.select(i)
			else: catalog.set_item_custom_bg_color(i,S.FOCUS)
	count_label.text="%d / %d"%[catalog.item_count,plan.data.items.size()]
	if catalog.is_anything_selected(): catalog.ensure_current_is_visible()

func text_field(parent,title:String,key:String,value,unit:="",width:=58):
	var h=row(parent,6)
	label(h,title,13,S.NOTE).custom_minimum_size.x=width
	var field=fill(LineEdit.new())
	h.add_child(field)
	field.add_theme_font_size_override("font_size",14)
	field.text=str(value) if value is String else str(snappedf(value,.001))
	field.max_length=48
	field.select_all_on_focus=true
	field.expand_to_text_length=false
	field.add_theme_constant_override("minimum_character_width",3)
	if unit!="":
		field.alignment=HORIZONTAL_ALIGNMENT_RIGHT
		label(h,unit,13,S.NOTE).custom_minimum_size.x=18
	var before=field.text
	field.set_meta("original",before)
	field.text_submitted.connect(func(_text): field.release_focus())
	field.focus_exited.connect(func():
		if is_instance_valid(field) and field.is_inside_tree() and field.text!=before:
			edit_prop(key,field.text))
	settings[key]=field
	return field

func floor_picker(title,key,index):
	var h=row(inspector,6)
	label(h,title,13,S.NOTE).custom_minimum_size.x=58
	var opt=fill(OptionButton.new())
	h.add_child(opt)
	opt.fit_to_longest_item=false
	opt.focus_mode=Control.FOCUS_NONE
	for level in plan.data.levels: opt.add_item(level.name)
	opt.select(index)
	opt.item_selected.connect(func(i): edit_prop(key,i))

func refresh_props():
	clear_group(inspector)
	settings.clear()
	var o=plan.by_id.get(selected)
	var heading_row=row(inspector,7)
	var icon=TextureRect.new()
	heading_row.add_child(icon)
	icon.stretch_mode=TextureRect.STRETCH_KEEP_CENTERED
	if selection.size()>1:
		var state=Ops.group_state(plan,selection)
		icon.texture=S.icon("select",S.BLUE,21)
		label(heading_row,"그룹 %d   ·   시설 %d개"%[state,selection.size()] if state>0 else "시설 %d개 선택"%selection.size(),16,S.INK,true)
		line(inspector)
		var grouping=row(inspector,5)
		var join=fill(button(grouping,"","그룹화","","그룹화  Ctrl+G",false))
		var separate=fill(button(grouping,"","그룹 해제","","그룹 해제  Ctrl+Shift+G",false))
		join.disabled=state>0
		separate.disabled=state==0
		join.pressed.connect(command.bind("group"))
		separate.pressed.connect(command.bind("ungroup"))
		var counts={}
		for id in selection:
			var kind=plan.by_id[id].k
			counts[kind]=counts.get(kind,0)+1
		for kind in counts:
			var h=row(inspector)
			label(h,"역" if kind=="station" else P.TYPES[kind][0],13,S.NOTE)
			fill(space(h))
			label(h,"%d개"%counts[kind],14)
		line(inspector)
		note("회전 도구에서 원을 끌면 선택한 시설이 함께 회전합니다." if edit_mode=="turn" else "선택한 시설 중 하나를 끌면 함께 이동합니다. 방향키로 한 칸씩 옮길 수 있습니다.")
		note("우클릭으로 복사·붙여넣기와 그룹 메뉴를 엽니다. 크기 조절은 한 개씩 가능합니다.")
		return
	if o==null:
		if tool=="station" and not pending_station.is_empty():
			icon.texture=S.icon("station",S.BLUE,21)
			label(heading_row,"역 배치",16,S.INK,true)
			line(inspector)
			note(pending_station.n,S.BLUE)
			note("지상에서 놓을 위치를 클릭하세요. R로 90°씩 회전하고 Esc로 취소할 수 있습니다.")
			return
		icon.texture=S.icon(tool if tool in P.TYPES else "cube",S.BLUE,21)
		label(heading_row,P.TYPES[tool][0]+" 배치" if tool in P.TYPES else "맵 정보",16,S.INK,true)
		line(inspector)
		text_field(inspector,"맵 이름","title",plan.data.title)
		if on_ground():
			note("배치한 역  %d개    ·    전체 시설  %d개"%[station_picker.item_count-1,City.item_count(plan.data.items)])
			line(inspector)
			note("역 배치로 저장한 역을 불러오거나 역 샘플에서 고르세요. 지상에서 원하는 위치를 클릭하면 역 전체가 놓입니다.")
			note("드래그로 이동 · R로 회전\n더블클릭으로 역 내부 편집\nCtrl+S로 도시 전체 저장",S.BLUE)
			return
		if city!=null:
			note("도시 안의 역입니다. Ctrl+S는 도시 전체를 저장합니다.",S.BLUE)
			button(inspector,"","이 역만 내보내기…","save","",false).pressed.connect(command.bind("export_station"))
		var lev=plan.data.levels[active]
		floor_picker("작업 층","active",active)
		text_field(inspector,"단차","offset",working_dy,"m")
		for pair in [["바닥 높이","%.2f m"%(lev.y+working_dy)],["층 수",str(plan.data.levels.size())],["전체 시설","%d개"%plan.data.items.size()]]:
			var h=row(inspector)
			label(h,pair[0],13,S.NOTE)
			fill(space(h))
			label(h,pair[1],14)
		line(inspector)
		if tool in P.TYPES:
			note("클릭하면 기본 크기로 놓습니다. 드래그해서 길이와 방향을 정할 수 있습니다. Shift를 누르면 맞춤을 해제합니다.")
		else:
			for pair in [["화면 이동","M · 빈 곳 드래그"],["다중 선택","V · 빈 곳 드래그"],["시설 편집","1 이동  2 회전  3 크기"],["시점 회전","오른쪽 드래그"],["확대 · 축소","휠 스크롤"],["선택 확대","더블클릭 / F"],["조작 안내","F1"]]:
				var h=row(inspector)
				label(h,pair[0],13,S.NOTE)
				fill(space(h))
				label(h,pair[1],13)
		return
	if o.k=="station":
		icon.texture=S.icon("station",S.BLUE,21)
		label(heading_row,"역 배치   ·   #"+str(o.id),16,S.INK,true)
		line(inspector)
		text_field(inspector,"역 이름","n",o.n)
		for spec in [["a","방향","°"],["x","중심 X","m"],["z","중심 Z","m"]]:
			text_field(inspector,spec[1],spec[0],o[spec[0]],spec[2])
		var quick=row(inspector,4)
		fill(button(quick,"","역 편집","pencil","더블클릭",false)).pressed.connect(command.bind("station_"+str(o.id)))
		fill(button(quick,"","90° 회전","rotate","R",false)).pressed.connect(command.bind("rotate"))
		button(inspector,"","이 역만 내보내기…","save","",false).pressed.connect(command.bind("export_station"))
		note("층 %d개 · 시설 %d개\n이동과 회전은 모든 층에 적용됩니다."%[o.station.levels.size(),o.station.items.size()])
		return
	icon.texture=S.icon(o.k,S.BLUE,21)
	label(heading_row,P.TYPES[o.k][0],16,S.INK,true)
	fill(space(heading_row))
	label(heading_row,"#%03d"%o.id,12,S.NOTE)
	line(inspector)
	text_field(inspector,"이름","n",o.n)
	if o.k=="gate":
		var closed=o.get("transfer_end",false)
		var toggle=button(inspector,"","환승 게이트 · 통행 종료" if closed else "일반 개찰구 · 통행 가능","gate","클릭하면 일반 개찰구와 막힌 환승 게이트를 전환합니다.")
		decorate(toggle,closed)
		toggle.pressed.connect(command.bind("transfer_end"))
	floor_picker("출발 층" if o.k in P.LINKS else "소속 층","level",o.level)
	if o.k in P.LINKS:
		floor_picker("도착 층","to",o.to)
	if o.k=="passage":
		var split=button(inspector,"","통로 나누기   B","passage","중간 지점을 잡고 꺾을 수 있도록 두 구간으로 나눕니다.",false)
		split.pressed.connect(command.bind("split"))
		split.disabled=o.l<2.
	if o.k=="exit":
		var linked=o.get("auto",false)
		var link=button(inspector,"","통로·인도 자동 연결  "+("켜짐" if linked else "꺼짐"),"check" if linked else "snap","출구를 돌리거나 옮기면 접속부를 생성합니다.")
		decorate(link,linked)
		link.pressed.connect(command.bind("autolink"))
	for spec in [["w","너비","m"],["l","길이","m"],["a","방향","°"],["x","중심 X","m"],["z","중심 Z","m"],["dy","바닥 단차","m"],["dh","상단 단차","m"],["h","높이","m"]]:
		if spec[0]=="dh" and not o.k in P.LINKS: continue
		if spec[0]=="h" and not o.k in ["pillar","wall","gate"]: continue
		text_field(inspector,spec[1],spec[0],o[spec[0]],spec[2])
	if o.k in P.LINKS:
		label(inspector,"표고   %.2f m   →   %.2f m"%[plan.y(o),plan.top(o)],13,S.NOTE)
	for issue in layout.warnings:
		if issue[0]==o.id: note(issue[1],Color("965216"))
	var quick=row(inspector,5)
	fill(button(quick,"","90° 회전","rotate","90° 회전  R",false)).pressed.connect(command.bind("rotate"))
	fill(button(quick,"","복제","duplicate","복제",false)).pressed.connect(command.bind("duplicate"))
	button(quick,"","","delete","삭제",false).pressed.connect(command.bind("delete"))
	if o.k=="passage":
		note("크기 도구에서 끝점을 끌면 연결된 통로도 꺾입니다. Shift로 방향을 고정하고 Alt로 연결을 분리합니다.")
	if o.k=="exit":
		note("방향을 바꾸면 아래쪽 입구가 고정됩니다. 양 끝의 손잡이로 경로를 조정하세요.")
	elif o.k in P.STREET: note("다른 길과 연결하면 맞닿은 구간의 외벽이 자동으로 열립니다.")

func note(text:String,color:=S.NOTE):
	var node=label(inspector,text,13,color)
	node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func refresh_buttons():
	for k in tools: decorate(tools[k],k==tool)
	decorate(actions.city,on_ground())
	decorate(actions.place_station,tool=="station")
	actions.city.tooltip_text="전체 지상으로 돌아가기" if city!=null else "현재 역을 담은 새 도시 만들기"
	floor_tabs.visible=flat_view
	for i in 4:
		views[i].visible=not flat_view and (not on_ground() or i==2)
		decorate(views[i],i==mode)
	actions.explode.visible=not flat_view and not on_ground()
	actions.underlay.visible=flat_view and not on_ground()
	actions.underlay.disabled=overlay.floor_plan.below<0
	for k in DRAG_MODES: decorate(actions[k],tool=="" and k==drag_mode)
	for k in EDIT_MODES: decorate(actions[k],tool=="" and k==edit_mode)
	var states={"underlay":underlay and overlay.floor_plan.below>=0,"explode":exploded and mode<2,"snap":snap_on,"grid":grid,"labels":labels_on,"top":flat_view,"iso":not flat_view}
	for k in states: decorate(actions[k],states[k])
	for k in ["delete","duplicate"]: actions[k].disabled=selection.is_empty()
	for k in ["fit","fit2"]: actions[k].disabled=selection.is_empty()
	actions.explode.disabled=mode>=2
	docname.text=("*  " if changed else "")+document().data.title
	docname.tooltip_text=docname.text+"\n"+current_path
	actions.save.tooltip_text="도시 전체 저장  Ctrl+S" if city!=null else "역 저장  Ctrl+S"
	actions.resize.disabled=is_station()
	get_window().title=docname.text+"   —   StationLab  |  역 설계 에디터"
	var errors=layout.warnings.size()
	issue_btn.text="연결 확인 %d건"%errors if errors else "연결 검사"
	if on_ground(): issue_btn.text="도시 연결 검사"
	issue_btn.icon=S.icon("warning" if errors else "check",Color("aa6017") if errors else S.BLUE,17)
