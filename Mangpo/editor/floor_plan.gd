extends Control
## Retained drawing for one floor. Hover and edit previews are in canvas.gd,
## so they never rebuild this layer or create any 3D meshes.
const P=preload("res://editor/plan.gd")
const L=preload("res://editor/layout.gd")
const City=preload("res://editor/city.gd")
const ORDER=["road","walk","station","hall","platform","passage","train","stairs","escalator","exit","wall","gate","pillar"]
const COLORS={
	"road":["c8bda9","8a7e6d"], "walk":["f0dfc0","a69069"],
	"hall":["c4deed","547d96"], "platform":["a8cbe1","3e708e"], "passage":["d1e6f1","547d96"],
	"train":["527c99","325773"], "stairs":["f2f8f9","3b7682"], "escalator":["d4efeb","287878"],
	"exit":["ffdf9e","95641e"], "wall":["536675","405664"], "gate":["c2e8e2","246f70"], "pillar":["536979","324858"]}
var view
var below=-1
var parts=[]
var reference=[]

func prepare():
	below=-1
	parts.clear()
	reference.clear()
	var host=view.host
	var floors=host.plan.data.levels
	for i in floors.size():
		if floors[i].y<floors[host.active].y and (below<0 or floors[i].y>floors[below].y): below=i
	var layers={}
	for k in ORDER: layers[k]=[]
	for r in host.layout.parts.values():
		if r.o.k=="station":
			for o in City.surface(r.o):
				layers[o.k].append(L.record(o,P.center(o),P.axis(o),o.w,o.l,0.,0.))
		if host.model.allowed(r.o): layers[r.o.k].append(r)
		elif below>=0 and r.o.level==below: reference.append(r)
	for k in ORDER: parts.append_array(layers[k])
	queue_redraw()

# Last drawn is on top. Prefer exact footprints before using a pixel tolerance
# for narrow geometry. The reference floor never participates in hits.
func pick(point:Vector2)->int:
	var tolerance=clampf(3./view.scale_px(),.01,.65)
	var nearest=-1
	for i in range(parts.size()-1,-1,-1):
		var r=parts[i]
		if L.contains(r,point): return nearest if nearest>=0 and r.o.k in P.FLAT else r.o.id
		if nearest<0 and L.contains(r,point,tolerance): nearest=r.o.id
	return nearest

func _draw():
	if not view.host.initialized or not view.host.flat_view or view.host.playing: return
	var pixels=view.scale_px()
	var visible=Rect2(Vector2.ZERO,size).grow(4.)
	var names=[]
	var occupied=[]
	for r in parts:
		var pts=view.corners(r.o)
		var bounds=_bounds(pts)
		if not bounds.intersects(visible): continue
		var o=r.o
		if o.k=="station":
			draw_colored_polygon(pts,Color("00757b",.08))
			for i in 4: draw_dashed_line(pts[i],pts[(i+1)%4],Color("237b81"),1.5,6.,true,true)
			continue
		if o.k not in P.FLAT: occupied.append(bounds.grow(2.))
		var colors=COLORS[o.k]
		var edge=Color(colors[1])
		var w=r.w*pixels
		var l=r.l*pixels
		if w*l>.05: draw_colored_polygon(pts,Color(colors[0]))
		pts.append(pts[0])
		draw_polyline(pts,edge,1.8 if o.k in P.SOLID else 1.35,true)
		if maxf(w,l)<6.: continue
		var center=(pts[0]+pts[2])*.5
		var rotation=(pts[1]-pts[0]).angle()
		# Local drawing units are pixels. +Y is the upward end of a flight.
		draw_set_transform(center,rotation)
		if o.k in P.LINKS: _flight(o,w,l,edge,center,rotation)
		elif o.k=="gate":
			var n=clampi(roundi(o.w/1.05),2,16)
			for j in n+1:
				var x=w*(float(j)/n-.5)
				draw_line(Vector2(x,-l*.5),Vector2(x,l*.5),edge,clampf(w/n*.24,1.7,6.),true)
			if o.get("transfer_end",false):
				draw_line(Vector2(-w*.5,l*.24),Vector2(w*.5,l*.24),Color("b84527"),3.,true)
				if view.host.labels_on: names.append([o.n+" · 통행 종료",center+Vector2(0,-l*.5-16.).rotated(rotation),0.,240.,22.,Color("933d23")])
		elif o.k=="pillar" and minf(w,l)>10:
			draw_line(Vector2(-w,-l)*.32,Vector2(w,l)*.32,Color("e6f0f4"),1.3,true)
			draw_line(Vector2(w,-l)*.32,Vector2(-w,l)*.32,Color("e6f0f4"),1.3,true)
		elif o.k=="train":
			for j in range(1,6):
				var y=l*(j/6.-.5)
				draw_line(Vector2(-w*.5,y),Vector2(w*.5,y),Color("e4f3fb"),1.8,true)
		elif o.k=="road" and w>9.:
			draw_dashed_line(Vector2(0,-l*.5),Vector2(0,l*.5),Color("fff5d4"),1.7,12.,true,true)
		elif o.k=="platform" and w>15.:
			for side in [-1.,1.]:
				var x=(w*.5-minf(7.,w*.1))*side
				draw_line(Vector2(x,-l*.5),Vector2(x,l*.5),Color("f1cc6d"),2.,true)
		draw_set_transform(Vector2.ZERO)
		if view.host.labels_on and minf(w,l)>=23. and o.k in P.FLAT and o.k!="road" and not view.host.on_ground():
			if o.k=="train": center+=Vector2(0,l/12.).rotated(rotation)
			names.append([o.n,center,rotation+(PI*.5 if l>w else 0.),maxf(l,w),minf(l,w),Color.WHITE if o.k=="train" else edge.darkened(.18)])
	if view.host.underlay:
		for r in reference:
			var outline=view.corners(r.o)
			if not _bounds(outline).intersects(visible): continue
			outline.append(outline[0])
			draw_polyline(outline,Color("627888",.39),1.25,true)
	for entry in names: _label(entry,occupied)

func _bounds(points:PackedVector2Array)->Rect2:
	var result=Rect2(points[0],Vector2.ZERO)
	for pt in points: result=result.expand(pt)
	return result

func _label(entry:Array,occupied:Array):
	var text=entry[0]
	var center=entry[1]
	var angle=entry[2]
	var space=entry[3]
	var width=entry[4]
	var ink=entry[5]
	var font=view.host.bold
	var extent=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13)
	if extent.x+18.>space: return
	var upright=wrapf(angle,-PI*.5-.001,PI*.5-.001)
	var axis=Vector2.from_angle(upright)
	var span=axis.abs()*(extent.x+6.)+axis.orthogonal().abs()*16.
	for offset in [0.,.26,-.26]:
		if offset!=0. and width<52.: return
		var at=(center+axis.orthogonal()*width*offset).round()
		var rect=Rect2(at-span*.5,span)
		if not Rect2(Vector2.ZERO,size).encloses(rect): continue
		if occupied.any(func(box):return box.intersects(rect)): continue
		occupied.append(rect)
		draw_set_transform(at,upright)
		draw_string(font,Vector2(roundf(-extent.x*.5),4.),text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,ink)
		draw_set_transform(Vector2.ZERO)
		return

func _flight(o,w:float,l:float,edge:Color,center:Vector2,angle:float):
	var up=o.level==view.host.active
	if o.k!="escalator" and w>6.:
		var count=clampi(floori(l/6.),2,36)
		for i in range(1,count):
			var y=l*(float(i)/count-.5)
			draw_line(Vector2(-w*.46,y),Vector2(w*.46,y),Color(edge,.52),1.,true)
	if o.k=="escalator" or o.get("mixed",false):
		for side in [-.38,.38]:
			draw_line(Vector2(w*side,-l*.5),Vector2(w*side,l*.5),edge,1.6,true)
	if l<10.: return
	var label_visible=view.host.labels_on and w>32. and l>96. and not view.host.on_ground()
	var length=minf(l*.5-36. if label_visible else l*.31,40.)
	var arrow=minf(length*.54,minf(7.,w*.37))
	var tip=Vector2(0,length if up else -length)
	draw_line(-tip,tip,Color.WHITE,4.5,true)
	draw_line(-tip,tip,edge,2.1,true)
	for s in [-1.,1.]:
		draw_line(tip,tip+Vector2(s*arrow,arrow*(-1. if up else 1.)),edge,2.,true)
	if label_visible:
		var other=o.to if up else o.level
		var floor_name=view.host.plan.data.levels[other].name.get_slice(" ",0)
		var text="단차" if other==o.level and other==o.to else floor_name
		var font=view.host.bold
		var extent=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		if extent+8.<w:
			var pos=(center+tip.normalized().rotated(angle)*(l*.5-20.)).round()
			draw_set_transform(Vector2.ZERO)
			draw_rect(Rect2(pos-Vector2(extent*.5+4,9),Vector2(extent+8,18)),edge)
			draw_string(font,pos+Vector2(-extent*.5,4.),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
