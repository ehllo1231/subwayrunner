extends Control
## Read-only plan inset of the active floor. One canvas redraw, no second 3D view.
const P=preload("res://editor/plan.gd")
const L=preload("res://editor/layout.gd")
const S=preload("res://editor/style.gd")
var host
var origin=Vector2.ZERO
var factor=0.

func _ready():
	custom_minimum_size=Vector2(120,128)
	mouse_default_cursor_shape=CURSOR_CROSS
	tooltip_text="현재 층의 평면 위치 · 클릭으로 해당 지점 보기"
	clip_contents=true

func to_map(p:Vector2)->Vector2:
	return size*.5+Vector2(-p.y,p.x)*factor-origin

func _draw():
	if not host.initialized or host.playing: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("eaf0f3"))
	var first=true
	var region=Rect2()
	var tiles=[]
	for r in host.layout.parts.values():
		if r.o.level!=host.active and r.o.to!=host.active: continue
		var pts=L.rect(r.c,r.u,r.d,r.w,r.l)
		tiles.append([r.o,pts])
		for v in pts:
			if first: region.position=v; first=false
			region=region.expand(v)
	if first: factor=0.; return
	factor=minf((size.x-24)/maxf(10.,region.size.y),(size.y-24)/maxf(10.,region.size.x))
	origin=Vector2(-region.get_center().y,region.get_center().x)*factor
	for layer in 3:
		for pair in tiles:
			var o=pair[0]
			var priority=2 if host.selection.has(o.id) else (0 if o.k in P.FLAT else 1)
			if priority!=layer: continue
			var points=PackedVector2Array()
			for v in pair[1]: points.append(to_map(v))
			var c=Color("859baa")
			if o.k in P.FLAT: c=Color("c3ad8b" if host.plan.outside(o) else "a0bed2")
			if o.k=="exit": c=Color("d28926")
			if host.selection.has(o.id): c=S.BLUE
			if absf((points[1]-points[0]).cross(points[2]-points[1]))>.018: draw_colored_polygon(points,c)
			points.append(points[0])
			draw_polyline(points,c.darkened(.13),1.,true)
	var outline=PackedVector2Array()
	var view=host.overlay
	for corner in [Vector2.ZERO,Vector2(view.size.x,0),view.size,Vector2(0,view.size.y),Vector2.ZERO]:
		outline.append(to_map(view.intersect(corner,view.plane())))
	draw_polyline(outline,S.BLUE,1.4,true)
	var pt=to_map(view.intersect(view.size*.5,view.plane()))
	draw_circle(pt,3.5,Color.WHITE)
	draw_circle(pt,2.3,S.BLUE)

func _gui_input(e):
	if factor<=0 or host.playing: return
	if (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT) or (e is InputEventMouseMotion and e.button_mask==1):
		var v=(e.position-size*.5+origin)/factor
		var cam=host.overlay
		cam.focus=Vector3(v.y,cam.plane(),-v.x)
		cam.scale_m=minf(72.,cam.scale_m)
		cam.refresh()
		accept_event()
