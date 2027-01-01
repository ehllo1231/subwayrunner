extends RefCounted
## Station guides and the game-scale assumptions behind these templates are in REFERENCES.md.
## +X follows the line south, +Z points west. All pieces remain independently editable.
const P=preload("res://editor/plan.gd")
const TITLES=["소형역 · 청계산입구역","중형역 · 망포역","대형역 · 강남역"]
const DETAILS=["청계산입구역   ·   출구 2개","망포역   ·   출구 8개","강남역   ·   출구 12개"]
const PLATFORM=0
const B1=1
const STREET=2
const B3=3

static func make(size:int):
	var p=P.new(size==1)
	p.data.title=TITLES[size]
	if size==0: _cheonggyesan(p)
	if size==2: _gangnam(p)
	return p

static func _tile(p,kind:String,level:int,x1:float,x2:float,z1:float,z2:float,title:String):
	return p._patch(kind,level,[x1,x2,z1,z2],title)

static func _path(p,title:String,points:Array,width:=5.4,rise:=0.):
	for i in range(1,points.size()):
		var part=p.add("passage",B1,points[i-1],0.,width,1.,title,rise)
		P.segment(part,points[i-1],points[i])

static func _exit(p,n:int,at:Vector2,a:float,rise:=0.,length:=12.):
	var o=p.add("exit",B1,at,a,4.8,length,"%d번 출구"%n,rise,STREET)
	P.shift(o,at+P.axis(o)*length*.5)
	o.num=n
	o.auto=true

static func _side_platforms(p,x:float,width:float,length:float,next_stops:Array):
	for side in [1.,-1.]:
		var angle=90.*side
		var dest=next_stops[0 if side>0 else 1]+" 방면"
		p.add("platform",PLATFORM,Vector2(x,side*(4.2+width*.5)),angle,width,length,dest+" 승강장")
		p.add("train",PLATFORM,Vector2(x,side*2.38),angle,3.64,118.8,dest+" 열차")

static func _gates(p,level:int,x:float,angle:float,half:float,n:int,title:String):
	var width=n*1.08+.3
	p.add("gate",level,Vector2(x,0),angle,width,1.755,title)
	for d in [-1.,1.]:
		p.add("wall",level,Vector2(x,d*(half+width*.5)*.5),0.,.12,half-width*.5,"개찰 경계").h=1.15

static func _cheonggyesan(p):
	# Two exits on opposite sidewalks. Each rises to a landing, turns and
	# continues along the street. The B1 hall connects directly to B3.
	p.data.levels[PLATFORM]={"name":"B3 승강장","y":-5.4,"outside":false}
	_side_platforms(p,0.,7.25,168.,["판교","양재시민의숲"])
	_tile(p,"hall",B1,-48.,-16.,-12.,12.,"북측 대합실")
	_tile(p,"hall",B1,-16.,8.,-12.,12.,"고객안내센터 앞")
	_tile(p,"hall",B1,8.,53.,-12.,12.,"남측 대합실")
	_gates(p,B1,-16.,90.,12.,7,"북측 개찰구")
	_gates(p,B1,8.,270.,12.,7,"남측 개찰구")
	for d in [-1.,1.]:
		var z=9.*d
		p.add("stairs",PLATFORM,Vector2(-43.,z),90.,3.5,24.,"북측 계단",0.,B1)
		p.add("escalator",PLATFORM,Vector2(23.5,z),90.,3.5,24.,"중앙 에스컬레이터",0.,B1)
		p.add("escalator",PLATFORM,Vector2(57.5,z),270.,3.5,24.,"남측 에스컬레이터",0.,B1)
		for x in [-40.,-23.,21.,40.]:
			p.add("pillar",B1,Vector2(x,d*4.2),0.,.86,.86)
		for x in [-72.,-61.,-24.,-15.,6.,40.,76.]:
			p.add("pillar",PLATFORM,Vector2(x,d*9.9),0.,.82,.82)
		var n=1 if d<0 else 2
		var foot=-9. if d<0 else 1.5
		var tip=-38. if d<0 else 33.
		var stair=p.add("stairs",B1,Vector2(foot,15.*d),180. if d<0 else 0.,4.8,6.,"%d번 출구 하부 계단"%n,0.,B1)
		stair.dh=2.4
		_path(p,"%d번 꺾임 통로"%n,[Vector2(foot,18.*d),Vector2(foot,20.7*d),Vector2(tip,20.7*d)],4.8,2.4)
		_exit(p,n,Vector2(tip,20.7*d),90.*d,2.4,10.)
	_tile(p,"road",STREET,-104.,104.,-14.,14.,"청계산로")
	_tile(p,"walk",STREET,-104.,104.,-25.,-14.,"1번 출구 보도")
	_tile(p,"walk",STREET,-104.,104.,14.,26.,"원터골 방향 보도")

static func _gangnam(p):
	# The playable line is Shinbundang. B1 keeps all public exits; the
	# paid interchange terminates at the barrier on B3. No Line 2 platform.
	p.data.levels[PLATFORM]={"name":"B4 신분당선 승강장","y":-10.8,"outside":false}
	p.data.levels[B1].name="B1 지하상가"
	p.data.levels.append({"name":"B3 대합실","y":-5.4,"outside":false})
	_side_platforms(p,158.,8.95,172.5,["양재","신논현"])
	_tile(p,"hall",B3,80.,125.,-14.,14.,"북측 승차 대합실")
	_tile(p,"hall",B3,125.,202.,-14.,14.,"신분당선 대합실")
	_tile(p,"hall",B3,202.,239.,-14.,14.,"남측 승차 대합실")
	_gates(p,B3,125.,90.,14.,12,"북측 개찰구")
	_gates(p,B3,202.,270.,14.,12,"남측 개찰구")
	_tile(p,"passage",B3,61.,80.,-3.93,3.93,"환승 게이트 진입")
	var end=p.add("gate",B3,Vector2(61.88,0),270.,7.86,1.755,"2호선 환승 게이트")
	end.transfer_end=true
	for side in [-1.,1.]:
		var z=side*10.
		p.add("stairs",PLATFORM,Vector2(88.,z),90.,3.5,12.,"환승 방향 계단",0.,B3)
		p.add("escalator",PLATFORM,Vector2(108.,z),90.,3.5,12.,"북측 에스컬레이터",0.,B3)
		p.add("escalator",PLATFORM,Vector2(218.,z),270.,3.5,12.,"남측 에스컬레이터",0.,B3)
		p.add("stairs",PLATFORM,Vector2(235.,z),270.,3.5,12.,"양재 방향 계단",0.,B3)
		var kind="escalator" if side<0 else "stairs"
		p.add(kind,B3,Vector2(147.,side*3.3),270.,3.8,24.,"강남역사거리 방향",0.,B1)
		p.add(kind,B3,Vector2(182.,side*3.3),90.,3.8,24.,"4·5번 출구 방향",0.,B1)
		for x in [77.,98.,120.,132.,144.,156.,168.,180.,192.,204.,226.]:
			p.add("pillar",PLATFORM,Vector2(x,side*11.9),0.,.92,.92)
		for x in [86.,100.,116.,136.,150.,164.,178.,192.,207.,222.,234.]:
			p.add("pillar",B3,Vector2(x,side*6.7),0.,.92,.92)
	# Cross-shaped northern concourse, then a narrower shopping arcade
	# heading south. Each exit pair branches from a shared approach.
	_tile(p,"hall",B1,-12.,12.,-60.,40.,"강남역사거리 지하상가")
	_tile(p,"hall",B1,-53.,-12.,-9.,9.,"10·11번 북측 광장")
	_tile(p,"hall",B1,12.,66.,-10.,10.,"2·7번 연결 상가")
	_tile(p,"passage",B1,66.,105.,-6.,6.,"신분당선 연결 보행로")
	_tile(p,"hall",B1,105.,145.,-12.,12.,"3·6번 북측 상가")
	_tile(p,"hall",B1,145.,194.,-10.,10.,"중앙 상가")
	_tile(p,"hall",B1,194.,249.,-12.,12.,"4·5번 남측 상가")
	for side in [-1.,1.]:
		for x in [-22.,-36.,23.,37.,50.,115.,126.,142.,157.,171.,185.,200.,215.,230.]:
			p.add("pillar",B1,Vector2(x,side*6.9),0.,1.,1.)
		for z in [-52.,-38.,-24.,22.,34.]:
			p.add("pillar",B1,Vector2(6.8*side,z),0.,1.,1.)
		# Leave the full branching passage at x=131 clear to exits 3 and 6.
		for x in [25.,41.,119.,140.,154.,168.,182.,205.,220.,235.]:
			p.add("wall",B1,Vector2(x,side*(8.9 if x<105. or (x>145. and x<194.) else 10.75)),90.,1.95,10.,"상가 경계")
	# East (Teheran-ro) and west (Seocho-daero) have different approach lengths.
	_path(p,"테헤란로 분기",[Vector2(0,-60),Vector2(0,-73)],8.)
	_path(p,"1번 통로",[Vector2(0,-73),Vector2(18.5,-73),Vector2(18.5,-82)])
	_exit(p,1,Vector2(18.5,-82),180.)
	_path(p,"12번 통로",[Vector2(0,-73),Vector2(-18.5,-73),Vector2(-18.5,-78)])
	_exit(p,12,Vector2(-18.5,-78),180.)
	_path(p,"서초대로 분기",[Vector2(0,40),Vector2(0,47)],7.)
	_path(p,"8번 통로",[Vector2(0,47),Vector2(11,47),Vector2(19,53),Vector2(19,57)])
	_exit(p,8,Vector2(19,57),0.)
	_path(p,"9번 통로",[Vector2(0,47),Vector2(-12,47),Vector2(-19,52),Vector2(-19,58)])
	_exit(p,9,Vector2(-19,58),0.)
	# Sidewalk exits face away from the crossing, except the northern pair
	# of the Shinbundang arcade which face back toward it.
	for branch in [[10,-47.,25.,-55.],[11,-47.,-25.,-54.],[2,57.,-25.,65.],[7,57.,25.,67.],
			[3,131.,-25.,121.],[6,131.,25.,124.],[4,243.,-25.,251.],[5,243.,25.,257.]]:
		var n=branch[0]
		var x=branch[1]
		var z=branch[2]
		var base=branch[3]
		var outer=9. if x<0 else (10. if x<100. else 12.)
		_path(p,"%d번 연결 통로"%n,[Vector2(x,signf(z)*outer),Vector2(x,z),Vector2(base,z)])
		_exit(p,n,Vector2(base,z),90. if base>x else 270.)
	_tile(p,"road",STREET,-100.,300.,-20.,20.,"강남대로")
	_tile(p,"road",STREET,-14.,14.,-137.,-20.,"테헤란로")
	_tile(p,"road",STREET,-14.,14.,20.,119.,"서초대로")
	for d in [-1.,1.]:
		var z1=-30. if d<0 else 20.
		_tile(p,"walk",STREET,-100.,-14.,z1,z1+10.,"강남대로 북측 인도")
		_tile(p,"walk",STREET,14.,300.,z1,z1+10.,"강남대로 남측 인도")
		var x1=-24. if d<0 else 14.
		_tile(p,"walk",STREET,x1,x1+10.,-137.,-30.,"테헤란로 인도")
		_tile(p,"walk",STREET,x1,x1+10.,30.,119.,"서초대로 인도")
