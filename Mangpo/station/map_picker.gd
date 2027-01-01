extends CanvasLayer
## In-game map switcher. The original station stays loaded for an instant return.
const P=preload("res://editor/plan.gd")
const Layout=preload("res://editor/layout.gd")
const City=preload("res://editor/city.gd")
const Model=preload("res://editor/model.gd")
const S=preload("res://editor/style.gd")
const RECENT="user://stationlab/recent.cfg"

var host
var original_walker
var custom
var current_path=""
var last_path=""
var remember_path=true
var menu:ColorRect
var name_label:Label
var info:Label
var recent:Button
var reload_btn:Button
var return_btn:Button
var toast:Label
var timer:Timer
var dialog:FileDialog
var mouse_before:=false
var _foreground_limit:=-1
const BACKGROUND_FPS=15

func setup(viewer,interactive:bool):
	host=viewer
	original_walker=host.walker
	remember_path=interactive
	layer=8
	_make_menu()
	get_window().files_dropped.connect(_dropped)
	get_window().focus_exited.connect(_background)
	get_window().focus_entered.connect(_restore_limit)
	if interactive:
		var cfg=ConfigFile.new()
		if FileAccess.file_exists(RECENT) and cfg.load(RECENT)==OK:
			last_path=str(cfg.get_value("stationlab","recent",""))
		notice("F2   맵 선택      Ctrl+O   편집 맵 열기",8.)

# Leave GPU time for the editor when a playable map loses focus. Preserve
# any existing cap and restore it before resuming or leaving the edited map.
func _background():
	if not custom or _foreground_limit>=0: return
	if Engine.max_fps>0 and Engine.max_fps<=BACKGROUND_FPS: return
	_foreground_limit=Engine.max_fps
	Engine.max_fps=BACKGROUND_FPS

func _restore_limit():
	if _foreground_limit<0: return
	Engine.max_fps=_foreground_limit
	_foreground_limit=-1

func _exit_tree():
	_restore_limit()

func _label(parent,text:String,px:int,color:Color,strong:=false)->Label:
	var node=Label.new()
	parent.add_child(node)
	node.text=text
	node.add_theme_font_override("font",S.font(strong))
	node.add_theme_font_size_override("font_size",px)
	node.add_theme_color_override("font_color",color)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return node

func _button(parent,text:String,glyph:String,action:Callable,primary:=false)->Button:
	var b=Button.new()
	parent.add_child(b)
	b.text=text
	b.custom_minimum_size.y=42
	b.icon=S.icon(glyph,Color.WHITE if primary else S.NOTE,20)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_constant_override("h_separation",10)
	b.add_theme_font_size_override("font_size",16)
	if primary:
		for state in ["normal","hover","pressed","focus"]:
			b.add_theme_stylebox_override(state,S.box(S.BLUE if state=="normal" else Color("005963"),14,8))
			b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color.WHITE)
	b.pressed.connect(action)
	return b

func _make_menu():
	menu=ColorRect.new()
	add_child(menu)
	menu.color=Color("0d223580")
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.theme=S.create_theme()
	menu.hide()
	var center=CenterContainer.new()
	menu.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel=PanelContainer.new()
	center.add_child(panel)
	panel.custom_minimum_size.x=510
	panel.add_theme_stylebox_override("panel",S.box(S.PAPER,24,22,S.HAIR,3))
	var column=VBoxContainer.new()
	panel.add_child(column)
	column.add_theme_constant_override("separation",10)
	_label(column,"맵 선택",22,S.INK,true)
	name_label=_label(column,"",15,S.NOTE)
	name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	_button(column,"편집 맵 열기…     Ctrl+O","open",browse,true)
	recent=_button(column,"최근 맵","layers",func(): open_map(last_path))
	recent.clip_text=true
	reload_btn=_button(column,"저장한 내용 다시 불러오기     Ctrl+R","undo",func(): open_map(current_path))
	return_btn=_button(column,"망포역 원본으로 돌아가기     Ctrl+0","home",original)
	info=_label(column,"",14,S.NOTE)
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_button(column,"계속 플레이     Esc","play",resume)
	toast=_label(self,"",16,Color.WHITE)
	toast.position=Vector2(20,18)
	toast.add_theme_stylebox_override("normal",S.box(Color("152f41e8"),14,9,Color.TRANSPARENT,3))
	toast.hide()
	timer=Timer.new()
	add_child(timer)
	timer.one_shot=true
	timer.timeout.connect(toast.hide)

func notice(message:String,seconds:=4.):
	toast.text=message
	toast.position.y=220. if host.hud.visible else 18.
	toast.reset_size()
	toast.show()
	timer.start(seconds)

func busy()->bool:
	return menu.visible or is_instance_valid(dialog)

func show_menu(error:=""):
	if host.tuning.visible: host.close_panel()
	if not menu.visible: mouse_before=host.pointer.captured
	host.pointer.set_captured(false)
	toast.hide()
	name_label.text="현재 맵    "+("망포역 K241 · 원본" if not custom else host.walker.plan.data.title+"  /  "+current_path.get_file())
	recent.visible=last_path!="" and current_path!=last_path
	recent.text="최근 맵    "+last_path.get_file()
	recent.tooltip_text=last_path
	reload_btn.visible=custom!=null
	return_btn.visible=custom!=null
	info.text=error if error!="" else "StationLab에서 저장한 .station 파일을 선택하세요. 편집 맵의 배경은 에디터의 플레이 테스트와 같은 간략한 모델로 표시됩니다."
	info.add_theme_color_override("font_color",Color("a14229") if error!="" else S.NOTE)
	menu.show()

func resume():
	menu.hide()
	host.pointer.set_captured(mouse_before)

func browse():
	if is_instance_valid(dialog): return
	if not menu.visible: show_menu()
	dialog=FileDialog.new()
	add_child(dialog)
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	dialog.use_native_dialog=true
	dialog.title="StationLab 편집 맵 열기"
	dialog.add_filter("*.station","StationLab 맵")
	dialog.current_dir=last_path.get_base_dir() if last_path!="" and DirAccess.dir_exists_absolute(last_path.get_base_dir()) else OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	dialog.file_selected.connect(func(path):
		_close_dialog()
		open_map(path))
	dialog.canceled.connect(_close_dialog)
	dialog.popup_centered_ratio(.78)

func _close_dialog():
	if is_instance_valid(dialog): dialog.queue_free()
	dialog=null

func _dropped(files:PackedStringArray):
	if host.capturing or host.showcase!=null or is_instance_valid(dialog): return
	for path in files:
		if path.get_extension().to_lower()=="station":
			open_map(path)
			return
	notice("StationLab에서 저장한 .station 파일을 선택하세요.")

func shortcut(event:InputEventKey)->bool:
	if is_instance_valid(dialog): return true
	if event.echo: return menu.visible
	if event.keycode==KEY_F2 or (menu.visible and event.keycode==KEY_ESCAPE):
		if menu.visible: resume()
		else: show_menu()
		return true
	if event.ctrl_pressed:
		match event.keycode:
			KEY_O: browse(); return true
			KEY_R:
				if custom: open_map(current_path)
				else: show_menu()
				return true
			KEY_0:
				if custom: original()
				return true
	return menu.visible and event.keycode==KEY_TAB

func open_map(path:String)->bool:
	if path.get_extension().to_lower()!="station":
		show_menu("확장자가 .station인 파일을 선택하세요.")
		return false
	var doc=P.load_file(path)
	if doc is String:
		show_menu("맵을 열 수 없습니다. "+doc)
		return false
	var plan=City.flatten(City.load_plan(doc))
	var live=Layout.new(plan,true)
	var start=live.start_pose()
	if live.decks.is_empty() or not start.eye.is_finite():
		show_menu("걸을 수 있는 바닥이 없습니다. StationLab에서 승강장이나 통로를 놓고 저장하세요.")
		return false
	# No changes to the running scene until the document and spawn are valid.
	if host.tuning.visible: host.close_panel()
	if custom: custom.free()
	custom=Model.new()
	host.add_child(custom)
	custom.build(live,true,0,0,false)
	host.stage.hide()
	host.plane.render_target_update_mode=SubViewport.UPDATE_DISABLED
	for mirror in host.mirrors.values():
		mirror.get_parent().render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.walker=live
	host.cam.environment=Model.play_environment()
	host.cam.far=950.
	current_path=path
	last_path=path
	if remember_path:
		var cfg=ConfigFile.new()
		cfg.set_value("stationlab","recent",last_path)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RECENT.get_base_dir()))
		cfg.save(RECENT)
	menu.hide()
	host.enter_edited_view(start)
	host.pointer.set_captured(true)
	if not plan.city_starts.is_empty():
		notice("도시    "+path.get_file()+"     Page Up / Down   역 이동     Ctrl+R   다시 불러오기     F2   맵 선택")
	else: notice("편집 맵    "+path.get_file()+"     Ctrl+R   다시 불러오기     F2   맵 선택")
	return true

func nearby_station()->int:
	var live=host.walker
	if live.plan.city_starts.is_empty(): return -1
	var eye=host.motion.anchor
	var point=Vector2(eye.x,eye.z)
	# Prefer the surface underfoot over an adjacent station's closer centre.
	for deck in live.cell(point)[0]:
		if deck.o.has("city_id") and absf(deck.y+Layout.EYE-eye.y)<.3 and Layout.contains(deck,point):
			return deck.o.city_id
	var best=-1
	var distance=INF
	for id in live.plan.city_starts:
		var dist=point.distance_squared_to(P.center(live.plan.city_starts[id]))
		if dist<distance:
			best=id
			distance=dist
	return best

func visit_station(current:int,step:int):
	var stations=host.walker.plan.city_starts
	var ids=stations.keys()
	var id=ids[posmod(ids.find(current)+step,ids.size())]
	var start=stations[id]
	host.enter_edited_view(host.walker.start_pose(start.id))
	notice("#%d  %s     ·     Page Up / Down   역 이동"%[id,start.station_name])

func original():
	if not custom: return
	_restore_limit()
	custom.free()
	custom=null
	current_path=""
	host.walker=original_walker
	host.cam.environment=null
	host.cam.far=280.
	host.stage.show()
	menu.hide()
	host.goto_view(2)
	host.pointer.set_captured(true)
	notice("망포역 K241 · 원본     F2   맵 선택")
