extends RefCounted
## Small, consistent line icons drawn for the station tools, in a 24-unit square.
const INK=Color("273746")
const NOTE=Color("526677")
const HAIR=Color("c6cfd6")
const PAPER=Color("f9fafb")
const SOFT=Color("edf1f4")
const BLUE=Color("006d78")
const FOCUS=Color("d4ecef")
const GLYPHS={
	"station":"M2 18V9l10-6 10 6v9M6 19V9h12v10M4 21h16M9 12v4h6v-4z",
	"brand":"M3 18V6l9-4 9 4v12l-9 4z M7 8l5-2 5 2v6l-5 2-5-2z M7 18l3-3m4 0 3 3",
	"platform":"M2 8l14-4 6 3-14 5-6-4v5l6 4 14-5V7M8 12v5M4 19l4 2 13-5M6 7l6 4",
	"train":"M5 16V6q0-3 7-3t7 3v10l-2 2H7z M5 11h14M9 6h6M8 14h1m6 0h1M9 18l-3 3m9-3 3 3",
	"hall":"M2 9l10-5 10 5-10 5zM2 9v7l10 5 10-5V9M12 14v7M6 11v7m12-7v7",
	"gate":"M3 20V7l4-2 2 2v11l-4 2-2-1 M15 18V7l4-2 2 2v11l-4 2-2-1M9 10h4v5H9M5 11v8m12-8v8",
	"stairs":"M2 19h5v-5h5V9h5V4h5M3 12l8-8M6 4h5v5M11 20l10-10",
	"escalator":"M3 20a2 2 0 0 1 0-4h3L16 6h5a2 2 0 0 1 0 4h-3L8 20zM7 13V8m0-5a1.4 1.4 0 1 1-.1 0",
	"exit":"M12 9V3H4v18h8v-6M8 12h14m-5-5 5 5-5 5",
	"passage":"M3 20V4h18v16H3M8 15V9h8v6zM3 20l5-5m8 0 5 5M3 4l5 5m8 0 5-5",
	"pillar":"M7 5l5-2 5 2v14l-5 2-5-2zM7 5l5 2 5-2M12 7v14",
	"wall":"M3 8l15-5 3 2v11L6 21l-3-2zM6 21V10l15-5M3 8l3 2",
	"walk":"M2 16l11-12h7L9 19H2zM20 4v4L9 22H2v-3M9 8h8M6 12h8",
	"road":"M3 20L8 4h8l5 16H3M12 6v2m0 3v2m0 3v3",
	"new":"M5 3h9l5 5v13H5zM14 3v6h5M9 14h6m-3-3v6",
	"open":"M2 18V5h7l3 3h8v3M2 19l3-8h17l-3 8z",
	"save":"M3 3h14l4 4v14H3zM7 3v7h10V3M7 21v-7h10v7M14 5v2",
	"undo":"M9 5L3 11l6 6M3 11h11q7 0 7 8",
	"redo":"M15 5l6 6-6 6M21 11H10q-7 0-7 8",
	"select":"M4 3l16 10-7 1 4 6-3 2-4-7-4 5z",
	"pan":"M7 13V6a1.6 1.6 0 0 1 3.2 0v5V3.7a1.6 1.6 0 0 1 3.2 0V11 5a1.6 1.6 0 0 1 3.2 0v7-4a1.6 1.6 0 0 1 3.2 0v6q0 4-3 7H9l-6-8a1.7 1.7 0 0 1 2.5-2.2L7 13",
	"marquee":"M7 4H4v3m6-3h4m3 0h3v3M4 10v4m0 3v3h3m13-10v3m-10 7h3m2-6h6v7h-6z",
	"resize":"M4 13v7h7m2-16h7v7M4 20 20 4M4 8V4h4m8 16h4v-4",
	"move":"M12 2v20M2 12h20M9 5l3-3 3 3M9 19l3 3 3-3M5 9l-3 3 3 3M19 9l3 3-3 3",
	"rotate":"M20 9A8.5 8.5 0 1 0 20 16M20 3v6h-6",
	"duplicate":"M8 8h12v13H8zM5 17H3V3h12v2M11 14h6m-3-3v6",
	"delete":"M3 6h18M9 6V3h6v3M5 6l1 15h12l1-15m-9 4v7m4-7v7",
	"snap":"M3 4h6v9a3 3 0 0 0 6 0V4h6v9a9 9 0 0 1-18 0zM3 9h6m6 0h6",
	"grid":"M3 3h18v18H3zM9 3v18M15 3v18M3 9h18M3 15h18",
	"home":"M3 9V3h6m6 0h6v6M3 15v6h6m6 0h6v-6M8 8h8v8H8z",
	"fit":"M3 9V3h6m6 0h6v6M3 15v6h6m6 0h6v-6M7 12h10M12 7v10",
	"layers":"M2 8l10-5 10 5-10 5zM2 12l10 5 10-5M2 16l10 5 10-5",
	"iso":"M3 7l9-5 9 5v10l-9 5-9-5zM3 7l9 5 9-5M12 12v10",
	"cube":"M3 7l9-5 9 5v10l-9 5-9-5zM3 7l9 5 9-5M12 12v10",
	"top":"M4 7h16v14H4zM4 3h16M8 7v14M8 16h12",
	"play":"M6 3l14 9-14 9z",
	"plus":"M12 4v16M4 12h16",
	"pencil":"M3 21l2-6L17 3l4 4L9 19zM14 6l4 4",
	"search":"M17 10a7 7 0 1 1-14 0 7 7 0 0 1 14 0M15 15l6 6",
	"down":"M6 9l6 6 6-6",
	"check":"M4 12l5 5L20 6",
	"list":"M8 6h13M8 12h13M8 18h13M3 6h1m-1 6h1m-1 6h1",
	"panel":"M3 4h18v16H3zM9 4v16M15 4v16",
	"floor":"M2 9l10-5 10 5-10 5zM2 14l10 5 10-5",
	"info":"M11 10h1v6m-1 0h2M12 7h.1M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0",
	"warning":"M12 3L2 21h20zM12 9v5m0 3v.1",
	"close":"M6 6l12 12M6 18L18 6",
	"stop":"M5 5h14v14H5z"
}
static var icons={}
static func icon(id:String,col:=INK,px:=18):
	var key=id+col.to_html()+str(px)
	if not icons.has(key):
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 24 24"><path d="%s" stroke="#%s" stroke-linejoin="round" stroke-linecap="round" stroke-width="1.75" fill="%s"/></svg>'%[px,px,GLYPHS[id],col.to_html(false),"#"+col.to_html(false) if id in ["play","stop"] else "none"]
		var im=Image.new()
		im.load_svg_from_string(svg,2.)
		im.resize(px,px,Image.INTERPOLATE_LANCZOS)
		icons[key]=ImageTexture.create_from_image(im)
	return icons[key]

static func font(bold:=false):
	var f=SystemFont.new()
	f.font_names=["Malgun Gothic","맑은 고딕","Noto Sans CJK KR","Apple SD Gothic Neo"]
	f.font_weight=700 if bold else 400
	f.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	return f

static func box(bg:Color,x:=0,y:=0,border:=Color.TRANSPARENT,r:=0):
	var s=StyleBoxFlat.new()
	s.bg_color=bg
	s.set_corner_radius_all(r)
	s.content_margin_left=x
	s.content_margin_right=x
	s.content_margin_top=y
	s.content_margin_bottom=y
	if border.a>0:
		s.set_border_width_all(1)
		s.border_color=border
	return s

static func create_theme():
	var theme=Theme.new()
	theme.default_font=font()
	theme.default_font_size=14
	for typ in ["Button","MenuButton","OptionButton","CheckBox","LineEdit","Tree","Label","PopupMenu","ItemList","Window","AcceptDialog","FileDialog"]:
		for color in ["font_color","font_focus_color","font_pressed_color","font_hover_color","font_hover_pressed_color","font_outline_color","title_color","font_selected_color"]:
			theme.set_color(color,typ,INK)
		theme.set_color("font_disabled_color",typ,Color("909da9"))
		theme.set_color("font_placeholder_color",typ,Color("778696"))
		theme.set_color("selection_color",typ,Color("b3dfef"))
		theme.set_color("caret_color",typ,BLUE)
		theme.set_stylebox("focus",typ,StyleBoxEmpty.new())
	for typ in ["Button","MenuButton","OptionButton"]:
		theme.set_stylebox("normal",typ,box(Color.WHITE,8,4,HAIR,2))
		theme.set_stylebox("disabled",typ,box(SOFT,8,4,HAIR))
		theme.set_stylebox("pressed",typ,box(FOCUS,8,4,Color("7fb7be"),2))
		theme.set_stylebox("hover",typ,box(Color("e2eef3"),8,4,Color("89a9bb"),2))
		theme.set_constant("h_separation",typ,6)
	theme.set_icon("arrow","OptionButton",icon("down",NOTE,14))
	theme.set_stylebox("panel","PopupMenu",box(PAPER,5,5,HAIR,3))
	theme.set_stylebox("hover","PopupMenu",box(FOCUS,4,2))
	theme.set_constant("v_separation","PopupMenu",10)
	theme.set_color("font_accelerator_color","PopupMenu",NOTE)
	theme.set_stylebox("separator","PopupMenu",box(HAIR,0,1))
	theme.set_stylebox("normal","LineEdit",box(Color.WHITE,7,4,HAIR,2))
	theme.set_stylebox("focus","LineEdit",box(Color.TRANSPARENT,0,0,BLUE,2))
	theme.set_icon("clear","LineEdit",icon("delete",NOTE,15))
	for typ in ["HSplitContainer","VSplitContainer"]:
		theme.set_constant("separation",typ,4)
		theme.set_constant("minimum_grab_thickness",typ,7)
		theme.set_icon("grabber",typ,ImageTexture.create_from_image(Image.create_empty(1,1,false,Image.FORMAT_RGBA8)))
	theme.set_stylebox("panel","ItemList",box(Color.WHITE,0,0))
	theme.set_stylebox("selected","ItemList",box(FOCUS,1,2))
	theme.set_stylebox("selected_focus","ItemList",box(FOCUS,1,2))
	theme.set_stylebox("hovered","ItemList",box(SOFT,1,2))
	theme.set_constant("v_separation","ItemList",6)
	theme.set_constant("h_separation","ItemList",6)
	theme.set_stylebox("panel","AcceptDialog",box(PAPER,14,12))
	var frame=box(SOFT,2,2,HAIR)
	frame.expand_margin_top=31
	frame.shadow_color=Color(0.,.05,.12,.22)
	frame.shadow_size=7
	theme.set_stylebox("embedded_border","Window",frame)
	theme.set_stylebox("embedded_unfocused_border","Window",frame)
	theme.set_icon("close","Window",icon("close",INK,20))
	theme.set_icon("close_pressed","Window",icon("close",BLUE,20))
	theme.set_color("title_color","Window",INK)
	theme.set_color("title_outline_modulate","Window",Color.TRANSPARENT)
	theme.set_constant("title_height","Window",30)
	theme.set_color("font_color","TooltipLabel",Color.WHITE)
	theme.set_stylebox("panel","TooltipPanel",box(INK,8,5,Color.TRANSPARENT,3))
	return theme
