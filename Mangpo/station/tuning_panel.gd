extends Panel
## A non-modal menu. Keep physics and movement running while tuning values.
const Settings=preload("res://station/movement_settings.gd")
const GOLD=Color("ffcf59")
const PAPER=Color("f1f4f8")
const MUTED=Color("afbbc9")
const WIDTH=410
const HEIGHT=648
signal done
var config
var tabs:Array[Button]=[]
var sliders:Array[HSlider]=[]
var fields:Array[LineEdit]=[]
var labels:Array[Label]=[]
var units:Array[Label]=[]
var page:=0
var dirty:=false
var speed_indicator:Label
var info:Label
var timer:Timer
var font_face:=SystemFont.new()
var _refreshing:=false
var _editing:LineEdit

func _box(color:Color, radius:=7, edge:=Color.TRANSPARENT) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	if edge.a>0.:
		style.set_border_width_all(1)
		style.border_color=edge
	return style

func _add(c:Control,x:float,y:float,w:float,h:float,px:int):
	add_child(c)
	c.position=Vector2(x,y)
	c.size=Vector2(w,h)
	c.add_theme_font_override("font",font_face)
	c.add_theme_font_size_override("font_size",px)

func _label(title:String,x:int,y:int,w:int,h:int,px:int,tint:Color=PAPER) -> Label:
	var c:=Label.new()
	c.text=title
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_add(c,x,y,w,h,px)
	c.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	c.add_theme_color_override("font_color",tint)
	return c

func _button(title:String,x:int,y:int,w:int,h:int,px:=16) -> Button:
	var b:=Button.new()
	b.text=title
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	_add(b,x,y,w,h,px)
	_style_button(b,false)
	return b

func _style_button(b:Button,active:bool):
	b.add_theme_stylebox_override("normal",_box(GOLD if active else Color("263343"),8))
	b.add_theme_stylebox_override("hover",_box(Color("ffdc80") if active else Color("36485d"),8))
	b.add_theme_stylebox_override("pressed",_box(Color("ebb340") if active else Color("40536c"),8))
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(state,Color("131b27") if active else PAPER)

func _knob(r:int, tint:Color) -> ImageTexture:
	var img:=Image.create(r*2+2,r*2+2,false,Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var d:=Vector2(x-r-.5,y-r-.5).length()
			img.set_pixel(x,y,Color(tint,clampf(r+.5-d,0.,1.)))
	return ImageTexture.create_from_image(img)

func _draw():
	# Small fader glyph and three separators.
	for j in 3:
		var y:=29.+j*7.
		draw_line(Vector2(23,y),Vector2(45,y),GOLD,1.65,true)
		draw_circle(Vector2([30.,38.,32.][j],y),3.1,GOLD,true,-1.,true)
	draw_line(Vector2(23,542),Vector2(387,542),Color("354152"),1.)
	draw_circle(Vector2(248,36),3.4,Color("7aebbb"),true,-1.,true)

func setup(settings):
	config=settings
	name="MovementPanel"
	hide()
	font_face.font_names=PackedStringArray(["Malgun Gothic","Noto Sans KR","Apple SD Gothic Neo","Noto Sans CJK KR"])
	font_face.font_weight=550
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	size=Vector2(WIDTH,HEIGHT)
	position=Vector2(get_viewport_rect().size.x-WIDTH-22,22)
	get_viewport().size_changed.connect(_layout)
	_layout()
	var box:=_box(Color("101924f5"),15,Color("526071ab"))
	box.shadow_color=Color(0.,0.,0.,.29)
	box.shadow_size=12
	box.shadow_offset=Vector2(0,4)
	add_theme_stylebox_override("panel",box)
	_label("움직임 설정",57,16,166,39,22)
	speed_indicator=_label("0.00 m/s",257,18,89,34,16,Color("93efd1"))
	speed_indicator.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var x:=_button("×",352,18,35,35,23)
	x.pressed.connect(func(): done.emit())
	for j in Settings.PAGES.size():
		var button:=_button(Settings.PAGES[j],23+124*j,69,116,40)
		button.pressed.connect(select_page.bind(j))
		tabs.append(button)
	var knob:=_knob(8,GOLD)
	var hot:=_knob(9,Color("ffe7a1"))
	for i in 6:
		var y:=127+69*i
		labels.append(_label("",24,y,227,32,17))
		var field:=LineEdit.new()
		field.alignment=HORIZONTAL_ALIGNMENT_CENTER
		field.max_length=7
		field.select_all_on_focus=true
		field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
		field.add_theme_stylebox_override("normal",_box(Color("1e2a39"),6,Color("405064")))
		field.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,6,GOLD))
		field.add_theme_color_override("font_color",PAPER)
		field.add_theme_color_override("caret_color",GOLD)
		field.add_theme_color_override("selection_color",Color("657b9a"))
		field.caret_blink=true
		_add(field,255,y,80,33,17)
		field.focus_entered.connect(_begin_edit.bind(field))
		field.focus_exited.connect(_finish_edit.bind(i))
		field.text_submitted.connect(func(_text): end_edit())
		fields.append(field)
		units.append(_label("",344,y,56,32,14,MUTED))
		var bar:=HSlider.new()
		bar.focus_mode=Control.FOCUS_NONE
		bar.scrollable=false
		bar.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		bar.add_theme_icon_override("grabber",knob)
		bar.add_theme_icon_override("grabber_highlight",hot)
		bar.add_theme_stylebox_override("slider",_box(Color("435166"),3))
		bar.add_theme_stylebox_override("grabber_area",_box(GOLD,3))
		bar.add_theme_stylebox_override("grabber_area_highlight",_box(Color("ffdf86"),3))
		bar.add_theme_constant_override("center_grabber",1)
		bar.add_theme_constant_override("track_height",5)
		bar.add_theme_constant_override("grabber_offset",0)
		for key in ["slider","grabber_area","grabber_area_highlight"]:
			var track:=bar.get_theme_stylebox(key)
			track.content_margin_top=2.5
			track.content_margin_bottom=2.5
		_add(bar,23,y+34,364,26,14)
		bar.value_changed.connect(_change.bind(i))
		bar.drag_started.connect(end_edit)
		sliders.append(bar)
	info=_label("",24,550,364,27,14,MUTED)
	var reset:=_button("전체 기본값 복원",23,586,169,42,15)
	reset.pressed.connect(reset_all)
	var close:=_button("완료    Tab",203,586,184,42,16)
	_style_button(close,true)
	close.pressed.connect(func(): done.emit())
	timer=Timer.new()
	timer.one_shot=true
	timer.wait_time=.35
	timer.timeout.connect(flush)
	add_child(timer)
	select_page(0)

func _layout():
	var rect:=get_viewport_rect().size
	var factor:=minf(1.,minf((rect.y-44.)/HEIGHT,(rect.x-44.)/WIDTH))
	scale=Vector2.ONE*factor
	position=Vector2(rect.x-WIDTH*factor-22.,22.)

func editing() -> bool:
	return _editing!=null

func _begin_edit(field:LineEdit):
	_editing=field

func end_edit(cancel:=false):
	if not editing(): return
	if cancel: _editing.text=""
	_editing.release_focus()

func _finish_edit(i:int):
	_editing=null
	var value:=fields[i].text.strip_edges().replace(",",".")
	if value.is_valid_float(): _change(value.to_float(),i)
	_update_row(i)

func _update_row(i:int):
	var spec:Array=Settings.ROWS[page][i]
	var current:float=config.values[spec[0]]
	sliders[i].set_value_no_signal(current)
	fields[i].text=("%.*f"%[step_decimals(spec[5]),current])

func _change(number:float,i:int):
	if _refreshing: return
	var spec:Array=Settings.ROWS[page][i]
	config.assign(spec,number)
	_update_row(i)
	dirty=true
	timer.start()

func select_page(index:int):
	end_edit()
	page=index
	_refreshing=true
	for j in tabs.size(): _style_button(tabs[j],j==page)
	for i in sliders.size():
		var spec:Array=Settings.ROWS[page][i]
		labels[i].text=spec[1]
		units[i].text=spec[2]
		sliders[i].min_value=spec[3]
		sliders[i].max_value=spec[4]
		sliders[i].step=spec[5]
		_update_row(i)
	_refreshing=false
	info.text="슬라이더 또는 숫자 입력   ·   변경 즉시 적용"

func reset_all():
	end_edit(true)
	config.reset()
	select_page(page)
	dirty=true
	flush()

func flush():
	if dirty:
		dirty=config.save()!=OK
		if dirty: info.text="저장 실패   ·   현재 실행 중에만 적용됩니다"

func readout(speed:float, fixed_cam:bool):
	speed_indicator.text="%.2f m/s"%speed
	if not dirty:
		info.text="M 키로 시점 효과를 켤 수 있습니다" if fixed_cam and page==2 else "WASD로 테스트   ·   변경 즉시 적용 및 자동 저장"
