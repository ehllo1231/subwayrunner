extends RefCounted
## Cities contain station snapshots. A placement is a rigid transform, so repeated
## edits to the city never round or mutate a station's own coordinates.
const P=preload("res://editor/plan.gd")
const Connections=preload("res://editor/connections.gd")

static func create():
	var city=P.new(false)
	city.data.format=P.CITY
	city.data.title="새 도시"
	city.data.levels=[{"name":"전체 지상","y":10.8,"outside":true}]
	return city

static func from_data(doc:Dictionary):
	var p=P.new(false)
	p.data=doc
	p.index()
	return p

static func load_plan(doc:Dictionary):
	var plan=from_data(doc)
	if doc.format==P.CITY:
		for item in doc.items:
			if item.k=="station": Connections.repair_docks(from_data(item.station))
	else: Connections.repair_docks(plan)
	return plan

static func item_count(items:Array)->int:
	var count=0
	for o in items: count+=o.station.items.size() if o.k=="station" else 1
	return count

static func ground_y(doc:Dictionary)->float:
	var surface=INF
	var highest=-INF
	for level in doc.levels:
		if level.outside: surface=minf(surface,level.y)
		highest=maxf(highest,level.y)
	return highest+5.4 if is_inf(surface) else surface

static func footprint(doc:Dictionary)->Rect2:
	var box=Rect2()
	for o in doc.items:
		if o.k in P.STREET or doc.levels[o.level].outside: continue
		var size=P.right(o).abs()*o.w+P.axis(o).abs()*o.l
		var bounds=Rect2(P.center(o)-size*.5,size)
		box=box.merge(bounds) if box.has_area() else bounds
	return box if box.has_area() else Rect2(-10,-10,20,20)

static func placement(doc:Dictionary,pos:Vector2)->Dictionary:
	var box=footprint(doc)
	var pivot=box.get_center()
	return {"k":"station","station":doc.duplicate(true),"n":doc.title,
		"id":-1,"level":0,"to":-1,"x":pos.x,"z":pos.y,"a":0.0,"h":0.0,"dy":0.0,"dh":0.0,
		"pivot_x":pivot.x,"pivot_z":pivot.y,"w":maxf(10.,box.size.x),"l":maxf(10.,box.size.y)}

static func place(city,item:Dictionary)->int:
	var o=city.add("station",0,P.center(item))
	var id=o.id
	o.merge(item.duplicate(true),true)
	o.id=id
	return id

static func sync(item:Dictionary):
	# Keep the old pivot even when a new exit makes one side longer.
	var bounds=footprint(item.station)
	var delta=(bounds.get_center()-Vector2(item.pivot_x,item.pivot_z)).abs()*2.
	item.w=maxf(10.,bounds.size.x+delta.x)
	item.l=maxf(10.,bounds.size.y+delta.y)
	item.n=item.station.title

static func world_point(item,local:Vector2)->Vector2:
	var p=local-Vector2(item.pivot_x,item.pivot_z)
	return P.center(item)+P.right(item)*p.x+P.axis(item)*p.y

static func project(item,source)->Dictionary:
	var o=source.duplicate(true)
	var v=world_point(item,P.center(source))
	o.x=v.x
	o.z=v.y
	o.a=fposmod(source.a+item.a,360.)
	if o.has("dock"):
		v=world_point(item,Vector2(o.dock[0],o.dock[1]))
		o.dock=[v.x,v.y,fposmod(o.dock[2]+item.a,360.)]
	return o

static func surface(item)->Array:
	var tiles=[]
	for source in item.station.items:
		if source.k!="exit" and source.k not in P.STREET and not item.station.levels[source.level].outside: continue
		var o=project(item,source)
		o.id=item.id
		o.level=0
		o.to=0
		o.dh=0.
		o.dy=0.
		tiles.append(o)
	return tiles

static func flatten(city):
	if city.data.format!=P.CITY: return city
	var output=P.new(false)
	output.data.title=city.data.title
	output.data.levels=city.data.levels.duplicate(true)
	# Reserve the city's IDs for individual ground pieces and for picking.
	var next=1
	for item in city.data.items:
		next=maxi(next,item.id+1)
		if item.k!="station": output.data.items.append(item.duplicate(true))
	for item in city.data.items:
		if item.k!="station": continue
		var doc=item.station
		var offset=output.data.levels.size()
		var lift=output.data.levels[0].y-ground_y(doc)
		for level in doc.levels:
			output.data.levels.append({"name":item.n+" · "+level.name,"y":level.y+lift,"outside":level.outside})
		var ids={}
		for o in doc.items:
			ids[o.id]=next
			next+=1
		for source in doc.items:
			var o=project(item,source)
			o.id=ids[o.id]
			o.source_id=source.id
			o.city_id=item.id
			o.station_name=item.n
			o.level+=offset
			if o.k in P.LINKS: o.to+=offset
			if o.has("owner"): o.owner=ids.get(o.owner,-1)
			o.erase("group")
			output.data.items.append(o)
			if o.k in P.FLAT and (not output.city_starts.has(item.id) or (o.k=="platform" and output.city_starts[item.id].k!="platform")):
				output.city_starts[item.id]=o
	output.index()
	return output

static func start_id(plan,station_id:int)->int:
	return plan.city_starts[station_id].id if plan.city_starts.has(station_id) else -1
