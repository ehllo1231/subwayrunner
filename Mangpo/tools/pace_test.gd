extends SceneTree
## Observe the actual WAV selected by the live player's footfall callback.
var scene
var gait=""
var calls=0
var faults=0
func _initialize():
	verify.call_deferred()
func heard(_at,_left,_speed,impact):
	if impact>0.:return
	var bank=scene.steps
	var wave=bank._players[posmod(bank._next-1,bank.VOICES)].stream
	if not wave.resource_path.begins_with("res://sfx/"+gait+"_"):
		faults+=1
		push_error("Unexpected shoe "+wave.resource_path+" for "+gait)
	calls+=1
func verify():
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.muted=false
	for hz in [30,60,144]:
		for v in [1.76,2.81,3.,5.]:
			scene.controls.values.walk=v
			scene.controls.values.run=6.05
			scene.goto_view(0)
			scene.motion.footfall.connect(heard)
			for sprint in [false,true,false]:
				gait="sprint" if sprint else "walk"
				var previous=calls
				for frame in hz*2:scene.drive(1./hz,Vector3.FORWARD,sprint)
				if calls-previous<3 or absf(scene.motion.speed-(6.05 if sprint else v))>.01:
					faults+=1
					push_error("Bad cadence or speed")
			print("Walk / Shift / walk at ",v," m/s and ",hz," Hz verified")
	print("Step selections ",calls," failed ",faults)
	for voice in scene.steps._players: voice.stop()
	scene.free()
	await create_timer(.18,true,false,true).timeout
	quit(1 if faults else 0)
