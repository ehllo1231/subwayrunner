extends RefCounted
## Persist only metres, levels, and user intent. Never save derived geometry or nodes.
const ACCESS = preload("res://station/access.gd")
const TYPES = {
	"platform":["승강장",8.4,60.0,0.0], "train":["열차",3.64,118.8,2.7],
	"hall":["대합실",24.0,36.0,0.0], "gate":["개찰구",5.7,1.755,1.04],
	"stairs":["계단",3.5,12.0,0.0], "escalator":["에스컬레이터",3.5,12.0,0.0],
	"exit":["출구",4.8,12.0,0.0], "passage":["연결 통로",4.8,10.0,0.0],
	"pillar":["기둥",1.05,1.05,3.35], "wall":["벽",0.2,5.0,3.0],
	"walk":["인도",5.0,20.0,0.0], "road":["차도",8.0,20.0,0.0]
}
const FLAT = ["platform","hall","passage","road","walk","train"]
const LINKS = ["stairs","escalator","exit"]
const STREET = ["walk","road"]
const SOLID = ["wall","pillar","gate"]
const SCHEMA = "stationlab/1"
const CITY = "stationlab/city/1"
const GROUND_TYPES = ["road","walk","wall","pillar"]
const MAX_ITEMS=5000
const LEVELS = [{"name":"B2 승강장","y":0.0,"outside":false},{"name":"B1 대합실","y":5.4,"outside":false},{"name":"1F 지상","y":10.8,"outside":true}]
var data: Dictionary
var by_id: Dictionary
# Derived only for a playable city, never part of the saved station schema.
var city_starts={}
var _next: int

func _init(template:=true):
	data={"format":SCHEMA, "title":"망포역 K241" if template else "새 역", "levels":LEVELS.duplicate(true),"items":[]}
	index()
	if template: _mangpo()

func index():
	by_id={}
	_next=1
	for obj in data.items:
		by_id[obj.id]=obj
		_next=maxi(_next,obj.id+1)

func add(k:String,level:int,p:Vector2,a:=0.0,w:=-1.0,l:=-1.0,n:="",dy:=0.0,to:=-1):
	var spec=["역",10.,10.,0.] if k=="station" else TYPES[k]
	var obj={"k":k, "id":_next, "n":n if n!="" else spec[0]+" "+str(_next), "level":level,
		"x":p.x, "z":p.y, "w":w if w>0 else spec[1], "l":l if l>0 else spec[2],
		"a":fposmod(a,360.0), "h":spec[3], "dy":dy, "to":to, "dh":0.0}
	if k in LINKS and to<0:
		obj.to=mini(level+1,data.levels.size()-1)
		if obj.to==level: obj.dh=5.4
	data.items.append(obj)
	by_id[_next]=obj
	_next+=1
	return obj

static func center(o)->Vector2:
	return Vector2(o.x,o.z)

static func axis(o)->Vector2:
	# Exact cardinal directions keep adjacent edges and saved exit docks coincident.
	if fmod(o.a,90.)==0.:
		return [Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT][posmod(int(o.a/90.),4)]
	return Vector2(sin(deg_to_rad(o.a)),cos(deg_to_rad(o.a)))

static func right(o)->Vector2:
	var d=axis(o)
	return Vector2(d.y,-d.x)

static func anchor(o,side:float)->Vector2:
	return center(o)+axis(o)*o.l*.5*side

static func shift(o,p:Vector2):
	o.x=snappedf(p.x,.0001)
	o.z=snappedf(p.y,.0001)

static func segment(o,start:Vector2,end:Vector2):
	var d=end-start
	if d.length()<.02: return
	o.l=snappedf(d.length(),.0001)
	o.a=fposmod(rad_to_deg(atan2(d.x,d.y)),360.)
	shift(o,(start+end)*.5)

func y(o)->float:
	return data.levels[o.level].y+o.dy

func top(o)->float:
	if o.k in LINKS: return data.levels[o.to].y+o.dh
	return y(o)+o.h

func outside(o)->bool:
	return o.k in STREET or data.levels[o.level].outside

func nearest_higher(i:int,street:=false)->int:
	var best=-1
	for j in data.levels.size():
		var lev=data.levels[j]
		if lev.y<=data.levels[i].y or (street and not lev.outside): continue
		if best<0 or lev.y<data.levels[best].y: best=j
	return best

func _patch(kind:String,lv:int,r:Array,n:String,dy:=0.0):
	var across=(r[1]-r[0])>(r[3]-r[2])
	return add(kind,lv,Vector2(r[0]+r[1],r[2]+r[3])*.5,90. if across else 0.,r[3]-r[2] if across else r[1]-r[0],r[1]-r[0] if across else r[3]-r[2],n,dy)

func _mangpo():
	# Same X (south), Z (west), and stair origins as the original station.
	for i in ACCESS.EXITS:
		var b=ACCESS.EXITS[i]
		var f=ACCESS.forward(i)
		var e=add("exit",1,Vector2(b.x+6*f.x,b.z+6*f.z),rad_to_deg(ACCESS.yaw(i)),4.8,12.,str(i)+"번 출구",b.y-5.4,2)
		e.num=i
		e.auto=true
		if i in [1,8]: e.mixed=true
	for i in ACCESS.BASE.size():
		_patch("passage",1,ACCESS.BASE[i],["8번 진입","8번 분기","8번 통로","1번 진입","1번 분기","1번 통로","2번 통로","3번 진입","3번 통로"][i])
	for i in ACCESS.UPPER.size():
		_patch("passage",1,ACCESS.UPPER[i],["지하보도","7번 통로","6번 통로","5번 통로","4·5번 분기","4번 통로"][i],1.2)
	_patch("passage",1,[5.76,11.16,35.4,37.],"책나루 진입")
	var half=add("stairs",1,Vector2(8.46,38.2),0.,5.4,2.4,"지하보도 단차",0.,1)
	half.dh=1.2
	_patch("passage",1,[5.76,11.16,39.4,50.],"책나루 통로",1.2)
	_patch("hall",1,[-8.14,22.02,-29.7,29.7],"중앙 대합실")
	_patch("hall",1,[-12.94,29.86,-35.4,-29.7],"동쪽 대합실")
	_patch("hall",1,[-12.94,29.86,29.7,35.4],"서쪽 대합실")
	for island in 2:
		var x=island*16.92
		var s=1-island*2
		var line=x+4.8*s
		var suffix=" "+str(island+1)
		add("platform",0,Vector2(x,0),0.,8.4,118.8,"섬식 승강장"+suffix)
		add("stairs",0,Vector2(x,-18.75),180.,3.5,12.,"동쪽 계단"+suffix,0.,1)
		add("escalator",0,Vector2(x,18.75),0.,3.5,12.,"서쪽 에스컬레이터"+suffix,0.,1)
		for z in [-19.5,19.5]:
			add("gate",1,Vector2(line,z),90.0*s,5.70,1.755,("동쪽" if z<0 else "서쪽")+" 개찰구"+suffix)
		for r in [[-29.7,-22.2],[-16.8,16.8],[22.2,29.7]]:
			add("wall",1,Vector2(line,(r[1]+r[0])/2.),0.,.08,r[1]-r[0],"개찰 경계"+suffix).h=1.15
		for z in [-29.7,29.7]:
			add("wall",1,Vector2(x-.15*s,z),90.,.08,9.90,"개찰 경계"+suffix).h=1.15
		add("wall",1,Vector2(x-5.1*s,0.),0.,.11,59.4,"대합실 벽"+suffix)
		for z in [-9.,0.,9.]:
			for px in [x,line]: add("pillar",1,Vector2(px,z))
		for z in [0.,8.79,-8.79,29.7,-29.7,39.6,-39.6,49.5,-49.5]:
			add("pillar",0,Vector2(x,z),0.,1.33,1.33)
		for lv in 2: add("pillar",lv,Vector2(x,34.15),0.,2.5,2.5,"승강기 구조물"+suffix)
	add("train",0,Vector2(6.02,0.),0.,3.64,118.8,"수인분당선 6량")
	# Walkable rectangles and carriageways from station/road.gd. Surface holes are derived.
	var i=0
	for r in [[-39.4,-23.5,-224.,34.],[-130.,-39.4,22.9,34.],[-39.4,-23.5,51.,182.],[-130.,-39.4,51.,62.6],
			[16.,39.4,-224.,50.],[39.4,108.,36.3,50.],[16.,39.4,69.,182.],[39.4,108.,69.,80.]]:
		i+=1
		_patch("walk",2,r,"인도 "+str(i))
	_patch("road",2,[-23.5,16.,-282.,247.],"덕영대로")
	_patch("road",2,[-196.,-23.5,34.,51.],"영통로 북측")
	_patch("road",2,[16.,169.,50.,69.],"영통로 남측")

static func validate(doc)->String:
	if not doc is Dictionary or doc.get("format") not in [SCHEMA,CITY]: return "지원하지 않는 맵 형식입니다."
	var city=doc.format==CITY
	if not doc.get("title") is String or not doc.get("levels") is Array or not doc.get("items") is Array: return "맵 정보가 없습니다."
	if doc.levels.is_empty() or doc.levels.size()>64 or doc.items.size()>MAX_ITEMS: return "층 또는 시설 개수가 범위를 벗어났습니다."
	for level in doc.levels:
		if not level is Dictionary or not level.get("name") is String or not level.get("outside") is bool: return "층 정보 오류"
		if not _number(level.get("y"),5000): return "층 높이 오류"
	if city and (doc.levels.size()!=1 or not doc.levels[0].outside): return "도시의 지상 층이 올바르지 않습니다."
	var ids={}
	var count=0
	for o in doc.items:
		if not o is Dictionary or not o.get("n") is String or not o.get("k") is String: return "시설 종류 오류"
		if city and o.k=="station":
			if not o.get("station") is Dictionary or o.station.get("format")!=SCHEMA: return "역 파일만 배치할 수 있습니다."
			var err=validate(o.station)
			if err!="": return o.n+" · "+err
			for key in ["pivot_x","pivot_z"]:
				if not _number(o.get(key),1000000): return "역의 중심 좌표가 잘못되었습니다."
			count+=o.station.items.size()
		elif (city and o.k not in GROUND_TYPES) or not TYPES.has(o.k):
			return "시설 종류 오류"
		else: count+=1
		if count>MAX_ITEMS: return "도시의 전체 시설은 최대 %d개입니다."%MAX_ITEMS
		for key in ["id","level","to","x","z","w","l","a","h","dy","dh"]:
			if not _number(o.get(key),1000000): return "시설 속성 오류 · "+key
		for key in ["id","level","to"]:
			if o[key]!=int(o[key]): return "시설 번호 오류"
			o[key]=int(o[key])
		if o.id<=0 or ids.has(o.id) or o.level<0 or o.level>=doc.levels.size(): return "중복 번호 또는 층 오류"
		if o.k in LINKS and (o.to<0 or o.to>=doc.levels.size()): return "도착 층 오류"
		if o.w<.02 or o.l<.02 or (o.k!="station" and maxf(o.w,o.l)>3000) or o.h<0 or o.h>500: return "시설 크기 오류"
		if not o.get("auto",false) is bool or not _number(o.get("owner",-1),1000000): return "접속 설정 오류"
		if o.has("owner"): o.owner=int(o.owner)
		if o.has("group"):
			if not _number(o.group,1000000) or o.group<=0 or o.group!=int(o.group): return "그룹 번호 오류"
			o.group=int(o.group)
		if o.has("dock"):
			if not o.dock is Array or o.dock.size()!=3: return "접속 위치 오류"
			for v in o.dock:
				if not _number(v,1000000): return "접속 위치 오류"
		if not o.get("mixed",false) is bool or not _number(o.get("num",0),99999): return "출구 정보 오류"
		if not o.get("transfer_end",false) is bool or (o.get("transfer_end",false) and o.k!="gate"): return "환승 게이트 정보 오류"
		ids[o.id]=true
	return ""

static func _number(v,max_value:float)->bool:
	return (v is int or v is float) and is_finite(v) and abs(v)<=max_value

static func load_file(path:String):
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>16777216: return "파일을 읽을 수 없습니다."
	var doc=JSON.parse_string(f.get_as_text())
	var msg=validate(doc)
	return msg if msg!="" else doc

func store(path:String)->String:
	var msg=validate(data.duplicate(true))
	if msg!="": return msg
	var temp=path+".writing"
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if not file: return "저장 경로를 확인하세요."
	file.store_string(JSON.stringify(data,"\t",false,true))
	file.flush()
	var err=file.get_error()
	file.close()
	if err!=OK or load_file(temp) is String: return "저장 확인 실패 · 기존 파일은 유지됩니다."
	if DirAccess.rename_absolute(temp,path)!=OK: return "파일을 교체할 수 없습니다."
	return ""
