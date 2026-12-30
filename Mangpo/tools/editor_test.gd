extends SceneTree
const Plan=preload("res://editor/plan.gd")
const Layout=preload("res://editor/layout.gd")
const Connections=preload("res://editor/connections.gd")
var failures=0
var checked=0
func check(ok:bool,tag:String):
	checked+=1
	if not ok:
		failures+=1
		printerr("FAIL ",tag)
func _initialize():
	_run.call_deferred()
func _run():
	var p=Plan.new()
	var t=Time.get_ticks_usec()
	var g=Layout.new(p,true)
	print("map ",p.data.items.size()," geometry ms ",(Time.get_ticks_usec()-t)*.001," walls ",g.walls.size()," issues ",g.warnings)
	check(g.warnings.is_empty(),"connections")
	check(Plan.validate(p.data.duplicate(true))=="","schema")
	var suite=load("res://tools/walk_test.gd").new()
	suite.walker=g
	for island in [0.,16.92]:
		for sign_z in [-1,1]:
			for id in range(1,9):
				suite._round_trip(island,sign_z,id)
	print("Round trips ",suite.routes,"/32 checks ",suite.checked," failures ",suite.failed)
	check(suite.failed==0 and suite.routes==32,"routes")
	suite.free()
	test_exit()
	test_shortened_passage()
	test_repair()
	test_store()
	test_sides()
	test_train(g)
	test_fixtures(g)
	test_jump(g)
	test_ceiling_and_signs(g)
	print("Checks ",checked," failures ",failures)
	quit(1 if failures else 0)

func test_ceiling_and_signs(g):
	var Guide=preload("res://editor/wayfinding.gd")
	var Sign=preload("res://editor/exit_signs.gd")
	check(is_equal_approx(g.jump_room(Vector3(2.1,1.62,2.)),4.20-.15-1.78),"platform headroom")
	check(is_equal_approx(g.jump_room(Vector3(8.46,7.02,1.)),3.90-.15-1.78),"hall headroom")
	check(is_equal_approx(g.jump_room(Vector3(-12.,8.22,52.)),3.90-.15-1.78),"raised passage headroom")
	check(Sign.BASE>Layout.EYE+Layout.HEAD+1.20,"overhead boards clear maximum jump on flat floor")
	var initial=g.plan.data.duplicate(true)
	var boards=Guide.new().generate(g)
	check(initial==g.plan.data,"signs leave saved map unmodified")
	check(boards.filter(func(b):return b.kind=="exit").size()==8,"one confirmation before each Mangpo exit")
	check(boards.filter(func(b):return b.kind=="landing").size()==4,"four station landings lead to gates")
	check(boards.filter(func(b):return b.kind!="platform").size()==21,"Mangpo hall and passage sign count")
	check_mangpo_directions(boards)
	# Move the stairs into direct view of their forks. Only the redundant
	# confirmations should disappear, including on a slightly offset approach.
	var shorter=Plan.new()
	for pair in [[4,23,1.,71.],[7,19,-1.,24.3]]:
		var path=shorter.by_id[pair[1]]
		var stairs=shorter.by_id[pair[0]]
		var end=Vector2(path.x,pair[3])
		if pair[2]<0.: Plan.segment(path,end,Plan.anchor(path,1))
		else: Plan.segment(path,Plan.anchor(path,-1),end)
		Plan.shift(stairs,end+Plan.axis(stairs)*stairs.l*.5)
	boards=Guide.new().generate(Layout.new(shorter,true))
	check_mangpo_directions(boards)
	var markers=boards.filter(func(s):return s.kind=="exit").map(func(s):return s.groups[1][0])
	markers.sort()
	check(markers==[1,2,3,5,6,8],"short visible stairs share the preceding arrow, turns and distant stairs keep markers")
	shorter.add("pillar",1,Vector2(-32.,64.),0.,1.,1.,"",1.2)
	boards=Guide.new().generate(Layout.new(shorter,true))
	check(boards.any(func(s):return s.kind=="exit" and s.groups[1]==[4]),"pillar hiding a short approach restores the stair marker")
	var p=Plan.new(false)
	p.add("hall",1,Vector2.ZERO,0.,20.,20.)
	p.add("gate",1,Vector2(0.,-2.))
	p.add("walk",2,Vector2.ZERO,0.,60.,30.)
	var a=p.add("exit",1,Vector2(16.,1.),90.)
	var b=p.add("exit",1,Vector2(-16.,1.),270.)
	a.num=23
	b.num=9
	boards=Guide.new().generate(Layout.new(p,true))
	check(boards.any(func(s):return s.kind=="gate" and s.groups==[[23],[],[9]]),"custom directions and two digit number")
	p.add("wall",1,Vector2(6.,0.),0.,.4,20.)
	boards=Guide.new().generate(Layout.new(p,true))
	check(boards.any(func(s):return s.kind=="gate" and s.groups==[[],[],[9]]),"blocked branch not advertised at gate")
	Plan.shift(b,Vector2(-28.,1.))
	boards=Guide.new().generate(Layout.new(p,true))
	check(not boards.any(func(s):return s.kind=="gate" or s.groups[1].has(9)),"disconnected exit omitted")

func check_mangpo_directions(boards:Array):
	check(boards.filter(func(b):return b.kind=="gate" and b.groups==[[1,8],[],[2,3,4,5,6,7]] and b.get("back")==[[2,3,4,5,6,7],[],[1,8]]).size()==2,"both pairs of opposite gate approaches")
	var turns=boards.filter(func(b):return b.kind in ["branch","door"])
	var expected=[[[8],[],[1]],[[2,3],[4,5,6,7],[]],[[4,5],[],[6,7]],[[6],[7],[]],[[],[4],[5]],[[],[3],[2]],[[],[],[4,5,6,7]]]
	check(turns.size()==expected.size(),"no extra single-number turns")
	for direction in expected:
		check(turns.any(func(b):return b.groups==direction),"numbered fork or shared turn "+str(direction))

func test_exit():
	var p=Plan.new()
	var e=p.by_id[5]
	var base=Plan.anchor(e,-1)
	
	for i in 4:
		var last=e.duplicate()
		e.a=fposmod(e.a+90.,360.)
		Plan.shift(e,base+Plan.axis(e)*6.)
		preload("res://editor/connections.gd").link(p,e,last)
		var g=Layout.new(p,true)
		var d=Plan.axis(e)
		var start=Vector3(base.x-d.x*1.35,8.22,base.y-d.y*1.35)
		var delta=Vector3(d.x*15.,0.,d.y*15.)
		var end=g.move(start,delta)
		print("5 turn ",e.a," ",g.warnings," ",start," -> ",end)
		check(end.distance_to(start+delta+Vector3.UP*4.2)<.02,"exit turn "+str(i))
		check(g.move(end,-delta).distance_to(start)<.02,"return turn "+str(i))
		if i==0:
			var corner=Vector3(-43.3,8.22,54.55)
			var hall=Vector3(-30.2,8.22,54.55)
			check(g.move(hall,corner-hall).distance_to(corner)<.02,"landing access")
		if i==1:
			var pt=Vector3(-30.2,8.22,55.9)
			for target in [Vector3(-29.,8.22,55.9),Vector3(-29.,8.22,51.1),Vector3(-45.4,8.22,51.1),Vector3(-45.4,8.22,55.9),start]:
				var result=g.move(pt,target-pt)
				if result.distance_to(target)>.03: printerr("return path ",pt," -> ",target," got ",result)
				check(result.distance_to(target)<.03,"180 return path")
				pt=target
	check(p.data.items.size()==97,"turn undo extra pads")

func test_shortened_passage():
	for pair in [[8,11,-1.,35.],[1,14,-1.,16.],[3,17,1.,22.],[7,19,-1.,9.],[5,21,-1.,2.]]:
		var p=Plan.new()
		var exit=p.by_id[pair[0]]
		var path=p.by_id[pair[1]]
		var before=exit.duplicate()
		var end=Plan.anchor(path,pair[2])-Plan.axis(path)*pair[2]*pair[3]
		if pair[2]<0.: Plan.segment(path,end,Plan.anchor(path,1))
		else: Plan.segment(path,Plan.anchor(path,-1),end)
		Plan.shift(exit,end+Plan.axis(exit)*exit.l*.5)
		Connections.link(p,exit,before)
		var extra=p.data.items.filter(func(child): return child.get("owner",-1)==exit.id and child.k=="passage")
		check(extra.is_empty(),"exit %d must not restore trimmed corridor (%d generated)"%[exit.id,extra.size()])
		check(Vector2(exit.dock[0],exit.dock[1]).distance_to(end)<.001,"exit %d anchors to shortened end"%exit.id)
		var live=Layout.new(p,true)
		var a=end-Plan.axis(exit)*1.55
		var eye=Vector3(a.x,p.y(exit)+1.62,a.y)
		var b=end+Plan.axis(exit)*(exit.l+1.5)
		var target=Vector3(b.x,p.top(exit)+1.62,b.y)
		check(live.move(eye,target-eye).distance_to(target)<.03,"walk out of shortened exit %d"%exit.id)
		check(live.move(target,eye-target).distance_to(eye)<.03,"return via shortened exit %d"%exit.id)

func test_repair():
	var p=Plan.new()
	var exit=p.by_id[8]
	var path=p.by_id[11]
	var old=Plan.anchor(exit,-1)
	var end=old+Vector2(0,32)
	Plan.segment(path,end,Plan.anchor(path,1))
	exit.dock=[old.x,old.y,exit.a]
	Plan.shift(exit,end+Plan.axis(exit)*exit.l*.5)
	var manual=p.add("passage",1,Vector2(-50,74)).id
	var stale=p.add("passage",1,old)
	stale.owner=exit.id
	var apron=p.add("walk",2,old)
	apron.owner=exit.id
	check(Connections.repair_docks(p)==1 and not p.by_id.has(stale.id),"obsolete approach removed")
	check(p.by_id.has(manual) and p.by_id.has(apron.id),"manual path and upper pavement retained")
	check(Connections.repair_docks(p)==0,"repair idempotent")
	var last=exit.duplicate()
	exit.a+=90.
	Plan.shift(exit,end+Plan.axis(exit)*exit.l*.5)
	Connections.link(p,exit,last)
	check(Vector2(exit.dock[0],exit.dock[1]).distance_to(end)<.01 and Connections.repair_docks(p)==0,"new turn keeps shortened approach")
	var orphan=p.add("passage",1,old)
	orphan.owner=exit.id
	exit.auto=false
	exit.dock=[old.x,old.y,exit.a]
	check(Connections.repair_docks(p)==0 and p.by_id.has(orphan.id),"manual exit is not migrated")

func test_store():
	var p=Plan.new()
	var path="user://stationlab-unit-"+str(Time.get_ticks_usec())+".station"
	check(p.store(path)=="","store")
	p.data.title="5번 출구 테스트"
	check(p.store(path)=="","overwrite")
	var doc=Plan.load_file(path)
	check(doc is Dictionary and doc.title==p.data.title and doc.items.size()==p.data.items.size(),"round trip")
	DirAccess.remove_absolute(path)
	var q=Plan.new(false)
	q.data=doc
	q.index()
	check(Layout.new(q).warnings.is_empty(),"validated positions")
	doc.items[0].level=999
	check(Plan.validate(doc)!="","invalid rejected")

func test_sides():
	var p=Plan.new(false)
	p.add("walk",2,Vector2.ZERO,0.,4.,20.)
	var g=Layout.new(p,true)
	var a=Vector3(0,12.42,0)
	check(absf(g.move(a,Vector3.RIGHT*10.).x-1.78)<.06,"street wall")
	p.add("road",2,Vector2(6,0),0.,8.,10.)
	g=Layout.new(p,true)
	check(g.move(a,Vector3.RIGHT*8.).distance_to(a+Vector3.RIGHT*8.)<.02,"road join")
	check(g.move(a+Vector3.BACK*7.,Vector3.RIGHT*10.).x<2.,"wall at remaining edge")
	p.add("passage",1,Vector2.ZERO,40.,4.,19.)
	g=Layout.new(p,true)
	check(g.move(Vector3(0,7.02,0),Vector3.RIGHT*5.).x<2.5,"diagonal collision")

func test_train(g):
	for i in range(-12,12):
		var a=Vector3(3,1.62,(i+.5)*4.95)
		var b=a+Vector3.RIGHT*3.02
		check(g.move(a,b-a).distance_to(b)<.02,"train boarding")
		check(g.move(b,a-b).distance_to(a)<.02,"train alighting")
		check(g.move(a+Vector3.BACK,Vector3.RIGHT*4).x<4.1,"solid carriage")
	check(g.move(Vector3(6.02,1.62,-57.),Vector3.BACK*114.).z>56.98,"train corridor")

func test_fixtures(g):
	check(g.move(Vector3(2,1.62,0),Vector3.LEFT*3.).x>.86,"column")
	check(g.move(Vector3(2.94,7.02,20.04),Vector3.RIGHT*5).x<4.,"gate")
	check(g.move(Vector3(2.94,7.02,19.5),Vector3.RIGHT*5).x>7.9,"gate gap")
	check(g.move(Vector3(2.,1.62,18.75),Vector3.LEFT*3.).x>1.92,"escalator side")

func test_jump(g):
	var motion=preload("res://station/locomotion.gd").new(Vector3(2.,1.62,-2.))
	var peak=0.
	motion.request_jump()
	for i in 80:
		motion.advance(g,1./60.,Vector3.FORWARD,0.,true)
		peak=maxf(peak,motion.height)
	check(absf(peak-.49)<.01 and not motion.airborne,"jump")
	check(motion.speed>5.9 and motion.anchor.z< -5.,"sprint")
	var p=Plan.new(false)
	p.add("hall",1,Vector2.ZERO,0.,6.,15.)
	p.add("wall",1,Vector2.ZERO,90.,.35,5.).h=.32
	var course=Layout.new(p,true)
	var runner=preload("res://station/locomotion.gd").new(Vector3(0,7.02,1.15))
	course.avatar=runner
	for i in 50: runner.advance(course,1./60.,Vector3.FORWARD,0.,true)
	check(runner.anchor.z>.39,"hurdle stops walking")
	runner.request_jump()
	for i in 90: runner.advance(course,1./60.,Vector3.FORWARD,0.,true)
	check(runner.anchor.z< -1. and absf(runner.anchor.y-7.02)<.005,"hurdle jump and landing")


