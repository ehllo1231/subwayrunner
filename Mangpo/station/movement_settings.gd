extends RefCounted
## One schema for the menu, save file, scripted tests and real-time controller.
## Each row holds key, display name, unit, minimum, maximum, step, default.
const PAGES := ["이동", "점프", "시점 · 동작"]
const ROWS := [
	[
		["walk","걷기 속도","m/s",.80,5.,.01,1.76],
		["run","달리기 속도","m/s",3.10,8.80,.01,6.05],
		["walk_accel","걷기 가속도","m/s²",4.,26.,.1,12.8],
		["run_accel","달리기 가속도","m/s²",4.,26.,.1,10.9],
		["brake","제동 강도","%",45.,180.,1.,100.],
		["stairs","계단 이동 속도","%",60.,140.,1.,100.]
	],[
		["height","점프 높이","m",.15,1.20,.01,.49],
		["gravity","중력 가속도","m/s²",10.,30.,.1,16.8],
		["load_ms","도약 준비 시간","ms",0.,180.,5.,65.],
		["steer","공중 방향 전환","m/s²",0.,10.,.05,3.15],
		["buffer_ms","착지 전 입력 허용","ms",0.,250.,5.,130.],
		["landing","착지 반동","%",0.,140.,1.,100.]
	],[
		["fov","질주 시 시야각 증가","°",0.,14.,.1,5.6],
		["shake","시점 흔들림","%",0.,150.,1.,100.],
		["sensitivity","마우스·패드 감도","%",25.,220.,1.,100.],
		["arm","달릴 때 팔 흔들기","%",50.,120.,1.,100.],
		["stride","달리기 보폭","%",80.,120.,1.,100.],
		["breath","대기 호흡","%",0.,150.,1.,100.]
	]
]
var values:Dictionary={}
var path: String

func _init(file:="", restore:=false):
	path=file
	reset()
	if restore and path!="":
		var cfg:=ConfigFile.new()
		if cfg.load(path)==OK:
			for page in ROWS:
				for spec in page:
					var raw=cfg.get_value("movement",spec[0],spec[6])
					if raw is float or raw is int: assign(spec,raw)

func reset():
	for page in ROWS:
		for spec in page: values[spec[0]]=spec[6]

func assign(spec:Array,number:float):
	if is_finite(number):
		values[spec[0]]=clampf(snappedf(number,spec[5]),spec[3],spec[4])

func save() -> Error:
	if path=="": return OK
	var cfg:=ConfigFile.new()
	for key in values: cfg.set_value("movement",key,values[key])
	return cfg.save(path)
