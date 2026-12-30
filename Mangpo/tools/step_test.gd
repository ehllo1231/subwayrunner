extends SceneTree
## Headless check for shoe contacts. No file or bus changes.
const Feet = preload("res://station/footsteps.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var cases := {
		Vector3(2., 0., 18.): Feet.Floor.PLATFORM,
		Vector3(.8, 2.7, -18.): Feet.Floor.PLATFORM,
		Vector3(-.8, 2.7, 18.): Feet.Floor.METAL,
		Vector3(17.72, 5.4, 24.5): Feet.Floor.METAL,
		Vector3(8.46, 5.4, 18.): Feet.Floor.HALL,
		Vector3(32.28, 8.1, -103.): Feet.Floor.METAL,
		Vector3(-27.02, 8.1, -147.8): Feet.Floor.METAL,
		Vector3(30.9, 8.1, -103.): Feet.Floor.HALL,
		Vector3(-27.02, 10.8, -154.4): Feet.Floor.PAVEMENT
	}
	for pos in cases:
		assert(Feet._floor_at(pos) == cases[pos])
	var steps := Feet.new()
	root.add_child(steps)
	var count:=0
	for action in Feet.TAKES:
		for pair in steps.samples[action]:
			for side in pair.size():
				var wave:AudioStreamWAV=pair[side]
				assert(wave.format==AudioStreamWAV.FORMAT_16_BITS)
				assert(wave.stereo and wave.mix_rate==44100 and wave.get_length()>.15)
				var pcm:=wave.data
				var peak:=0
				var l:=0.
				var r:=0.
				var onset:=-1
				for i in range(0,pcm.size(),4):
					var a:=pcm.decode_s16(i)
					var b:=pcm.decode_s16(i+2)
					peak=maxi(peak,maxi(absi(a),absi(b)))
					l+=a*a
					r+=b*b
					if onset<0 and absi(a)>2000: onset=i/4
				assert(peak>6000 and peak<32500)
				assert(onset>=0 and onset<1200)
				if pair.size()==2: assert((l>r)==(side==0))
				count+=1
	for pos in cases:
		for pace in [1.8, 2.81, 3., 4.5, 5., 6.05]:
			for running in [false,true]:
				var slot=steps._next
				steps.step(pos,true,pace,0.,running)
				var prefix="sprint" if running else "walk"
				assert(steps._players[slot].stream.resource_path.begins_with("res://sfx/"+prefix+"_"))
		steps.takeoff(4.5)
		steps.step(pos,true,0.,.8)
	await create_timer(.75,true,false,true).timeout
	steps.free()
	await create_timer(.12,true,false,true).timeout
	print("Verified ",count," ElevenLabs WAV files and ",cases.size()," surface probes")
	quit()
