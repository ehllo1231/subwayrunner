extends RefCounted
## The board backs, rails and hangers go into the existing box batches.
## Digit, arrow and bilingual caption tiles share one opaque, depth-tested mesh.
const GLYPHS=preload("res://editor/exit_glyphs.png")
const L=preload("res://editor/layout.gd")
const INK="122134"
const GOLD="ffcc37"
const BOARD_HEIGHT=.66
const STRIPE_HEIGHT=.038
const BASE=3.04
var surface=SurfaceTool.new()

func build(model,boards:Array):
	if boards.is_empty(): return
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for board in boards: _board(model,board)
	var mesh=MeshInstance3D.new()
	mesh.name="ExitDirections"
	mesh.mesh=surface.commit()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=GLYPHS
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(mesh)

func _numbers(tiles:Array,group:Array,arrow:int):
	if group.is_empty(): return
	if arrow!=2: tiles.append(Rect2(arrow*192+8,200,176,176))
	for n in group:
		if n==0: continue
		if n<10: tiles.append(Rect2(n*192+8,8,176,176))
		else:
			for digit in str(n): tiles.append(Rect2(int(digit)*112+4,387,104,122))
	if arrow==2: tiles.append(Rect2(392,200,176,176))

func _tiles(groups:Array,wide:bool):
	var tiles=[]
	_numbers(tiles,groups[0],0)
	var caption=Rect2(610,200,416,176) if wide else Rect2(1072,200,224,176)
	if not groups[0].is_empty() or groups[2].is_empty(): tiles.append(caption)
	_numbers(tiles,groups[1],1)
	if groups[0].is_empty() and not groups[2].is_empty(): tiles.append(caption)
	_numbers(tiles,groups[2],2)
	return tiles

func _length(tiles:Array)->float:
	var units=0.
	for rect in tiles: units+=rect.size.x/176.
	return units

func _board(model,b):
	var tiles=_tiles(b.groups,b.width>3.)
	var back=_tiles(b.back,b.width>3.) if b.has("back") else []
	var units=maxf(_length(tiles),_length(back))
	var scale=minf(.575,(b.width-.14)/units)
	var width=units*scale+.14
	var y=b.y+BASE+BOARD_HEIGHT*.5
	var right=Vector2(-b.d.y,b.d.x)
	var center=b.p
	if b.get("center_arrow",false):
		# The middle rail hides the far edge of a landing sign on approach.
		# Keep the arrow near the axis without exceeding the clear opening.
		var offset=minf((units-1.)*scale*.5,(b.width-width)*.5)
		if not b.groups[0].is_empty(): center+=right*offset
		elif not b.groups[2].is_empty(): center-=right*offset
	var lid=L.PLATFORM_HEIGHT if b.kind=="platform" else L.HALL_HEIGHT
	var drop=lid-BASE-BOARD_HEIGHT
	# The gold trim is the full lower edge, including the underside seen
	# from below. Sharing the bottom plane with the case caused dark flashes.
	model._box(center,b.d,y+STRIPE_HEIGHT*.5,width,BOARD_HEIGHT-STRIPE_HEIGHT,.14,INK,6)
	model._box(center,b.d,b.y+BASE+STRIPE_HEIGHT*.5,width,STRIPE_HEIGHT,.14,GOLD,6)
	for s in [-1.,1.]:
		var mount=center+right*s*width*.37
		model._box(mount,b.d,b.y+lid-drop*.5,.043,drop,.045,"88949e")
		model._box(mount,b.d,b.y+lid-.025,.135,.05,.13,"707c89")
	_face(model.world(center-b.d*.073,y+.018),model.world(right,0.),tiles,scale)
	if not back.is_empty():
		_face(model.world(center+b.d*.073,y+.018),model.world(-right,0.),back,scale)

func _face(center:Vector3,right:Vector3,tiles:Array,scale:float):
	var x=-_length(tiles)*scale*.5
	for rect in tiles:
		var w=rect.size.x/176.*scale
		var h=rect.size.y/176.*scale
		_quad(center,right,x,w,h,rect)
		x+=w

func _quad(center:Vector3,right:Vector3,x:float,w:float,h:float,rect:Rect2):
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		surface.set_uv((rect.position+rect.size*uv)/Vector2(2048,512))
		surface.add_vertex(center+right*(x+w*uv.x)+Vector3.UP*(.5-uv.y)*h)
