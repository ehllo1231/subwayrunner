extends SceneTree
## Bake once with Godot / OpenGL. The exported game only needs the resulting
## sign glyph sheet. All signs in the map share its single draw surface.
const INK=Color("122134")
const GOLD=Color("ffcc37")
var sheet=SubViewport.new()
var page=Control.new()
var latin=SystemFont.new()
var hangul=preload("res://editor/style.gd").font(true)

func _initialize():
	bake.call_deferred()

func bake():
	latin.font_names=["Arial","Liberation Sans"]
	latin.font_weight=700
	sheet.size=Vector2i(2048,512)
	sheet.disable_3d=true
	sheet.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(sheet)
	sheet.add_child(page)
	page.size=sheet.size
	page.draw.connect(paint)
	for i in 6: await RenderingServer.frame_post_draw
	var image=sheet.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	quit(image.save_png("res://editor/exit_glyphs.png"))

func paint():
	page.draw_rect(Rect2(0,0,2048,512),INK)
	for n in 10:
		var x=96+n*192
		page.draw_circle(Vector2(x,96),74,GOLD,true,-1.,true)
		page.draw_string(latin,Vector2(x-80,139),str(n),HORIZONTAL_ALIGNMENT_CENTER,160,121,INK)
		page.draw_rect(Rect2(n*112,384,112,128),GOLD)
		page.draw_string(latin,Vector2(n*112,481),str(n),HORIZONTAL_ALIGNMENT_CENTER,112,96,INK)
	for i in 3:
		var vertices=PackedVector2Array()
		for p in [Vector2(0,-68),Vector2(69,0),Vector2(51,18),Vector2(13,-20),Vector2(13,64),Vector2(-13,64),Vector2(-13,-20),Vector2(-51,18),Vector2(-69,0)]:
			vertices.append(Vector2(96+i*192,288)+p.rotated((i-1)*PI*.5))
		page.draw_colored_polygon(vertices,Color.WHITE)
	page.draw_string(hangul,Vector2(610,299),"나가는 곳",HORIZONTAL_ALIGNMENT_CENTER,416,86,GOLD)
	page.draw_string(latin,Vector2(610,358),"Exit",HORIZONTAL_ALIGNMENT_CENTER,416,56,Color.WHITE)
	page.draw_string(hangul,Vector2(1072,301),"출구",HORIZONTAL_ALIGNMENT_CENTER,224,96,GOLD)
	page.draw_string(latin,Vector2(1072,358),"Exit",HORIZONTAL_ALIGNMENT_CENTER,224,56,Color.WHITE)
