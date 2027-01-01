extends Control
const P=preload("res://editor/plan.gd")
const L=preload("res://editor/layout.gd")
const S=preload("res://editor/style.gd")
const Model=preload("res://editor/model.gd")
const Connections=preload("res://editor/connections.gd")
const Ops=preload("res://editor/selection_ops.gd")
const City=preload("res://editor/city.gd")
const MARK=Color("007796")
const DRAG_THRESHOLD=4.0
const TURN_RADIUS=58.
var host
var yaw=1.24
var elevation=.40
var focus=Vector3(0.,90.,-8.)
var scale_m=350.
var grid_back:Control
var floor_plan=preload("res://editor/floor_plan.gd").new()
var hits=[]
var drag=""
var prev_mouse=Vector2.ZERO
var start_mouse=Vector2.ZERO
var start_plan=Vector2.ZERO
var work_y=0.
var initial={}
var ghost={}
var grab=""
var turn_delta=0.
var hover=-1
var triggered=false
var box_rect=Rect2()
var box_ids:Dictionary={}
var additive=false
var status_pos=Vector2.ZERO

func _ready():
	mouse_filter=MOUSE_FILTER_STOP
	clip_contents=true
	mouse_exited.connect(func():
		if drag in ["stamp",""]: cancel())
	grid_back=Control.new()
	get_parent().add_child(grid_back)
	get_parent().move_child(grid_back,1)
	grid_back.mouse_filter=MOUSE_FILTER_IGNORE
	grid_back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	grid_back.draw.connect(draw_grid)
	floor_plan.view=self
	floor_plan.mouse_filter=MOUSE_FILTER_IGNORE
	get_parent().add_child(floor_plan)
	get_parent().move_child(floor_plan,1)
	floor_plan.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(func():
		if host.initialized: refresh.call_deferred())

func cam()->Camera3D:
	return host.camera

func plane()->float:
	return host.plan.data.levels[host.active].y+host.working_dy+host.model.lift(host.active)

func scale_px()->float:
	return size.y/scale_m

func screen(p:Vector2,y:float)->Vector2:
	if host.flat_view: return size*.5+(p-Vector2(focus.x,focus.z)).rotated(yaw)*scale_px()
	return cam().unproject_position(Vector3(p.x,y,p.y))

func intersect(p:Vector2,y:float)->Vector2:
	if host.flat_view: return Vector2(focus.x,focus.z)+(p-size*.5).rotated(-yaw)/scale_px()
	var q=cam().project_ray_origin(p)
	var v=cam().project_ray_normal(p)
	q+=v*((y-q.y)/v.y)
	return Vector2(q.x,q.z)

func refresh():
	if not host.initialized or host.playing or size.y<4: return
	cam().projection=Camera3D.PROJECTION_ORTHOGONAL
	cam().size=scale_m
	cam().near=.2
	cam().far=12000.
	cam().rotation=Vector3(-elevation,yaw,0.)
	cam().position=focus+cam().basis.z*5500.
	host.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED if host.flat_view else SubViewport.UPDATE_ONCE
	if host.flat_view: floor_plan.queue_redraw()
	grid_back.queue_redraw()
	host.mini.queue_redraw()
	queue_redraw()

func reset_view(overview:=false):
	yaw=PI*.5 if host.flat_view else 1.24
	elevation=PI*.5 if host.flat_view else .40
	frame(-1,overview)

func frame(id:int,initial_map:=false):
	var target=host.plan.by_id.get(id)
	if target!=null:
		focus=Model.world(P.center(target),host.model.base(target))
		if target.k in P.LINKS: focus.y+=(host.plan.top(target)-host.plan.y(target))*.5
	else: focus=Vector3(0.,plane(),0.)
	refresh()
	var region=Rect2()
	var count=0
	var group=id>=0 and host.selection.has(id) and host.selection.size()>1
	for o in host.plan.data.items:
		if not host.model.allowed(o): continue
		if id>=0 and id!=o.id and not (group and host.selection.has(o.id)): continue
		var r=host.layout.parts[o.id]
		var ys=[host.model.base(o),host.model.high(o)]
		if id>=0 and o.k in P.LINKS: ys[1]=ys[0]+r.h-r.y+(3.4 if o.k=="exit" else 1.05)
		for v in L.rect(r.c,r.u,r.d,r.w,r.l):
			for y in ys:
				var pt=screen(v,y)
				if count==0: region.position=pt
				region=region.expand(pt)
				count+=1
		if o.k=="station":
			for site in City.surface(o):
				for v in L.rect(P.center(site),P.right(site),P.axis(site),site.w,site.l):
					region=region.expand(screen(v,host.model.base(o)))
	if count:
		var shift=region.get_center()-size*.5
		if host.flat_view: focus+=Model.world(shift.rotated(-yaw)/scale_px(),0.)
		else: focus+=(cam().basis.x*shift.x-cam().basis.y*shift.y)/scale_px()
		var w=maxf(1.,size.x-96.)
		var h=maxf(1.,size.y-110.)
		var margin=1.22 if id>=0 else 1.
		var minimum=12. if host.flat_view else (21. if id>=0 else 15.)
		scale_m=clampf(maxf(region.size.x/w,region.size.y/h)*scale_m*margin,minimum,50000. if host.on_ground() else 6500.)
		if initial_map and host.mode==0 and host.model.spread>0:
			focus=Vector3(-4.,120.,-12.)
			scale_m=clampf(maxf(300.,455.*size.y/maxf(1.,size.x)),245.,445.)
	else:
		focus=Vector3(0,plane(),0)
		scale_m=520. if host.on_ground() else 80.
	refresh()

func draw_grid():
	if not host.initialized or host.playing or not host.grid: return
	var h=plane()
	var span=1.
	var pixels=scale_px()
	for d in [.1,.25,.5,1.,2.,5.,10.,20.,50.,100.,200.,500.]:
		span=d
		if span*pixels>=21.: break
	var region=Rect2(intersect(Vector2.ZERO,h),Vector2.ZERO)
	for v in [size,Vector2(size.x,0),Vector2(0,size.y)]: region=region.expand(intersect(v,h))
	for a in 2:
		var i=floori(region.position[a]/span)
		var end=ceili(region.end[a]/span)+1
		while i<end:
			var pa=region.position
			var pb=region.end
			pa[a]=i*span
			pb[a]=pa[a]
			var color=Color("9eafbc",.17 if i%5 else .39)
			if i==0: color=Color("6797a8",.45)
			if host.flat_view: color.a*=.69
			grid_back.draw_line(screen(pa,h),screen(pb,h),color,1.,true)
			i+=1

func tag(at:Vector2,txt:String,bg:Color,fg:Color,border:=Color.TRANSPARENT,strong:=false,px:=13)->Rect2:
	var f=host.bold if strong else host.regular
	var extent=f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
	var r=Rect2((at-Vector2(extent.x*.5+6,12)).round(),Vector2(maxf(23,ceilf(extent.x)+12),24))
	draw_rect(r,bg)
	if border.a>0: draw_rect(r,border,false,1.)
	draw_string(f,Vector2(r.position.x+(r.size.x-extent.x)*.5,r.position.y+16).round(),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,fg)
	return r

func segment(o):
	var h=host.model.base(o)+.09
	var y=h
	if o.k in P.LINKS: y+=host.plan.top(o)-host.plan.y(o)
	elif o.k in P.SOLID or o.k=="train":
		h+=o.h
		y=h
	return [h,y]

func corners(o,delta:=Vector2.ZERO)->PackedVector2Array:
	var z=segment(o)
	var pts=L.rect(P.center(o)+delta,P.right(o),P.axis(o),o.w,o.l)
	var poly=PackedVector2Array()
	for i in 4: poly.append(screen(pts[i],z[0 if i<2 else 1]))
	return poly

func outline(o,selected:bool,preview:=false,compact:=false,delta:=Vector2.ZERO):
	if o.k=="station" and preview:
		for part in City.surface(o):
			var shape=corners(part,delta)
			draw_colored_polygon(shape,Color("ffb428",.85) if part.k=="exit" else Color("008f9d",.22))
			shape.append(shape[0])
			draw_polyline(shape,MARK,1.1,true)
	var poly=corners(o,delta)
	var col=MARK if selected else Color("287c93",.85)
	if preview: col=Color("006c74")
	if compact and o.h>0. and (o.k in P.SOLID or o.k=="train"):
		var drop=screen(Vector2.ZERO,-o.h)-screen(Vector2.ZERO,0.)
		if drop.length_squared()>4.:
			var vertices=poly.duplicate()
			for corner in poly: vertices.append(corner+drop)
			var hull=Geometry2D.convex_hull(vertices)
			if hull.size()>=4:
				draw_polyline(hull,Color.WHITE,3.,true)
				draw_polyline(hull,col,1.5,true)
				hull.resize(hull.size()-1)
				draw_colored_polygon(hull,Color(col,.24))
	if absf((poly[1]-poly[0]).cross(poly[2]-poly[1]))>.2:
		draw_colored_polygon(poly,Color(col,.26 if preview else .12))
	poly.append(poly[0])
	if selected: draw_polyline(poly,Color(1.,1.,1.,.93),4.,true)
	draw_polyline(poly,col,2.,true)
	if not selected: return
	if o.k=="station":
		if preview:
			tag(screen(P.center(o)+delta,plane()),"%s   %.1f°"%[o.n.left(22),o.a],MARK,Color.WHITE)
		if host.edit_mode!="move" or preview: return
	var axes_only=compact and not preview and host.edit_mode=="move" and o.id==host.selected
	if compact and not axes_only: return
	var start=(poly[0]+poly[1])*.5
	var end=(poly[2]+poly[3])*.5
	var normal=start.direction_to(end).orthogonal()
	if not compact and start.distance_to(end)>26. and not (host.flat_view and o.k in P.LINKS and not preview):
		var p=start.lerp(end,.65)
		draw_line(p,p-start.direction_to(end)*9+normal*4,col,2.,true)
		draw_line(p,p-start.direction_to(end)*9-normal*4,col,2.,true)
	if host.edit_mode=="turn" and host.tool=="": return
	if o.k!="station" and not compact and (preview or start.distance_to(end)>55):
		var label_at=(start+end)*.5+normal*(o.w*scale_px()*.5+23+absf(normal.x)*42.)
		label_at=label_at.clamp(Vector2(78,22),size-Vector2(78,39))
		tag(label_at,"%.2f × %.2f m"%[o.w,o.l],Color("005569"),Color.WHITE)
	if not preview:
		if host.edit_mode=="move":
			var axes=handles(o)
			var c=(start+end)*.5
			for k in ["axis_x","axis_z"]:
				var p=axes[k]
				var a=c.direction_to(p)
				var side=a.orthogonal()*5.
				var color=Color("bb5038" if k=="axis_x" else "2369a0")
				draw_line(c,p,Color.WHITE,5.,true)
				draw_line(c,p,color,2.5,true)
				draw_colored_polygon(PackedVector2Array([p,p-a*11.+side,p-a*11.-side]),color)
				draw_string(host.bold,p+a*12.-Vector2(4,-5),"X" if k=="axis_x" else "Z",0,-1,14,color)
			draw_circle(c,5.,MARK)
			return
		var grips=handles(o)
		for key in grips:
			var point=grips[key]
			var i=["begin","wide","end","narrow"].find(key)
			var edge=(poly[i]+poly[i+1])*.5
			if point.distance_to(edge)>1.: draw_line(edge,point,col,1.4,true)
			draw_rect(Rect2(point-Vector2.ONE*5,Vector2.ONE*10),Color.WHITE)
			draw_rect(Rect2(point-Vector2.ONE*5,Vector2.ONE*10),col,false,2.)

func turn_origin()->Vector3:
	var center=Vector3.ZERO
	for id in host.selection:
		var o=host.plan.by_id[id]
		var z=segment(o)
		if host.selection.size()==1 and o.k in P.LINKS:
			return Model.world(P.anchor(o,-1),z[0])
		center+=Model.world(P.center(o),(z[0]+z[1])*.5)
	return center/host.selection.size()

func turn_center()->Vector2:
	var pivot=turn_origin()
	return screen(Vector2(pivot.x,pivot.z),pivot.y)

func draw_turn():
	var c=turn_center()
	var radius=TURN_RADIUS
	draw_arc(c,radius,0.,TAU,80,Color.WHITE,5.,true)
	draw_arc(c,radius,0.,TAU,80,MARK,2.,true)
	for i in 24:
		var axis=Vector2.RIGHT.rotated(i*TAU/24.)
		draw_line(c+axis*(radius-1.),c+axis*(radius-(8. if i%3==0 else 4.)),MARK,2.,true)
	var dir=Vector2.UP
	if grab=="turn":
		dir=c.direction_to(start_mouse).rotated(-deg_to_rad(turn_delta))
		draw_line(c,c+dir*radius,MARK,1.5,true)
	for point in [c,c+dir*radius]:
		draw_circle(point,6. if point!=c else 4.,Color.WHITE)
		draw_circle(point,6. if point!=c else 4.,MARK,false,2.,true)
	var caption="%.1f°"%fposmod(host.plan.by_id[host.selected].a+turn_delta,360.) if host.selection.size()==1 else "%+.1f°"%turn_delta
	var at=c+Vector2.UP*(radius+24.)
	if at.y<15.: at.y=c.y+radius+24.
	tag(at,caption,Color("005569"),Color.WHITE)

func handles(o):
	if host.edit_mode=="turn": return {"turn":turn_center()+Vector2.UP*TURN_RADIUS}
	var z=segment(o)
	var a=screen(P.anchor(o,-1),z[0])
	var b=screen(P.anchor(o,1),z[1])
	var result={}
	if o.k=="station" and host.edit_mode=="resize": return result
	if host.edit_mode=="move":
		var c=(a+b)*.5
		for k in ["axis_x","axis_z"]:
			var dir=Vector2.RIGHT if k=="axis_x" else Vector2.DOWN
			result[k]=c+c.direction_to(screen(P.center(o)+dir,(z[0]+z[1])*.5))*60.
		return result
	if a.distance_to(b)>23.:
		result.begin=a
		result.end=b
	var side=screen(P.center(o)+P.right(o)*o.w*.5,(z[0]+z[1])*.5)
	if host.flat_view:
		# Thin walls and distant objects still need individually grabbable edges.
		var c=(a+b)*.5
		var along=c.direction_to(b)*maxf(16.,c.distance_to(b))
		var across=c.direction_to(side)*maxf(16.,c.distance_to(side))
		return {"begin":c-along,"end":c+along,"wide":c+across,"narrow":c-across}
	if side.distance_to((a+b)*.5)>11.:
		result.wide=side
		result.narrow=a+b-side
	return result

func handle_at(p:Vector2)->String:
	if host.selected<0 or host.tool!="": return ""
	if host.edit_mode=="turn": return "turn" if absf(p.distance_to(turn_center())-TURN_RADIUS)<8. else ""
	if host.selection.size()>1 and host.edit_mode=="resize": return ""
	var o=host.plan.by_id[host.selected]
	var grips=handles(o)
	for key in grips:
		if grips[key].distance_to(p)<9: return key
	if host.edit_mode!="resize": return ""
	# Allow grabbing anywhere along a visible edge, including rotated pieces.
	var poly=corners(o)
	var nearest=5.0
	var result=""
	for i in 4:
		var key=["begin","wide","end","narrow"][i]
		if not grips.has(key) or grips[key].distance_to((poly[i]+poly[(i+1)%4])*.5)>2.: continue
		var d=p.distance_to(Geometry2D.get_closest_point_to_segment(p,poly[i],poly[(i+1)%4]))
		if d<nearest:
			nearest=d
			result=key
	return result

func _box_to(p:Vector2):
	if not triggered and p.distance_to(start_mouse)<=DRAG_THRESHOLD: return
	triggered=true
	box_rect=Rect2(start_mouse,p-start_mouse).abs()
	box_ids=host.selection.duplicate() if additive else {}
	for o in host.plan.data.items:
		if not host.model.allowed(o): continue
		# The rectangle must contain the projected footprint, so it won't
		# pick up the entire concourse under a few selected pillars.
		var inside=true
		for pt in corners(o):
			if not box_rect.has_point(pt):
				inside=false
				break
		if inside: box_ids[o.id]=true
	box_ids=Ops.expanded(host.plan,box_ids)
	mouse_default_cursor_shape=CURSOR_CROSS
	queue_redraw()

func _finish_box(p:Vector2):
	_box_to(p)
	if not triggered and additive:
		box_ids=host.selection.duplicate()
		var id=pick(start_mouse)
		if id>=0:
			if box_ids.has(id):
				for member in Ops.expanded(host.plan,{id:true}): box_ids.erase(member)
			else: box_ids[id]=true
	host.select_objects(box_ids)
	cancel()

func _exit_tag(pos:Vector2,direction:Vector2,flights:Array,used:Array)->Vector2:
	var side=direction.orthogonal()
	if side.dot(pos-size*.5)<0.: side=-side
	var options=[direction,side,-side,(direction+side).normalized(),(direction-side).normalized()]
	# Leave the gap between facing stairs open, even when the two labels
	# technically fit. Their leader lines would point through each other.
	for box in flights:
		var diff=box.get_center()-pos
		if diff.length()<90. and diff.dot(direction)>0. and absf(diff.dot(side))<18.:
			options=[side,-side,direction]
			break
	var fallback=pos
	for distance in [31.,54.,78.]:
		for axis in options:
			var target=(pos+axis*distance).clamp(Vector2(18,18),size-Vector2(18,28))
			var rect=Rect2(target-Vector2(17,14),Vector2(34,28))
			if used.any(func(other):return other.intersects(rect)): continue
			fallback=target
			if flights.any(func(box):return box.intersects(rect)): continue
			used.append(rect)
			return target
	used.append(Rect2(fallback-Vector2(17,14),Vector2(34,28)))
	return fallback

func markers():
	hits=[]
	if not host.labels_on: return
	if host.on_ground(): return
	var used=[]
	var flights=[]
	if host.flat_view:
		for r in host.layout.links:
			if r.o.k!="exit" or not host.model.allowed(r.o): continue
			var pts=corners(r.o)
			var bounds=Rect2(pts[0],Vector2.ZERO)
			for pt in pts: bounds=bounds.expand(pt)
			flights.append(bounds.grow(2.))
	for o in host.plan.data.items:
		if o.k!="exit" or not host.model.allowed(o): continue
		var end=P.anchor(o,1)
		var pos=screen(end,host.model.high(o))
		if host.mode==1 or (host.selection.has(o.id) and scale_m<80.) or not Rect2(Vector2.ZERO,size).has_point(pos):
			pos=screen(end,host.model.base(o)+host.plan.top(o)-host.plan.y(o)+3.3)
		if not Rect2(Vector2.ZERO,size).grow(5).has_point(pos): continue
		var d=screen(end+P.axis(o),host.model.high(o))-pos
		var direction=d.normalized()
		if absf(direction.y)<.35: direction=(direction+Vector2(0,signf(end.x+.01))).normalized()
		var target=_exit_tag(pos,direction,flights,used)
		var color=Color("936322")
		draw_line(pos,target,color,1.25,true)
		draw_circle(pos,3.,color)
		var value=str(int(o.get("num",o.id)))
		var marked=host.selection.has(o.id)
		var b=tag(target,value,MARK if marked else Color("ffda82"),Color.WHITE if marked else Color("533914"),Color("b68a3a"),true)
		hits.append([b,o.id])
		if host.mode==0 and host.model.lift(o.to)!=host.model.lift(o.level):
			var q=screen(end,host.model.base(o)+host.plan.top(o)-host.plan.y(o))
			draw_dashed_line(pos,q,Color("98713c",.72),1.4,4.,true,true)
			draw_circle(q,3,Color("936322"))
	if host.model.spread>0 and scale_m>70.:
		for i in host.plan.data.levels.size():
			var level=host.plan.data.levels[i]
			if host.mode==1 and level.outside: continue
			var q=screen(Vector2(0,-6),level.y+host.model.lift(i))
			if q.y>38 and q.y<size.y-45:
				var text=level.name
				var width=host.bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
				tag(Vector2(24+width*.5,q.y),text,Color("f6f8fa",.94),Color("926227" if level.outside else "3d6282"),Color("aebeca"),true)
	for r in host.layout.links:
		if not host.model.allowed(r.o) or r.o.k=="exit" or host.model.spread==0: continue
		var pt=P.anchor(r.o,1)
		var a=screen(pt,host.model.base(r.o)+r.h-r.y)
		var b=screen(pt,host.model.high(r.o))
		draw_dashed_line(a,b,Color("29677f",.56),1.2,4.)
		draw_circle(b,3.,Color("40718a"))
		draw_circle(a,3.,Color("40718a"))

func city_markers():
	var occupied=[]
	var visible_area=Rect2(Vector2.ZERO,size)
	for item in host.plan.data.items:
		if item.k!="station": continue
		if host.selection.has(item.id) and drag=="edit" and triggered: continue
		var center=screen(P.center(item),plane())
		var title="#%d  %s"%[item.id,item.n.left(20)]
		var half=host.bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x*.5+8.
		if visible_area.has_point(center):
			var avoid=[]
			if host.selected==item.id and host.edit_mode=="move":
				for tip in handles(item).values(): avoid.append(Rect2(center,tip-center).abs().grow(14))
			var offset=0 if avoid.is_empty() and not host.selection.has(item.id) else 35
			for shift in [offset,-35,35,88,-112,116,-140]:
				var target=center+Vector2(0,shift)
				var box=Rect2(target-Vector2(half,13),Vector2(half*2,26))
				if not visible_area.encloses(box) or (avoid+occupied).any(func(other): return other.intersects(box)): continue
				occupied.append(box)
				hits.append([tag(target,title,S.BLUE,Color.WHITE,Color.WHITE,true,14),item.id])
				break
	for item in host.plan.data.items:
		if item.k!="station": continue
		for part in item.station.items:
			if part.k!="exit": continue
			var at=screen(City.world_point(item,P.anchor(part,1)),plane())
			if not visible_area.has_point(at): continue
			var bounds=Rect2(at-Vector2(14,13),Vector2(28,26))
			if occupied.any(func(other):return other.intersects(bounds)): continue
			if scale_px()<1.4:
				draw_circle(at,3.,Color("bd750c"))
				continue
			occupied.append(bounds)
			var hit=tag(at,str(int(part.get("num",part.id))),Color("ffda82"),Color("533914"),Color("b68a3a"),true,12)
			hits.append([hit,item.id])

func _draw():
	if not host.initialized: return
	if host.playing:
		var center=size*.5
		draw_circle(center,2.5,Color("23384b"))
		draw_circle(center,1.6,Color.WHITE)
		return
	if hover>=0 and not host.selection.has(hover) and host.plan.by_id.has(hover) and drag=="":
		outline(host.plan.by_id[hover],false)
	markers()
	if host.tool=="station" and not host.pending_station.is_empty():
		outline(host.pending_station,true,true)
		tag(Vector2(size.x*.5,23),"클릭하여 배치    ·    R 회전    ·    Esc 취소",MARK,Color.WHITE)
	elif drag=="box" and triggered:
		draw_rect(box_rect,Color(MARK,.09))
		for id in box_ids:
			if host.model.allowed(host.plan.by_id[id]): outline(host.plan.by_id[id],true,true,true)
		draw_rect(box_rect,MARK,false,1.5)
		var pos=(box_rect.position+Vector2(48,-16)).clamp(Vector2(52,15),size-Vector2(52,15))
		tag(pos,"%d개 선택"%box_ids.size(),MARK,Color.WHITE)
	elif host.selection.size()>1 and host.tool=="":
		var moving=drag=="edit" and triggered
		var turning=moving and grab=="turn"
		var delta=P.center(ghost)-P.center(initial) if moving else Vector2.ZERO
		var pivot=turn_origin() if turning else Vector3.ZERO
		for id in host.selection:
			var item=host.plan.by_id[id]
			if turning:
				item=item.duplicate()
				Connections.turn_piece(item,Vector2(pivot.x,pivot.z),turn_delta)
			outline(item,true,moving,true,delta)
		if moving and not turning:
			tag(Vector2(size.x*.5,23),"%d개   X %+.2f m   Z %+.2f m"%[host.selection.size(),delta.x,delta.y],MARK,Color.WHITE)
	elif not ghost.is_empty() and (triggered or drag=="stamp"):
		outline(ghost,true,true)
	elif host.selected>=0 and host.plan.by_id.has(host.selected) and host.model.allowed(host.plan.by_id[host.selected]):
		outline(host.plan.by_id[host.selected],true)
	if host.edit_mode=="turn" and host.tool=="" and host.selected>=0 and drag!="box":
		draw_turn()
	if host.on_ground() and host.labels_on: city_markers()
	# Camera triad is aligned with the actual station coordinates.
	var center=Vector2(size.x-56,54.)
	for a in [[Vector3.RIGHT,"X",Color("a64e3c")],[Vector3.BACK,"Z",Color("2a6593")],[Vector3.UP,"Y",Color("22836b")]]:
		var direction=Vector2(a[0].dot(cam().basis.x),-a[0].dot(cam().basis.y))
		if direction.length()<.1: continue
		draw_line(center,center+direction*26,a[2],2.,true)
		draw_string(host.bold,center+direction*36+Vector2(-4,4),a[1],0,-1,12,a[2])
	draw_circle(center,3.,S.NOTE)
	var m=1.
	for step in [.5,1.,2.,5.,10.,20.,50.,100.,200.,500.,1000.]:
		m=step
		if step*scale_px()>54.: break
	var pos=Vector2(19,size.y-20)
	var end=pos+Vector2(m*scale_px(),0)
	draw_polyline(PackedVector2Array([pos-Vector2(0,6),pos,end,end-Vector2(0,6)]),S.NOTE,1.8)
	draw_string(host.bold,pos+Vector2(0,-10),String.num(m,1).trim_suffix(".0")+" m",0,-1,12,S.NOTE)
	if host.tool in P.TYPES or host.tool=="spawn":
		var title="플레이 시작점 지정" if host.tool=="spawn" else P.TYPES[host.tool][0]+" 배치"
		tag(Vector2(size.x*.5,23),title+"   ·   "+host.plan.data.levels[host.active].name,MARK,Color.WHITE,Color.TRANSPARENT,true)

func pick(p:Vector2,ignore_tags:=false)->int:
	if not ignore_tags:
		for pair in hits:
			if pair[0].has_point(p): return pair[1]
	if host.flat_view: return floor_plan.pick(intersect(p,plane()))
	var best=-INF
	var id=-1
	var ray=cam().project_ray_normal(p)
	var q=cam().project_ray_origin(p)
	for r in host.layout.parts.values():
		var o=r.o
		if not host.model.allowed(o): continue
		var ys=segment(o)
		var h=ys[0]
		var floorpoint=intersect(p,h)
		if o.k in P.LINKS:
			var f=(ys[1]-ys[0])/r.l
			var den=ray.y-f*r.d.dot(Vector2(ray.x,ray.z))
			if absf(den)<.0001: continue
			var t=(h+(L.local(r,Vector2(q.x,q.z)).y+r.l*.5)*f-q.y)/den
			floorpoint=Vector2(q.x+ray.x*t,q.z+ray.z*t)
			h=q.y+t*ray.y
		var margin=clampf(3./scale_px(),.025,.97)
		if not L.contains(r,floorpoint,margin):
			if not (o.k in P.SOLID or o.k=="train"): continue
			# A ray can enter a tall object through a side, below its top face.
			var top=L.local(r,floorpoint)
			var extent=Vector3(r.w*.5+margin,o.h+.09,r.l*.5+margin)
			var bounds=AABB(-extent,Vector3(extent.x*2.,extent.y,extent.z*2.))
			var dir=Vector2(ray.x,ray.z)
			var hit=bounds.intersects_ray(Vector3(top.x,0,top.y),Vector3(dir.dot(r.u),ray.y,dir.dot(r.d)))
			if hit==null: continue
			h+=hit.y
			floorpoint=intersect(p,h)
		var score=h+(.15 if L.contains(r,floorpoint) else 0.)
		if o.k in P.LINKS: score+=.45
		if score>best:
			best=score
			id=o.id
	return id

func snap(p:Vector2,except:int=-1)->Vector2:
	if not host.snap_on or Input.is_key_pressed(KEY_SHIFT): return p
	var q=p.snapped(Vector2.ONE*host.step)
	var dist=clampf(10./scale_px(),.06,1.4)
	for r in host.layout.parts.values():
		if r.o.id==except or not host.model.allowed(r.o): continue
		if r.o.level!=host.active and r.o.to!=host.active: continue
		for v in [r.c-r.d*r.l*.5,r.c+r.d*r.l*.5,r.c+r.u*r.w*.5,r.c-r.u*r.w*.5]:
			if p.distance_to(v)<dist:
				dist=p.distance_to(v)
				q=v
	return q

func cancel():
	if drag in ["pan","box","edit"]: mouse_default_cursor_shape=CURSOR_ARROW
	drag=""
	box_ids={}
	additive=false
	grab=""
	turn_delta=0.
	hover=-1
	ghost={}
	triggered=false
	queue_redraw()

func _gui_input(e):
	if not host.initialized or host.playing: return
	if e is InputEventMouseMotion:
		_motion(e)
	elif e is InputEventMouseButton:
		var p=e.position
		if e.pressed:
			var f=get_viewport().gui_get_focus_owner()
			if f: f.release_focus()
			if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
				var pivot=plane()
				if host.selected>=0: pivot=host.model.base(host.plan.by_id[host.selected])
				elif hover>=0 and host.plan.by_id.has(hover): pivot=host.model.base(host.plan.by_id[hover])
				var a=intersect(p,pivot)
				scale_m=clampf(scale_m*(.835 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1976),4.,50000. if host.on_ground() else 6500.)
				refresh()
				focus=Model.world(intersect(size*.5,pivot),pivot)+Model.world(a-intersect(p,pivot),0.)
				refresh()
			elif e.button_index in [MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_RIGHT] or (e.button_index==MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SPACE)):
				cancel()
				drag="orbit" if e.button_index==MOUSE_BUTTON_RIGHT else "pan"
				start_mouse=p
				prev_mouse=p
			elif e.button_index==MOUSE_BUTTON_LEFT:
				_press(p,e.double_click,e.ctrl_pressed)
		elif e.button_index==MOUSE_BUTTON_LEFT and drag=="box":
			_finish_box(p)
		elif e.button_index==MOUSE_BUTTON_LEFT and drag in ["draw","edit"]:
			_release(p,e.shift_pressed,e.ctrl_pressed)
		elif drag in ["background","pan"] and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
			_pan_to(p)
			if drag=="background": host.select_object(-1)
			cancel()
		elif drag=="orbit" and e.button_index==MOUSE_BUTTON_RIGHT:
			var click=not triggered and p.distance_to(start_mouse)<=DRAG_THRESHOLD
			cancel()
			if click and host.tool=="":
				var id=pick(p)
				if id<0 or host.selection.has(id) or handle_at(p)!="":
					host.show_context(p,host.selection.has(id) or handle_at(p)!="")
		accept_event()

func _press(p:Vector2,double:bool,ctrl:=false):
	cancel()
	start_mouse=p
	prev_mouse=p
	if host.tool=="station":
		host.place_pending(snap(intersect(p,plane())))
		return
	if host.tool=="spawn":
		var id=pick(p,true)
		if id<0: host.hint("바닥 위를 클릭하세요."); return
		host.begin_play(id,intersect(p,host.model.base(host.plan.by_id[id])))
		return
	if host.tool in P.TYPES:
		work_y=plane()
		start_plan=snap(intersect(p,work_y))
		ghost=host.stamp(host.tool,start_plan)
		if ghost.is_empty(): return
		drag="draw"
		return
	var id=host.selected
	grab=handle_at(p)
	if ctrl and grab=="":
		drag="box"
		additive=true
		return
	if grab=="":
		id=pick(p)
		if id<0:
			drag="background" if host.drag_mode=="pan" else "box"
			return
		if double and host.plan.by_id[id].k=="station":
			host.open_scope(id)
			return
		if double or host.edit_mode=="turn":
			host.select_object(id,double)
			return
		if not host.selection.has(id): host.select_object(id)
		grab="move"
	initial=host.plan.by_id[id].duplicate()
	ghost=initial.duplicate()
	work_y=host.model.base(initial)
	start_plan=intersect(p,work_y)
	drag="edit"

func _pan_to(p:Vector2):
	if drag=="background":
		if p.distance_to(start_mouse)<=DRAG_THRESHOLD: return
		drag="pan"
		prev_mouse=start_mouse
	if p==prev_mouse: return
	mouse_default_cursor_shape=CURSOR_MOVE
	focus+=Model.world(intersect(prev_mouse,plane())-intersect(p,plane()),0.)
	refresh()

func _motion(e):
	var p=e.position
	if drag in ["background","pan"]:
		_pan_to(p)
	elif drag=="box":
		_box_to(p)
	elif drag=="orbit":
		if not triggered and p.distance_to(start_mouse)<=DRAG_THRESHOLD: return
		triggered=true
		var delta=p-prev_mouse
		yaw-=delta.x*.008
		if not host.flat_view: elevation=clampf(elevation+delta.y*.006,.10,PI*.5)
		refresh()
	elif drag in ["draw","edit"]:
		_preview(p,e.shift_pressed,e.ctrl_pressed)
	else:
		if host.tool=="station":
			P.shift(host.pending_station,snap(intersect(p,plane())))
			queue_redraw()
		if host.tool in P.TYPES:
			var obj=host.stamp(host.tool,snap(intersect(p,plane())),true)
			if not obj.is_empty():
				ghost=obj
				drag="stamp"
				queue_redraw()
		var id=pick(p)
		if id!=hover:
			hover=id
			queue_redraw()
		var grip=handle_at(p)
		if grip=="turn": mouse_default_cursor_shape=CURSOR_POINTING_HAND
		elif grip!="" and host.edit_mode=="move": mouse_default_cursor_shape=CURSOR_MOVE
		elif grip!="":
			var poly=corners(host.plan.by_id[host.selected])
			var i=["begin","wide","end","narrow"].find(grip)
			var normal=(poly[(i+1)%4]-poly[i]).orthogonal()
			var direction=posmod(roundi(normal.angle()/(PI*.25)),4)
			mouse_default_cursor_shape=[CURSOR_HSIZE,CURSOR_BDIAGSIZE,CURSOR_VSIZE,CURSOR_FDIAGSIZE][direction]
		elif host.tool in P.TYPES or host.tool=="spawn": mouse_default_cursor_shape=CURSOR_CROSS
		elif host.selection.has(id) and host.edit_mode!="turn": mouse_default_cursor_shape=CURSOR_MOVE
		else: mouse_default_cursor_shape=CURSOR_POINTING_HAND if id>=0 else CURSOR_ARROW
	prev_mouse=p
	status_pos=intersect(p,plane())
	host.update_status()

func _preview(p,shift:bool,ctrl:bool):
	if p.distance_to(start_mouse)>DRAG_THRESHOLD: triggered=true
	if not triggered: return
	var q=intersect(p,work_y)
	if drag=="draw":
		var v=snap(q)
		if ghost.k=="hall":
			ghost.w=maxf(1.,absf(v.x-start_plan.x))
			ghost.l=maxf(1.,absf(v.y-start_plan.y))
			P.shift(ghost,(v+start_plan)*.5)
		elif ghost.k in ["pillar","gate"]:
			P.shift(ghost,v)
		else:
			v=straight(start_plan,v)
			P.segment(ghost,start_plan,v)
	elif grab=="turn":
		var pivot=turn_origin()
		var c=screen(Vector2(pivot.x,pivot.z),pivot.y)
		if p.distance_to(c)<6.: return
		turn_delta=-rad_to_deg((start_mouse-c).angle_to(p-c))
		if not shift and (ctrl or host.snap_on):
			turn_delta=snappedf(turn_delta,45. if ctrl else 5.)
		if host.selection.size()==1:
			ghost=initial.duplicate()
			Connections.turn_piece(ghost,Vector2(pivot.x,pivot.z),turn_delta)
	elif grab in ["move","axis_x","axis_z"]:
		if grab=="axis_x": q.y=start_plan.y
		if grab=="axis_z": q.x=start_plan.x
		var c=P.center(initial)+q-start_plan
		var docked=c
		if host.snap_on and not shift:
			docked=P.center(initial)+(q-start_plan).snapped(Vector2.ONE*host.step)
			if initial.k=="exit" and host.selection.size()==1:
				docked=Connections.snap_exit(host.plan,initial,docked,clampf(12./scale_px(),.39,1.2),grab)
		P.shift(ghost,docked)
	elif not shift and grab in ["begin","end"] and (initial.k=="passage" or ctrl):
		# Passage ends can bend at a joint. Keep the far endpoint on its anchor.
		var s=1. if grab=="end" else -1.
		var a=P.anchor(initial,-s)
		var v=snap(P.anchor(initial,s)+q-start_plan,initial.id)
		v=straight(a,v,ctrl)
		ghost=initial.duplicate()
		if s>0: P.segment(ghost,a,v)
		else: P.segment(ghost,v,a)
		host.sizing(ghost)
		P.shift(ghost,a+P.axis(ghost)*s*ghost.l*.5)
	else:
		# Project the pull onto the chosen edge normal. Shift the centre
		# by half the actual size change, including snap and size limits.
		var side=grab in ["wide","narrow"]
		var dim="w" if side else "l"
		var normal=P.right(initial) if side else P.axis(initial)
		if grab in ["narrow","begin"]: normal=-normal
		var amount=(q-start_plan).dot(normal)
		if host.snap_on and not shift:
			amount=snappedf(amount,host.step)
		ghost=initial.duplicate()
		ghost[dim]=initial[dim]+amount
		host.sizing(ghost)
		P.shift(ghost,P.center(initial)+normal*(ghost[dim]-initial[dim])*.5)
	queue_redraw()

func straight(a:Vector2,b:Vector2,ctrl:=false)->Vector2:
	var delta=b-a
	if ctrl or Input.is_key_pressed(KEY_CTRL):
		return a+Vector2.from_angle(snappedf(delta.angle(),PI/4))*delta.length()
	if host.snap_on and not Input.is_key_pressed(KEY_SHIFT):
		if absf(delta.x)<.07*absf(delta.y): b.x=a.x
		if absf(delta.y)<.07*absf(delta.x): b.y=a.y
	return b

func _release(p,shift:bool,ctrl:bool):
	_preview(p,shift,ctrl)
	if grab=="turn":
		if triggered: host.turn_selection(turn_delta)
	elif drag=="edit" and host.selection.size()>1:
		if triggered: host.move_selection(P.center(ghost)-P.center(initial))
		elif grab=="move": host.select_object(initial.id)
	elif drag=="draw" or triggered:
		host.commit_shape(ghost,drag=="draw")
	cancel()
