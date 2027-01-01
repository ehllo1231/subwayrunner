extends RefCounted
## Groups are flat sets stored directly on facilities. A clipboard snapshot
## owns its dictionaries and can outlive the source selection or map.
const P=preload("res://editor/plan.gd")
const Connections=preload("res://editor/connections.gd")

static func expanded(plan,ids:Dictionary)->Dictionary:
	var result=ids.duplicate()
	var groups={}
	for id in ids:
		var obj=plan.by_id.get(id)
		if not obj: result.erase(id)
		elif obj.has("group"): groups[obj.group]=true
	if not groups.is_empty():
		for obj in plan.data.items:
			if groups.has(obj.get("group",0)): result[obj.id]=true
	return result

# Zero for loose items, a positive ID for one group, -1 for a mixed selection.
static func group_state(plan,ids:Dictionary)->int:
	var state=0
	var first=true
	for id in ids:
		var g=plan.by_id[id].get("group",0)
		if not first and g!=state: return -1
		state=g
		first=false
	return state

static func used_groups(plan)->Dictionary:
	var used={}
	for obj in plan.data.items:
		if obj.has("group"): used[obj.group]=true
	return used

static func reserve(used:Dictionary)->int:
	var n=1
	while used.has(n): n+=1
	used[n]=true
	return n

static func set_group(plan,ids:Dictionary,join:bool):
	var gid=reserve(used_groups(plan)) if join else 0
	for id in ids:
		if join: plan.by_id[id].group=gid
		else: plan.by_id[id].erase("group")

static func remove(plan,ids:Dictionary):
	for i in range(plan.data.items.size()-1,-1,-1):
		var o=plan.data.items[i]
		if not ids.has(o.id) and not ids.has(o.get("owner",-1)): continue
		if not ids.has(o.get("owner",-1)): Connections.detach(plan,o)
		plan.data.items.remove_at(i)
		plan.by_id.erase(o.id)

static func capture(plan,ids:Dictionary)->Dictionary:
	if ids.is_empty(): return {}
	var items=[]
	var center=Vector2.ZERO
	var first=plan.by_id[ids.keys()[0]]
	var right=P.right(first)
	var low=INF
	var high=-INF
	for o in plan.data.items:
		if ids.has(o.id):
			center+=P.center(o)
			var mid=P.center(o).dot(right)
			var radius=(absf(P.right(o).dot(right))*o.w+absf(P.axis(o).dot(right))*o.l)*.5
			low=minf(low,mid-radius)
			high=maxf(high,mid+radius)
		elif not ids.has(o.get("owner",-1)): continue
		var item=o.duplicate(true)
		# Implicitly copied pavement belongs to the exit, not to unrelated groups.
		if not ids.has(o.id): item.erase("group")
		items.append(item)
	return {"items":items,"ids":ids.duplicate(),"center":center/ids.size(),
		"right":right,"span":high-low,"level":first.level,"dy":first.dy}

static func paste_error(plan,clip:Dictionary,target:int)->String:
	if clip.is_empty(): return "먼저 시설을 복사하세요."
	for item in clip.items:
		if plan.data.format==P.CITY and item.k not in P.GROUND_TYPES and item.k!="station":
			return "역 시설은 역을 선택한 뒤 붙여넣으세요."
		if plan.data.format!=P.CITY and item.k=="station": return "역은 전체 지상에만 배치할 수 있습니다."
	if plan.data.items.size()+clip.items.size()>P.MAX_ITEMS: return "맵에 최대 %d개까지 배치할 수 있습니다."%P.MAX_ITEMS
	if target>=0: return ""
	for o in clip.items:
		if o.level>=plan.data.levels.size() or (o.k in P.LINKS and o.to>=plan.data.levels.size()):
			return "복사한 시설의 층이 없습니다. 층을 먼저 추가하세요."
	return ""

static func paste(plan,clip:Dictionary,delta:Vector2,target:int)->Dictionary:
	var new_ids={}
	var new_groups={}
	var selected={}
	var groups=used_groups(plan)
	var exits={}
	for o in plan.data.items:
		if o.k=="exit": exits[int(o.get("num",0))]=true
	for source in clip.items:
		var obj=plan.add(source.k,source.level,P.center(source))
		var id=obj.id
		obj.merge(source.duplicate(true),true)
		obj.id=id
		if target>=0: obj.level=target
		new_ids[source.id]=id
		if clip.ids.has(source.id): selected[id]=true
		if obj.has("group"):
			if not new_groups.has(obj.group): new_groups[obj.group]=reserve(groups)
			obj.group=new_groups[obj.group]
		if obj.k=="exit":
			obj.num=reserve(exits)
			obj.n="%d번 출구"%obj.num
		else:
			obj.n+=" 복사"
			if obj.k=="station": obj.station.title=obj.n
	# Resolve links after all IDs have been allocated, even for reordered files.
	for source in clip.items:
		if not source.has("owner"): continue
		var obj=plan.by_id[new_ids[source.id]]
		if new_ids.has(source.owner):
			obj.owner=new_ids[source.owner]
			if "출구 " in source.n: obj.n=plan.by_id[obj.owner].n+" "+source.n.get_slice("출구 ",1)
		else: obj.erase("owner")
	Connections.transform_group(plan,selected,delta)
	return selected
