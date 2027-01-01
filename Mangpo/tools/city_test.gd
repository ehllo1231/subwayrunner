extends SceneTree
## Geometry and document regressions; editor_city_playtest additionally drives the UI.
const P=preload("res://editor/plan.gd")
const City=preload("res://editor/city.gd")
const Samples=preload("res://editor/samples.gd")
const Layout=preload("res://editor/layout.gd")
const Connections=preload("res://editor/connections.gd")
var count=0
var failures=0

func _initialize():
	run.call_deferred()

func check(ok:bool,message:String):
	count+=1
	if not ok:
		push_error(message)
		failures+=1

func geometry():
	var city=City.create()
	var road=city.add("road",0,Vector2(0.,210.),0.,10.,200.)
	for size in 3:
		var sample=Samples.make(size)
		var initial=sample.data.duplicate(true)
		var exits=initial.items.filter(func(o):return o.k=="exit")
		check(exits.size()==[2,8,12][size],"exit count "+str(size))
		check(Layout.new(sample,true).warnings.is_empty(),"connected template "+str(size))
		var id=City.place(city,City.placement(initial,Vector2(size*720.-720.,-99.5)))
		var item=city.by_id[id]
		Connections.transform_group(city,{id:true},Vector2(7.5,13.))
		Connections.transform_group(city,{id:true},Vector2.ZERO,[37.,90.,275.][size],P.center(item))
		check(item.station==initial,"rigid placement keeps local data")
		var first=item.station.items[0]
		var second=item.station.items[-1]
		var dist=P.center(first).distance_to(P.center(second))
		check(absf(City.world_point(item,P.center(first)).distance_to(City.world_point(item,P.center(second)))-dist)<.001,"invariant distance")
		item.station.title+=" 검수"
		City.sync(item)
		check(sample.data==initial,"independent snapshot")
	var flat=City.flatten(city)
	check(flat.city_starts.size()==3 and flat.by_id.size()==City.item_count(city.data.items),"unique IDs across instances")
	check(flat.by_id[road.id]==road,"global ground keeps world coordinates")
	var layout=Layout.new(flat,true)
	check(layout.warnings.is_empty(),"all rotated connections "+str(layout.warnings))
	for flight in layout.links:
		if flight.o.k!="exit": continue
		check(absf(flight.h-10.8)<.001,"common street elevation")
		var origin=layout.start_pose(flight.o.id).eye
		var destination=P.anchor(flight.o,1)+flight.d*1.5
		var goal=Vector3(destination.x,flight.h+Layout.EYE,destination.y)
		var end=layout.move(origin,goal-origin)
		check(end.distance_to(goal)<.04,"walk rotated "+flight.o.station_name+" "+flight.o.n+" "+str(end.distance_to(goal)))
	var broken=city.data.duplicate(true)
	broken.items[1].station.format=P.CITY
	check(P.validate(broken)!="","cannot embed another city")
	broken=city.data.duplicate(true)
	broken.items[1].station.items[0].level=100
	check(P.validate(broken)!="","invalid inner level rejected")
	broken=city.data.duplicate(true)
	broken.items[1].pivot_x=INF
	check(P.validate(broken)!="","invalid pivot rejected")
	check(P.validate(city.data.duplicate(true))=="","city schema")
	var path="user://city-roundtrip-%d.station"%Time.get_ticks_usec()
	check(city.store(path)=="","save combined map")
	var doc=P.load_file(path)
	check(doc is Dictionary and doc.items.size()==4,"load combined map")
	if doc is Dictionary:
		var again=City.flatten(City.load_plan(doc))
		check(again.city_starts.size()==3 and again.by_id.size()==flat.by_id.size(),"restore geometry")
		for o in flat.data.items:
			var other=again.by_id[o.id]
			check(P.center(o).distance_to(P.center(other))<.001 and is_equal_approx(float(o.a),float(other.a)) and o.level==other.level and o.to==other.to,"restore transformed item "+str(o.id))
	DirAccess.remove_absolute(path)

func follow(layout,eye:Vector3,points:Array,leg:String)->Vector3:
	for point in points:
		var dest=point+Vector3.UP*Layout.EYE
		var next=layout.move(eye,dest-eye)
		if next.distance_to(dest)>.04:
			check(false,"%s stuck at %s on way to %s"%[leg,next,dest])
			return next
		eye=next
	check(true,leg)
	return eye

func access():
	var small=Layout.new(Samples.make(0),true)
	# Take the north stair, walk through the gate and turn onto the split-level approach.
	follow(small,Vector3(-58.,-5.4+Layout.EYE,-9.),[
		Vector3(-29,5.4,-9),Vector3(-29,5.4,0),Vector3(-9,5.4,0),
		Vector3(-9,7.8,-20.7),Vector3(-50,10.8,-20.7)],"Cheonggyesan B3 to exit 1")
	follow(small,Vector3(38.,5.4+Layout.EYE,9.),[
		Vector3(38.,5.4,0),Vector3(1.5,5.4,0),Vector3(1.5,7.8,20.7),
		Vector3(45,10.8,20.7)],"Cheonggyesan south gate to exit 2")
	var big=Layout.new(Samples.make(2),true)
	var floors={}
	for r in big.decks:
		if r.o.k in ["platform","train"]: floors[r.o.level]=true
	check(floors.keys()==[0] and big.plan.data.levels[0].name.begins_with("B4"),"only the base line has platforms and trains")
	var concourse=follow(big,Vector3(80.,-10.8+Layout.EYE,10.),[
		Vector3(96,-5.4,10),Vector3(96,-5.4,.54),
		Vector3(162,-5.4,.54),Vector3(162,-5.4,3.3),Vector3(132,5.4,3.3),
		Vector3(132,5.4,0),Vector3(0,5.4,0)],"Gangnam B4 through B3 to public B1")
	# Take the public arcade to every exit, including the ones near the
	# other line. Starting at each individual staircase would miss gaps.
	for route in [
			[1,0,-73,18.5,-73,18.5,-96], [12,0,-73,-18.5,-73,-18.5,-92],
			[2,57,0,57,-25,79,-25], [7,57,0,57,25,81,25],
			[3,131,0,131,-25,107,-25], [6,131,0,131,25,110,25],
			[4,243,0,243,-25,265,-25], [5,243,0,243,25,271,25],
			[8,0,47,11,47,19,53,19,71], [9,0,47,-12,47,-19,52,-19,72],
			[10,-47,0,-47,25,-69,25], [11,-47,0,-47,-25,-68,-25]]:
		var path=[]
		for i in range(1,route.size(),2):
			path.append(Vector3(route[i],10.8 if i==route.size()-2 else 5.4,route[i+1]))
		follow(big,concourse,path,"B1 arcade to exit "+str(route[0]))
	var gate=big.plan.data.items.filter(func(o):return o.get("transfer_end",false))[0]
	var pose=big.start_pose(gate.id)
	check(pose.eye.x>gate.x+5. and absf(pose.eye.z)<.1,"F5 starts facing the gate from the approach")
	var start=Vector3(82.,-5.4+Layout.EYE,0)
	var stopped=big.move(start,Vector3(-40.,0,0))
	check(stopped.x<63.1 and stopped.x>62.8,"transfer gate blocks movement at front rail")
	check(big.decks.all(func(r):return r.o.level!=gate.level or Layout.bounds(r).position.x>=61.),"no floor past the gate")
	var extra=big.plan.add("hall",gate.level,Vector2(50,0),0.,8.,23.)
	var covered=Layout.new(big.plan,true)
	check(covered.move(start,Vector3(-40.,0,0)).distance_to(stopped)<.01,"barrier still works with overlapping geometry")
	check(extra.id>0 and P.validate(big.plan.data)=="","gate setting persists")

func example():
	var doc=P.load_file("res://maps/StationLab-City.station")
	check(doc is Dictionary,"load city example")
	if not doc is Dictionary: return
	var flat=City.flatten(City.load_plan(doc))
	var layout=Layout.new(flat,true)
	check(flat.city_starts.size()==3 and layout.warnings.is_empty(),"connected demo stations")
	check(layout.links.filter(func(r):return r.o.k=="exit").size()==22,"all public exits retained")
	# A continuous pavement between stations. On the opposite side take
	# the kerb around the stairwell of Mangpo exit 2.
	for x in [-25.,-3.75]:
		var eye=Vector3(x,10.8+Layout.EYE,451.)
		var delta=Vector3(0,0,-860.)
		check(layout.move(eye,delta).distance_to(eye+delta)<.2,"continuous street "+str(x))
	var current=Vector3(18.,10.8+Layout.EYE,451.)
	for dest in [Vector2(18,80),Vector2(14.5,80),Vector2(14.5,25),Vector2(18,25),Vector2(18,-409)]:
		var target=Vector3(dest.x,10.8+Layout.EYE,dest.y)
		current=layout.move(current,target-current)
		check(current.distance_to(target)<.2,"south pavement "+str(dest))

func run():
	geometry()
	access()
	example()
	var app=load("res://editor/editor.tscn").instantiate()
	root.add_child(app)
	app.autosave.timeout.disconnect(app._backup)
	for i in 5: await process_frame
	app.command("sample_small")
	app.command("city")
	check(app.on_ground() and app.changed and app.current_path.is_empty() and app.city.data.items.size()==1,"wrap current station safely")
	var id=app.selected
	app.command("duplicate")
	var copy=app.selected
	check(copy!=id and app.city.data.items.size()==2,"duplicate station")
	app.command("copy")
	app.open_scope(copy)
	app.command("paste")
	check(app.plan.data.items.size()==Samples.make(0).data.items.size(),"no nested placements")
	app.edit_prop("title","두 번째 역")
	await process_frame
	check(app.city.by_id[copy].n=="두 번째 역" and app.city.by_id[id].n==Samples.TITLES[0],"name scoped to station")
	app.apply_floor(true,{"y":"0.0","outside":false,"name":"B2"})
	app.open_scope(id)
	check(app.plan.data.levels.size()==3,"independent floor counts")
	app.open_scope(copy)
	check(app.plan.data.levels.size()==4,"added floor retained")
	app.open_scope(-1)
	app.select_object(copy)
	app.begin_play()
	check(app.playing and app.layout.plan.city_starts.size()==2,"F5 city")
	var start=app.player.anchor
	var stick=InputEventJoypadMotion.new()
	stick.axis=JOY_AXIS_LEFT_Y
	stick.axis_value=-1.
	root.push_input(stick,true)
	var rt=InputEventJoypadMotion.new()
	rt.axis=JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value=1.
	root.push_input(rt,true)
	var jump=InputEventJoypadButton.new()
	jump.pressed=true
	jump.button_index=JOY_BUTTON_A
	root.push_input(jump,true)
	for i in 15: app._process(1./60.)
	check(app.player.anchor.distance_to(start)>.08 and app.player.running_input and app.player.airborne,"F5 pad movement / RT / A")
	rt.axis_value=0.
	root.push_input(rt,true)
	app._process(1./60.)
	check(not app.player.running_input and not app.pointer.pad_move().is_zero_approx(),"F5 RT release keeps walking")
	rt.axis_value=1.
	root.push_input(rt,true)
	app.end_play()
	check(app.on_ground() and app.selected==copy and not app.pointer.pad_run,"F5 return to city")
	app.command("delete")
	check(app.city.data.items.size()==1,"delete whole station")
	app.command("undo")
	check(app.city.data.items.size()==2 and app.city.by_id[copy].station.levels.size()==4,"restore whole station")
	print("CITY CHECKS ",count," failures ",failures)
	quit(1 if failures else 0)
