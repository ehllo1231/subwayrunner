extends RefCounted
## Geometry kernel. Both the editor and the runtime consume this exact deck plan.
const P=preload("res://editor/plan.gd")
const EPS=.002
var plan
var decks=[]
var links=[]
var solids=[]
var parts={}
var walls=[]
var warnings=[]
var spatial={}
var drawing_only=false

var avatar
var standing=0.
const EYE=1.62
const R=.22
const CELL=10.
const PLATFORM_HEIGHT=4.20
const HALL_HEIGHT=3.90
const SLAB=.21
const FIXTURE_DROP=.15
const HEAD=.16

static func ceiling_height(o)->float:
	return PLATFORM_HEIGHT if o.k in ["platform","train"] else HALL_HEIGHT

static func rect(c:Vector2,u:Vector2,d:Vector2,w:float,l:float)->PackedVector2Array:
	u*=w*.5
	d*=l*.5
	return PackedVector2Array([c-u-d,c+u-d,c+u+d,c-u+d])

static func local(r,p:Vector2)->Vector2:
	var v=p-r.c
	return Vector2(r.u.dot(v),r.d.dot(v))

static func contains(r,p:Vector2,margin:=0.0)->bool:
	var v=p-r.c
	return absf(v.dot(r.u))<=r.w*.5+margin and absf(v.dot(r.d))<=r.l*.5+margin

static func bounds(r)->Rect2:
	var size:Vector2=r.u.abs()*r.w+r.d.abs()*r.l
	return Rect2(r.c-size*.5,size)

static func record(o,p:Vector2,d:Vector2,w:float,l:float,y:float,h:float):
	return {"o":o,"c":p,"u":Vector2(d.y,-d.x),"d":d,"w":w,"l":l,"y":y,"h":h}

func _init(source,for_game:=false,flat:=false):
	plan=source
	drawing_only=flat and not for_game
	for o in plan.data.items:
		var r=record(o,P.center(o),P.axis(o),o.w,o.l,plan.y(o),plan.top(o))
		parts[o.id]=r
		# City footprints are editing handles, never collision boxes.
		if o.k=="station": continue
		if o.k in P.LINKS:
			links.append(r)
			if r.h-r.y<.08 or r.h-r.y>r.l*.94: warnings.append([o.id,"층 높이와 경사를 확인하세요"])
		elif o.k in P.FLAT:
			decks.append(r)
		else: _solid(r)
	# Small floor patches at bent passage joints close the V-shaped outside corner.
	var ends={}
	for r in decks.duplicate():
		if r.o.k!="passage": continue
		for s in [-1.,1.]:
			var pt=r.c+r.d*s*r.l*.5
			var key=Vector3i(roundi(pt.x*50),roundi(r.y*50),roundi(pt.y*50))
			var j=ends.get(key)
			if j!=null and absf(j.d.dot(r.d))<.99999:
				var w=minf(r.w,j.w)*.90
				var elbow=record(r.o,pt,r.d,w,w,r.y,r.y)
				elbow.joint=true
				decks.append(elbow)
			ends[key]=r
	# 2D uses editable footprints and the same connection warnings. Wait for
	# 3D or play mode before clipping decks, building walls and train interiors.
	if drawing_only:
		for r in links: _flight(r)
		return
	# The top pavement is cut for each flight, never the floor beneath it.
	var baked=[]
	for r in decks:
		var polygons=[rect(r.c,r.u,r.d,r.w,r.l)]
		var area=bounds(r)
		for b in links:
			if absf(r.y-b.h)<.035 and area.intersects(bounds(b)):
				polygons=subtract(polygons,b)
		for b in baked:
			if absf(r.y-b.y)<.035 and area.intersects(bounds(b)):
				polygons=subtract(polygons,b)
		r.polys=polygons
		baked.append(r)
		_edges(r)
		if r.o.k=="train": _car(r)
	for r in links: _flight(r)
	if for_game:
		for r in decks: _insert(r,0)
		for r in links: _insert(r,1)
		for r in solids: _insert(r,2)

# Clip by the four half planes in order, retaining disjoint convex fragments.
# This also handles a hole entirely inside a polygon, with no triangulation bridge.
static func subtract(polys,b)->Array:
	var result=[]
	for poly in polys:
		var remaining=poly
		for normal in [b.u,-b.u,b.d,-b.d]:
			var half=(b.w if absf(normal.dot(b.u))>.5 else b.l)*.5
			var kept=PackedVector2Array()
			var piece=PackedVector2Array()
			var a=remaining[-1]
			var da=(a-b.c).dot(normal)-half
			for v in remaining:
				var dv=(v-b.c).dot(normal)-half
				if (dv>0)!=(da>0):
					var crosspoint=a.lerp(v,da/(da-dv))
					kept.append(crosspoint)
					piece.append(crosspoint)
				if dv<=0: kept.append(v)
				else: piece.append(v)
				a=v
				da=dv
			if piece.size()>=3: result.append(piece)
			remaining=kept
			if remaining.size()<3: break
	return result

# Parametric interval along [0,length] where a ray lies inside a neighbour.
static func span(r,p:Vector2,dir:Vector2,length:float)->Vector2:
	var lo=0.
	var hi=length
	var q=local(r,p)
	var v=Vector2(dir.dot(r.u),dir.dot(r.d))
	var size=Vector2(r.w,r.l)*.5
	for i in 2:
		if absf(v[i])<.000001:
			if absf(q[i])>size[i]+EPS: return Vector2.ZERO
		else:
			var a=(-size[i]-q[i])/v[i]
			var b=(size[i]-q[i])/v[i]
			lo=maxf(lo,minf(a,b))
			hi=minf(hi,maxf(a,b))
	return Vector2(lo,hi) if hi>lo+EPS else Vector2.ZERO

static func trim(lines:Array,hit:Vector2)->Array:
	if hit==Vector2.ZERO: return lines
	var out=[]
	for v in lines:
		if hit.x>v.x+EPS: out.append(Vector2(v.x,minf(v.y,hit.x)))
		if hit.y<v.y-EPS: out.append(Vector2(maxf(v.x,hit.y),v.y))
	return out

func _edges(r):
	var corners=rect(r.c,r.u,r.d,r.w,r.l)
	for i in 4:
		var start=corners[i]
		var delta=corners[(i+1)%4]-start
		var length=delta.length()
		var d=delta/length
		var normal=Vector2(d.y,-d.x)
		var runs=[Vector2(0,length)]
		var sample=start+normal*.008
		for other in decks:
			if is_same(r,other) or absf(other.y-r.y)>.035: continue
			runs=trim(runs,span(other,sample,d,length))
			if runs.is_empty(): break
		for b in links:
			if minf(absf(b.y-r.y),absf(b.h-r.y))>.035: continue
			runs=trim(runs,span(b,sample,d,length))
		for v in runs:
			if v.y-v.x<.01: continue
			var c=start+d*(v.x+v.y)*.5
			var street=plan.outside(r.o)
			var segment=record(r.o,c+normal*.065,d,.13,v.y-v.x,r.y,r.y+(8.4 if street else ceiling_height(r.o)))
			segment.street=street
			walls.append(segment)
			solids.append(segment)

func _solid(r):
	if r.o.k!="gate":
		solids.append(r)
		return
	var count=clampi(roundi((r.w-.3)/1.08),1,50)
	r.lanes=count
	if r.o.get("transfer_end",false):
		# Closed lane rail at the entrance keeps the player back from the sign.
		var rail=record(r.o,r.c-r.d*r.l*.46,r.d,r.w,.12,r.y,r.y+1.3)
		rail.transfer_rail=true
		solids.append(rail)
		var barrier=record(r.o,r.c+r.d*r.l*.24,r.d,r.w,.16,r.y,r.y+HALL_HEIGHT)
		barrier.transfer_end=true
		solids.append(barrier)
	for i in count+1:
		solids.append(record(r.o,r.c+r.u*(r.w-.3)*(float(i)/count-.5),r.d,.30,r.l,r.y,r.h))

static func standard_train(o)->bool:
	return absf(o.l-118.8)<.001 and absf(o.w-3.64)<.001

func _car(r):
	r.doors=clampi(roundi(r.l/4.95),1,120)
	if standard_train(r.o): return
	var pitch=r.l/r.doors
	var gap=minf(pitch*.63,1.38)
	for side in [-1,1]:
		var center=r.c+r.u*side*(r.w*.5-.065)
		for j in range(r.doors+1):
			var pos=float(j)*pitch-r.l*.5
			var len=pitch-gap
			if j in [0,r.doors]:
				len*=.5
				pos+=len*.5 if j==0 else -len*.5
			solids.append(record(r.o,center+r.d*pos,r.d,.13,len,r.y,r.h))
		solids.append(record(r.o,r.c+r.d*side*(r.l*.5-.07),r.d,r.w,.14,r.y,r.h))

func _flight(r):
	r.slope=true
	var lo=r.c-r.d*r.l*.5
	var hi=r.c+r.d*r.l*.5
	var bottom=false
	var upper=false
	for d in decks:
		if absf(d.y-r.y)<.035 and contains(d,lo-r.d*.08): bottom=true
		if absf(d.y-r.h)<.035 and contains(d,hi+r.d*.08): upper=true
	if not bottom: warnings.append([r.o.id,"아래쪽에 연결된 바닥이 없습니다"])
	if not upper: warnings.append([r.o.id,"위쪽에 연결된 바닥이 없습니다"])
	r.bottom=bottom
	r.upper=upper

static func profile(r,t:float,x:=0.)->float:
	var k=r.o.k
	var f=clampf(t,0.,1.)
	if k=="escalator" or (r.o.get("mixed",false) and x<-.70):
		f=clampf((t-.11)/.78,0.,1.)
	elif r.l>4.:
		f=.5*(clampf((t-.03)/.42,0.,1.)+clampf((t-.55)/.42,0.,1.))
	return lerpf(r.y,r.h,f)

func _insert(r,type:int):
	var b=bounds(r).grow(.7)
	for x in range(floori(b.position.x/CELL),floori(b.end.x/CELL)+1):
		for z in range(floori(b.position.y/CELL),floori(b.end.y/CELL)+1):
			var key=Vector2i(x,z)
			if not spatial.has(key): spatial[key]=[[],[],[]]
			spatial[key][type].append(r)

func cell(p:Vector2):
	return spatial.get(Vector2i(floori(p.x/CELL),floori(p.y/CELL)),[[],[],[]])

func _floor(p:Vector2,near:float)->float:
	var regions=cell(p)
	var ground=INF
	for r in regions[1]:
		if near<minf(r.y,r.h)-.25 or near>maxf(r.y,r.h)+.25: continue
		if not contains(r,p,R): continue
		var q=local(r,p)
		var t=q.y/r.l+.5
		if t<0. and absf(near-r.y)<.15: continue
		if t>1. and absf(near-r.h)<.15: continue
		if absf(q.x)>r.w*.5-R-.105: return INF
		if r.o.k=="escalator" and r.w>2.5 and absf(q.x)<.35: return INF
		if r.o.get("mixed",false) and absf(q.x+.7)<.34: return INF
		var value=profile(r,t,q.x)
		if absf(value-near)>.2: return INF
		ground=value
		break
	if not is_finite(ground):
		for r in regions[0]:
			if absf(r.y-near)<.16 and contains(r,p,.0004):
				ground=r.y
				break
	if not is_finite(ground): return INF
	for train in regions[0]:
		if train.o.k!="train" or not standard_train(train.o) or absf(train.y-ground)>.05: continue
		var v=local(train,p)
		if absf(v.y)<=train.l*.5+R and absf(v.x)<=train.w*.5+R:
			if not preload("res://station/walk.gd").inside_train(v.x+6.02,v.y) and v.x> -2.08: return INF
	for r in regions[2]:
		if r.y>ground+.28 or r.h<ground+.01: continue
		if contains(r,p,R):
			if avatar!=null and r.h<=ground+standing+avatar.height+.015: continue
			return INF
	return ground

func support(p:Vector2,ground:float)->float:
	var rise=0.
	if avatar==null: return rise
	for r in cell(p)[2]:
		if r.y>ground+.28 or r.h<=ground+.01 or not contains(r,p,R): continue
		if r.h<=ground+standing+avatar.height+.015:
			rise=maxf(rise,r.h-ground)
	return rise

func jump_room(eye:Vector3)->float:
	var p=Vector2(eye.x,eye.z)
	var room=INF
	for r in cell(p)[0]:
		if r.y>eye.y and contains(r,p):
			var hole=false
			for b in cell(p)[1]:
				if absf(b.h-r.y)<.035 and contains(b,p): hole=true
			if not hole: room=minf(room,maxf(0.,r.y-eye.y-.35))
		if contains(r,p) and r.y<=eye.y-EYE+.09 and eye.y-r.y<ceiling_height(r.o):
			if r.o.k=="train": room=minf(room,.16)
			elif not plan.outside(r.o):
				var open=false
				for b in cell(p)[1]:
					if absf(b.y-r.y)<.035 and contains(b,p): open=true
				if not open: room=minf(room,maxf(0.,r.y+ceiling_height(r.o)-FIXTURE_DROP-eye.y-HEAD))
	return room

func move(eye:Vector3,delta:Vector3)->Vector3:
	var p=Vector2(eye.x,eye.z)
	var step=Vector2(delta.x,delta.z)
	if step.is_zero_approx(): return eye
	var count=ceili(step.length()/.055)
	step/=float(count)
	var ground=eye.y-EYE-standing
	for i in count:
		var h=_floor(p+step,ground)
		if absf(h-ground)<.11:
			ground=h
			p+=step
			continue
		for v in [Vector2(step.x,0),Vector2(0,step.y)]:
			h=_floor(p+v,ground)
			if absf(h-ground)<.11:
				p+=v
				ground=h
	var next=support(p,ground)
	if next<standing-.04 and avatar!=null and not avatar.airborne:
		avatar.airborne=true
		avatar.vy=0.
	standing=next
	return Vector3(p.x,ground+EYE+standing,p.y)

# Shared starting position and orientation for the game and editor playtest.
func start_pose(id:=-1,point=null,level:=-1)->Dictionary:
	if id<0 and level<0:
		for r in decks:
			if r.o.k=="platform":
				id=r.o.id
				point=r.c+r.u*minf(2.2,r.w*.3)+r.d*minf(2.475,r.l*.2)
				break
	if id<0:
		for r in decks:
			if level<0 or r.o.level==level: id=r.o.id; break
	var o=plan.by_id.get(id)
	if o and o.k=="platform" and point==null and not plan.city_starts.is_empty():
		point=P.center(o)+P.right(o)*minf(2.2,o.w*.3)+P.axis(o)*minf(2.475,o.l*.2)
	if o and o.k=="exit" and point==null:
		point=P.anchor(o,-1)-P.axis(o)*1.45
	if o and o.get("transfer_end",false) and point==null:
		point=P.anchor(o,-1)-P.axis(o)*5.
	var eye=spawn(id,point)
	var yaw=deg_to_rad(o.a)+PI if o else 0.
	if o and o.k=="platform":
		for train in decks:
			if train.o.k!="train" or train.o.level!=o.level or absf(train.d.dot(P.axis(o)))<=.99: continue
			yaw=deg_to_rad(o.a)-signf((train.c-P.center(o)).dot(P.right(o)))*PI*.5
			break
	return {"eye":eye,"yaw":yaw}

func spawn(id:int,point=null)->Vector3:
	var order=[]
	if parts.has(id): order.append(parts[id])
	order.append_array(decks)
	for r in order:
		var base=r.c if point==null or r.o.id!=id else point
		for i in 145:
			var radius=.55*ceili(i/12.)
			var p=base+Vector2.from_angle(i*TAU/12.)*radius
			var y=r.y
			if r.has("slope"): y=profile(r,local(r,p).y/r.l+.5,local(r,p).x)
			var h=_floor(p,y)
			if is_finite(h): return Vector3(p.x,h+EYE,p.y)
	return Vector3.INF
