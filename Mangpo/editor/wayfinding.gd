extends RefCounted
## Build once per playable map. Grid coordinates are world X/Z, keyed by floor elevation.
const L=preload("res://editor/layout.gd")
const P=preload("res://editor/plan.gd")
const SHORT_APPROACH=12.0 # Metres between a straight-ahead arrow and a stair marker.
var layout
var boards=[]
var _decks=[]
var _graph=AStar3D.new()
var _cells={}
var _targets={}
var _distance=PackedInt32Array()
var _step=.5
var _extent=Rect2()

func generate(live)->Array:
	layout=live
	boards=[]
	var levels={}
	for r in live.links:
		if r.o.k!="exit" or not r.bottom or not r.upper or int(r.o.get("num",0))<=0: continue
		if not levels.has(r.o.level): levels[r.o.level]=[]
		levels[r.o.level].append(r)
	for level in levels:
		_floor(level,levels[level])
	return boards

func _floor(level:int,exits:Array):
	_decks=[]
	_graph.clear()
	_cells.clear()
	_targets.clear()
	var area=0.
	for r in layout.decks:
		if r.o.level!=level or layout.plan.outside(r.o) or r.o.k=="train": continue
		var bounds=L.bounds(r)
		_extent=bounds if _decks.is_empty() else _extent.merge(bounds)
		_decks.append(r)
		area+=bounds.get_area()
	if _decks.is_empty(): return
	# Bound the sampling work on oversized user maps. No per-frame navigation.
	_step=maxf(.5,sqrt(area/40000.))
	for r in _decks: _paint(r,false)
	for r in layout.solids:
		if r.o.level==level: _paint(r,true)
	for r in layout.links:
		if r.o.level==level: _paint(r,true)
		if r.o.to==level: _paint(r,true,r.h)
	_connect_cells()
	for r in layout.links:
		if r.o.level!=level or r.o.to!=level or not r.bottom or not r.upper: continue
		var a=_near(P.anchor(r.o,-1)-r.d*.55,r.y)
		var b=_near(P.anchor(r.o,1)+r.d*.55,r.h)
		if a>=0 and b>=0: _graph.connect_points(a,b)
	for r in exits:
		var foot=P.anchor(r.o,-1)
		var id=_near(foot-r.d*.7,r.y)
		if id<0: continue
		var n=int(r.o.num)
		_targets[n]=id
	if _targets.is_empty(): return
	var starts=[]
	for o in layout.plan.data.items:
		if o.k!="gate" or o.level!=level or o.get("transfer_end",false): continue
		var gate=layout.parts[o.id]
		var point=gate.c+gate.d*(gate.l*.5+1.3)
		var start=_near(point,gate.y)
		if start<0: continue
		if _decision(point,gate.y,gate.d,"gate",gate.w): starts.append(start)
	var has_gates=not starts.is_empty()
	for r in layout.links:
		if r.o.to!=level or r.o.level==level or r.o.k=="exit" or not r.upper: continue
		var landing=P.anchor(r.o,1)+r.d*1.35
		var id=_near(landing,r.h)
		if id<0: continue
		if has_gates:
			if _to_gates(r,landing,id,starts): _platform(r)
		else:
			starts.append(id)
			if _decision(landing,r.h,r.d,"gate",r.w): _platform(r)
	if starts.is_empty():
		for r in _decks:
			if r.o.k!="hall": continue
			starts.append(_near(r.c,r.y))
			_decision(r.c,r.y,r.d,"gate",r.w)
			break
	_from_entrances(starts)
	for r in _decks:
		if r.o.k=="hall": _openings(r)
	for r in _decks:
		if r.o.k=="passage" and not r.has("joint") and not r.o.has("owner"): _openings(r)
	_pair_gates()
	# Reserve the best positions for multi-exit signs before filling in the
	# confirmations. Shortening a passage must never displace its fork sign.
	for r in exits:
		var n=int(r.o.num)
		if not _targets.has(n): continue
		var marker=P.anchor(r.o,-1)-r.d*1.65
		if not _marked_ahead(marker,r,n):
			_place(marker,r.y,r.d,[[],[n],[]],"exit",minf(r.w-.2,2.5))

func _marked_ahead(marker:Vector2,r,n:int)->bool:
	for board in boards:
		if board.kind not in ["gate","branch","door"] or absf(board.y-r.y)>.035: continue
		var facing=board.d.dot(r.d)
		if absf(facing)<.95 or (facing<0. and not board.has("back")): continue
		var groups=board.groups if facing>0. else board.back
		if groups[1]!=[n]: continue
		var delta=marker-board.p
		if delta.dot(r.d)<=0. or delta.length()>SHORT_APPROACH or absf(delta.cross(r.d))>r.w*.5: continue
		# Require an unobstructed approach on this floor. Keep the final number
		# when a wall, pillar or bend separates it from the earlier arrow.
		var steps=ceili(delta.length()/_step)
		var clear=true
		for i in range(1,steps):
			var p=board.p+delta*(float(i)/steps)
			if not _cells.has(_key(p,r.y)):
				clear=false
				break
		if clear: return true
	return false

func _to_gates(r,landing:Vector2,id:int,starts:Array):
	var best=PackedVector3Array()
	for gate in starts:
		var path=_graph.get_point_path(id,gate)
		if path.size()>=2 and (best.is_empty() or path.size()<best.size()): best=path
	if best.is_empty(): return false
	var next=best[mini(best.size()-1,roundi(3.5/_step))]
	var offset=Vector2(next.x,next.z)-landing
	var side=r.d.cross(offset)
	var turn=int(signf(side)) if absf(side)>.55 else 0
	var groups=[[],[],[]]
	groups[turn+1].append(0) # A common exit arrow before the numbered split.
	for ahead in [3.1,2.,1.]:
		var p=landing+r.d*ahead
		if not _cells.has(_key(p,r.h)): continue
		var sign_board=_place(p,r.h,r.d,groups,"landing",r.w)
		if sign_board!=null and r.o.k=="escalator" and r.w>2.5:
			sign_board.center_arrow=true
		break
	return true

# A small, unnumbered cue at the entrance to a flight that reaches the exits.
func _platform(flight):
	if not flight.bottom: return
	var p=P.anchor(flight.o,-1)-flight.d*1.1
	for floor in layout.cell(p)[0]:
		if floor.o.k!="platform" or absf(floor.y-flight.y)>.035 or not L.contains(floor,p): continue
		var right=Vector2(-flight.d.y,flight.d.x)
		var side=0.
		for train in layout.decks:
			if train.o.k!="train" or absf(train.y-floor.y)>.035: continue
			var shift=(train.c-floor.c).dot(right)
			if absf(shift)<(floor.w+train.w)*.5+.4:
				side=signf(shift)
				break
		# Keep the caption clear of the row of columns down the island centre.
		if side==0.: side=signf((floor.c-flight.c).dot(right))
		if side==0.: side=1.
		var shifted=p+right*side*minf(1.83,flight.w*.53)
		if L.contains(floor,shifted,-1.): p=shifted
		if not L.contains(floor,p,-1.) or _occupied(p,flight.y,flight.d): return
		boards.append({"p":p,"y":flight.y,"d":flight.d,"groups":[[],[0],[]],"kind":"platform","width":3.2})
		return

# Opposite gates sharing a narrow aisle use two faces of one suspended board.
func _pair_gates():
	for a in boards.duplicate():
		if a.kind!="gate" or a.has("back") or not boards.has(a): continue
		for b in boards:
			if b.kind!="gate" or b.has("back") or b.d.dot(a.d)>-.99 or absf(a.y-b.y)>.02: continue
			var delta=b.p-a.p
			if absf(delta.cross(a.d))>.2 or delta.dot(a.d)<=0. or delta.length()>5.: continue
			var center=a.p.lerp(b.p,.5)
			if not _cells.has(_key(center,a.y)): continue
			a.p=center
			a.width=minf(a.width,b.width)
			a.back=b.groups
			boards.erase(b)
			break

func _key(p:Vector2,y:float)->Vector3i:
	return Vector3i(roundi(p.x/_step),roundi(y*100),roundi(p.y/_step))

func _paint(r,blocked:bool,height:=INF):
	var pad=L.R if blocked else 0.
	var rect=L.bounds(r).grow(pad*1.42).intersection(_extent)
	if not rect.has_area(): return
	var y=r.y if height==INF else height
	var key=_key(Vector2.ZERO,y)
	for x in range(ceili(rect.position.x/_step),floori(rect.end.x/_step)+1):
		key.x=x
		for z in range(ceili(rect.position.y/_step),floori(rect.end.y/_step)+1):
			key.z=z
			if not L.contains(r,Vector2(x,z)*_step,pad): continue
			if blocked: _cells.erase(key)
			else: _cells[key]=0

func _connect_cells():
	var index=0
	for k in _cells:
		_cells[k]=index
		_graph.add_point(index,Vector3(k.x*_step,k.y*.01,k.z*_step))
		index+=1
	for k in _cells:
		for shift in [Vector3i.RIGHT,Vector3i.BACK,Vector3i(1,0,1),Vector3i(-1,0,1)]:
			if not _cells.has(k+shift): continue
			if shift.x and shift.z and (not _cells.has(k+Vector3i.BACK) or not _cells.has(k+Vector3i(shift.x,0,0))): continue
			_graph.connect_points(_cells[k],_cells[k+shift])

func _near(at:Vector2,y:float)->int:
	var k=_key(at,y)
	if _cells.has(k): return _cells[k]
	var id=-1
	var best=.9
	for x in range(-2,3):
		for z in range(-2,3):
			var c=k+Vector3i(x,0,z)
			if not _cells.has(c): continue
			var d=at.distance_to(Vector2(c.x,c.z)*_step)
			if d<best:
				best=d
				id=_cells[c]
	return id

# Distance from the public side of the gates. Avoid posting an entire list
# of exits that would first send the pedestrian back to the concourse.
func _from_entrances(starts:Array):
	_distance.resize(_cells.size())
	_distance.fill(-1)
	var queue=PackedInt32Array()
	for id in starts:
		if id<0: continue
		_distance[id]=0
		queue.append(id)
	var i=0
	while i<queue.size():
		var id=queue[i]
		i+=1
		for neighbor in _graph.get_point_connections(id):
			if _distance[neighbor]>=0: continue
			_distance[neighbor]=_distance[id]+1
			queue.append(neighbor)

# Find shared open spans, including a T that joins midway along a corridor.
func _openings(r):
	var corners=L.rect(r.c,r.u,r.d,r.w,r.l)
	for i in 4:
		var start=corners[i]
		var line=corners[(i+1)%4]-start
		var length=line.length()
		var d=line/length
		var out=Vector2(d.y,-d.x)
		for other in _decks:
			if is_same(r,other) or absf(other.y-r.y)>.035: continue
			var gap=L.span(other,start+out*.05,d,length)
			if gap.y-gap.x<1.: continue
			var spans=[gap]
			for solid in layout.solids:
				if solid.has("street") or absf(solid.y-r.y)>.035: continue
				spans=L.trim(spans,L.span(solid,start,d,length))
				if spans.is_empty(): break
			for span in spans:
				var width=span.y-span.x
				if width<1.1: continue
				var opening=start+d*(span.x+span.y)*.5
				var junction=opening+out*minf(2.4,other.w*.5)
				if _near(opening-out*4.,r.y)>=0:
					_decision(junction,r.y,out,"door",width)
				if absf(r.d.dot(out))<.1 and r.w<10.:
					var center=opening-out*r.w*.5
					for along in [r.d,-r.d]:
						if _near(center-along*4.,r.y)>=0:
							# Hang the sign over the approach side of the opening.
							# A narrow turn beside another fork needs less setback.
							_decision(center,r.y,along,"branch",r.w,minf(1.65,width*.25))

func _decision(at:Vector2,y:float,travel:Vector2,kind:String,width:float,setback:=1.65):
	var p=at-travel*(.5 if kind=="gate" else setback)
	if _near(p,y)<0 or _occupied(p,y,travel): return false
	var id=_near(at,y)
	if id<0: return false
	if kind!="gate" and _distance[id]>=0:
		var start=_near(at-travel*4.,y)
		if start<0 or _distance[start]>=_distance[id]: return false
	var groups=[[],[],[]]
	var right=Vector2(-travel.y,travel.x)
	for n in _targets:
		var budget=INF
		if kind!="gate" and _distance[id]>=0:
			# Exclude detours through a different arm back to the same exit.
			var total=_distance[_targets[n]]
			if total<_distance[id]: continue
			budget=total+maxf(10.,total*.15)-_distance[id]
			var dest=_graph.get_point_position(_targets[n])
			if absf(dest.y-y)<.035 and maxf(absf(dest.x-at.x),absf(dest.z-at.y))>budget*_step: continue
		var path=_graph.get_id_path(id,_targets[n])
		if path.size()<2 or path.size()-1>budget: continue
		var probe=path[mini(path.size()-1,roundi(6./_step))]
		if kind!="gate" and _distance[probe]<_distance[id]-2: continue
		var next=_graph.get_point_position(probe)
		var offset=Vector2(next.x,next.z)-at
		var across=offset.dot(right)
		var ahead=offset.dot(travel)
		if ahead< -1. and ahead< -absf(across)*.55: continue
		var turn=absf(across)>maxf(.8,ahead*.80)
		if not turn and absf(across)>1.4 and _near(at+travel*3.5,y)<0: turn=true
		groups[1+int(signf(across)) if turn else 1].append(n)
	# Keep numbered forks and turns leading to a cluster of exits. A single
	# exit on an unbranched route already has its own marker at the stairs.
	if kind!="gate":
		if groups[0].is_empty() and groups[2].is_empty(): return false
		if groups[0].size()+groups[1].size()+groups[2].size()<2: return false
	_place(p,y,travel,groups,kind,width)
	return groups!=[[],[],[]]

func _occupied(p:Vector2,y:float,d:Vector2,marker:=false)->bool:
	for board in boards:
		if absf(board.y-y)>.2: continue
		var radius=4.3 if marker or board.kind=="exit" else 6.8
		if board.p.distance_to(p)<(radius if board.d.dot(d)>.6 else 3.1): return true
	return false

func _place(p:Vector2,y:float,d:Vector2,groups:Array,kind:String,limit:float):
	if _near(p,y)<0 or _occupied(p,y,d,kind=="exit"): return
	var count=0
	for group in groups:
		group.sort()
		count+=group.size()
	if count==0: return
	var side=Vector2(-d.y,d.x)
	var width=minf(limit-.15,5.8)
	for sign_ in [-1.,1.]:
		for s in range(1,ceili(width/.4)+1):
			var q=p+side*sign_*s*.2
			if not _cells.has(_key(q,y)):
				width=minf(width,2.*maxf(.0,s*.2-.24))
				break
	if width<1.05: return
	var board={"p":p,"y":y,"d":d,"groups":groups,"kind":kind,"width":width}
	boards.append(board)
	return board
