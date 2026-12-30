extends RefCounted
## A dock must still be backed by a floor in the user's current plan.
## The extensions are normal editable pieces. Editing one makes it independent.
const P=preload("res://editor/plan.gd")
const L=preload("res://editor/layout.gd")

static func detach(plan,o):
	if o.has("owner"):
		if plan.by_id.has(o.owner): plan.by_id[o.owner].auto=false
		o.erase("owner")

static func clear(plan,o):
	for old in plan.data.items.duplicate():
		if old.get("owner",-1)==o.id:
			plan.data.items.erase(old)
			plan.by_id.erase(old.id)

# Positive plan angles turn from +Z towards +X.
static func turn_piece(o,pivot:Vector2,degrees:float):
	var radians=-deg_to_rad(degrees)
	P.shift(o,pivot+(P.center(o)-pivot).rotated(radians))
	o.a=fposmod(o.a+degrees,360.)
	if o.has("dock"):
		var pos=pivot+(Vector2(o.dock[0],o.dock[1])-pivot).rotated(radians)
		o.dock=[pos.x,pos.y,fposmod(o.dock[2]+degrees,360.)]

# Move linked parts once with the exit instead of rebuilding them in the
# middle of a group transform. A part moved without its exit becomes manual.
static func transform_group(plan,ids:Dictionary,delta:Vector2,degrees:=0.,pivot:=Vector2.ZERO):
	for o in plan.data.items:
		var with_exit=ids.has(o.get("owner",-1))
		if not with_exit and not ids.has(o.id): continue
		if not with_exit: detach(plan,o)
		if degrees!=0.:
			turn_piece(o,pivot,degrees)
			continue
		P.shift(o,P.center(o)+delta)
		if o.has("dock"):
			o.dock=[o.dock[0]+delta.x,o.dock[1]+delta.y,o.dock[2]]

# Only user floors on the departure level count. An old generated approach
# cannot be evidence that a deleted or shortened passage is still there.
static func _supported(plan,o,at:Vector2,d:Vector2)->bool:
	var behind=at-d*.14
	for item in plan.data.items:
		if item.level!=o.level or item.k not in ["passage","hall","platform","walk"] or item.has("owner"): continue
		if absf(item.dy-o.dy)>.035: continue
		var v=behind-P.center(item)
		if absf(v.dot(P.axis(item)))<item.l*.5-.01 and absf(v.dot(P.right(item)))<item.w*.5-.01: return true
	return false

static func _needs_new_dock(plan,o,at:Vector2,d:Vector2)->bool:
	var prev=Vector2(o.dock[0],o.dock[1])
	var approach=Vector2.from_angle(PI*.5-deg_to_rad(o.dock[2]))
	if not _supported(plan,o,prev,approach): return true
	return prev.distance_to(at)>.02 and _supported(plan,o,at,d)

# During a drag, align the lower end (not the centre) to a nearby passage.
static func snap_exit(plan,o,center:Vector2,radius:float,axis:String)->Vector2:
	var d=P.axis(o)
	var foot=center-d*o.l*.5
	var best=center
	for path in plan.data.items:
		if path.k!="passage" or path.level!=o.level or path.has("owner") or absf(path.dy-o.dy)>.035: continue
		var along=P.axis(path)
		for sign_ in [-1.,1.]:
			if d.dot(along)*sign_<.70: continue
			var correction=P.anchor(path,sign_)-foot
			if axis=="axis_x": correction.y=0.
			if axis=="axis_z": correction.x=0.
			var distance=P.anchor(path,sign_).distance_to(foot)
			if distance<=radius:
				radius=distance
				best=center+correction
	return best

# Migrate stale automated lower paths in memory. Never modify manual pieces
# or the saved file, and keep separately generated surface pavement intact.
static func repair_docks(plan)->int:
	var count=0
	for o in plan.data.items.duplicate():
		if o.k!="exit" or not o.get("auto",false) or not o.has("dock"): continue
		var a=P.anchor(o,-1)
		if not _needs_new_dock(plan,o,a,P.axis(o)): continue
		if Vector2(o.dock[0],o.dock[1]).distance_to(a)<.02 and is_equal_approx(float(o.dock[2]),float(o.a)): continue
		o.dock=[a.x,a.y,o.a]
		for child in plan.data.items.duplicate():
			if child.get("owner",-1)==o.id and child.k=="passage":
				plan.data.items.erase(child)
				plan.by_id.erase(child.id)
		count+=1
	return count

static func link(plan,o,old):
	if o.k!="exit" or not o.get("auto",false): return
	clear(plan,o)
	var a=P.anchor(o,-1)
	var b=P.anchor(o,1)
	var d=P.axis(o)
	var start=P.anchor(old,-1)
	if not o.has("dock"):
		o.dock=[start.x,start.y,old.a]
	if _needs_new_dock(plan,o,a,d):
		o.dock=[a.x,a.y,o.a]
	start=Vector2(o.dock[0],o.dock[1])
	var width=maxf(1.5,o.w)
	var pad=a-d*(width*.5)
	var rotated=absf(angle_difference(deg_to_rad(o.dock[2]),deg_to_rad(o.a)))>.001
	# A square landing leaves room to turn at the foot of the stairs.
	if rotated or start.distance_to(a)>.02:
		var landing=plan.add("passage",o.level,pad,o.a,width,width,o.n+" 하부 참",o.dy)
		landing.owner=o.id
		if start.distance_to(pad)>width*.52:
			var approach=plan.add("passage",o.level,pad,0.,width,width,o.n+" 접속 통로",o.dy)
			var heading=start.direction_to(pad)
			P.segment(approach,start-heading*width*.5,pad+heading*width*.4)
			approach.owner=o.id
	# A reversed flight can occupy the entire old approach. Keep a walkable
	# return path on one side of the shaft, including its rear landing.
	if d.dot(Vector2.from_angle(PI*.5-deg_to_rad(o.dock[2])))<-.93 and start.distance_to(a)<width:
		var across=P.right(o)
		var offset=across*width
		var rear=plan.add("passage",o.level,pad+offset*.5,o.a,2.*width,width,o.n+" 회차 참",o.dy)
		rear.owner=o.id
		var aisle=plan.add("passage",o.level,(a+b)*.5+offset,o.a,width,o.l+width*2.,o.n+" 우회 통로",o.dy)
		aisle.owner=o.id
		var head=plan.add("passage",o.level,b+d*width*.5+offset*.5,o.a,2.*width,width,o.n+" 회차 연결",o.dy)
		head.owner=o.id
	var top_ready=true
	for pt in [b+d*.5,b+d*1.9,b+d*.8+P.right(o)*width*.33,b+d*.8-P.right(o)*width*.33]:
		var ok=false
		for item in plan.data.items:
			if item.level!=o.to or item.k not in P.FLAT or absf(plan.y(item)-plan.top(o))>.035: continue
			var r=L.record(item,P.center(item),P.axis(item),item.w,item.l,0.,0.)
			if L.contains(r,pt): ok=true; break
		if not ok: top_ready=false; break
	if not top_ready:
		var apron=plan.add("walk",o.to,(a+b)*.5+d*.55,o.a,width+3.6,o.l+4.9,o.n+" 앞 인도",o.dh)
		apron.owner=o.id

static func bend(plan,old,obj,end:float):
	var joint=P.anchor(old,end)
	var moved=P.anchor(obj,end)
	for other in plan.data.items:
		if other.k!="passage" or other.id==old.id or other.level!=old.level or absf(other.dy-old.dy)>.01: continue
		for side in [-1.,1.]:
			var fixed=P.anchor(other,-side)
			if P.anchor(other,side).distance_to(joint)>.01 or fixed.distance_to(moved)<.5: continue
			detach(plan,other)
			if side<0: P.segment(other,moved,fixed)
			else: P.segment(other,fixed,moved)
			return
