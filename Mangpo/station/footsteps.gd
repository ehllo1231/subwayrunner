extends Node
## Pre-cut ElevenLabs shoe contacts. All events come from the player's gait,
## including a change of surface halfway through a stride.
const Walk = preload("res://station/walk.gd")
enum Floor { PLATFORM, HALL, METAL, PAVEMENT }
const TAKES := {"walk":4, "sprint":3, "metal":4, "outside":6, "land":1, "push":2}
const VOICES := 5
var samples:Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _last:Dictionary = {}
var _next := 0
var _rng := RandomNumberGenerator.new()

func _ready():
	for kind in TAKES:
		samples[kind]=[]
		for index in TAKES[kind]:
			var pair:Array[AudioStreamWAV]=[]
			for side in (["C"] if kind in ["land","push"] else ["L","R"]):
				var clip=load("res://sfx/%s_%d%s.wav"%[kind,index,side])
				pair.append(clip)
			samples[kind].append(pair)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_players.append(voice)

func _play(kind:String, left:bool, db:float, pitch:float):
	var count:int=TAKES[kind]
	var index:=_rng.randi_range(0,count-1)
	if count>1 and index==_last.get(kind,-1):
		index=(index+_rng.randi_range(1,count-1))%count
	_last[kind]=index
	var pair:Array=samples[kind][index]
	var voice:=_players[_next]
	_next=(_next+1)%VOICES
	voice.stream=pair[0 if left or pair.size()==1 else 1]
	voice.volume_db=db+_rng.randf_range(-.55,.55)
	voice.pitch_scale=pitch*_rng.randf_range(.961,1.044)
	voice.play()

func takeoff(speed:float):
	_play("push",true,-17.+smoothstep(0.,6.,speed)*2.,1.01)

func step(pos:Vector3, left:bool, speed:float, impact:float, running:=false):
	var floor_id:=_floor_at(pos)
	var surface:="metal" if floor_id==Floor.METAL else ("outside" if floor_id==Floor.PAVEMENT else "")
	if impact>0.:
		_play("land",left,-14.5+6.6*impact,1.05-.14*impact)
		if surface!="": _play(surface,left,-17.4+.9*impact,.93)
		return
	var pace:=smoothstep(.65,5.5,speed)
	var db:=lerpf(-16.4,-10.8,pace)
	# Surface texture is a quiet second layer. Only the requested gait picks the shoe.
	_play("sprint" if running else "walk",left,db,1.+.026*pace)
	if surface!="": _play(surface,left,db-6.5,.95+.12*pace)

static func _floor_at(p: Vector3) -> int:
	# Both tracks have metal landing plates at the ends of the +Z escalators.
	var dx := absf(p.x - (0. if p.x < Walk.SPINE else 2. * Walk.SPINE))
	if p.z >= 12.75 and p.z <= 24.75 and dx < 1.58 and p.y <= Walk.B1 + .03:
		return Floor.METAL
	# Exits 1 and 8 have an escalator beside the stone staircase.
	for id in [1, 8]:
		var local := Walk.Access.local(id,p)
		if local.x < -.7 and local.x > -2.03 and local.z >= 0. and local.z <= 12.:
			return Floor.METAL
	if p.y >= Walk.STREET - .03:
		return Floor.PAVEMENT
	return Floor.HALL if p.y >= Walk.B1 - .03 else Floor.PLATFORM
