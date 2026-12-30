extends SceneTree
const Runner = preload("res://station/runner_body.gd")
const Locomotion = preload("res://station/locomotion.gd")
const Walk = preload("res://station/walk.gd")

var invalid := 0
var arm_max := 1.
var leg_max := 1.
var wrist_speed := 0.
var foot_speed := 0.
var penetration := 0.
var level_samples := 0
var resets := {}
var prev := {}

func check(cond:bool, msg:String):
	if not cond:
		if invalid<10: push_error(msg)
		invalid+=1

func evaluate(body, move, dt:float):
	check(body.get_child_count()==14,"Missing body part")
	for part:MeshInstance3D in body.get_children():
		check(part.transform.is_finite(),"Infinite transform")
		check(part.layers == 256,"Incorrect layer")
		if dt<=0.:
			if resets.has(part.name):
				check(part.transform.is_equal_approx(resets[part.name]),"Restart mismatch "+part.name)
			else:
				resets[part.name] = part.transform
		elif part.name.begins_with("Hand"):
			wrist_speed = maxf(wrist_speed,part.position.distance_to(prev[part.name])/dt)
		elif part.name.begins_with("Foot"):
			var rate=part.position.distance_to(prev[part.name])/dt
			if rate>15. and rate>foot_speed:
				print("foot spike ",part.name," at ",move.anchor," phase ",move.phase," air ",move.air," prev ",prev[part.name]," pos ",part.position)
			foot_speed = maxf(foot_speed,rate)
			if is_equal_approx(move.anchor.y,1.62) and move.anchor.x>2.:
				level_samples += 1
				var tread := minf((part.transform*Vector3(0.,-.098,.047)).y,(part.transform*Vector3(0.,-.098,-.121)).y)
				penetration = maxf(penetration,-move.height-tread)
		elif part.name.begins_with("Shin"):
			leg_max = maxf(leg_max,part.basis.y.length())
		elif part.name.begins_with("Sleeve"):
			arm_max = maxf(arm_max,part.basis.y.length())
		prev[part.name] = part.position

func stair_views(body,walker):
	# Test each sample of both flights at 30 Hz. This measures line of sight
	# past the trouser knee, independently of lighting or screen resolution.
	var dt := 1./30.
	for track in [[Vector3(.66,1.62,-10.46),5,52],[Vector3(-56.97,12.42,55.9),20,-1]]:
		var move := Locomotion.new(track[0])
		var angle=0. if track[2]>0 else -PI/2.
		body.pose(move.pose(0.,0.),walker,0.)
		var seen := 0
		var count := 0
		for frame in 130:
			if frame==track[2]: move.request_jump()
			move.advance(walker,dt,Vector3.FORWARD if frame>=2 else Vector3.ZERO,angle,frame>=track[1])
			body.pose(move.pose(angle,-1.35),walker,dt)
			var eye:Vector3 = move.camera_position(0.,false)-body.position
			var visibility := 0.
			for side in ["L","R"]:
				var shin := body.get_node("Shin"+side) as Node3D
				var foot := body.get_node("Foot"+side) as Node3D
				var toe := foot.transform*Vector3(0.,0.,-.168)
				var thigh := body.get_node("Thigh"+side) as Node3D
				var ray := Geometry3D.get_closest_points_between_segments(eye,toe,shin.position,thigh.position)
				var clearance := ray[0].distance_to(ray[1])
				ray = Geometry3D.get_closest_points_between_segments(eye,toe,shin.position,shin.position.lerp(foot.position,.66))
				clearance = minf(clearance,ray[0].distance_to(ray[1]))
				if toe.z<shin.position.z:
					visibility = maxf(visibility,clearance)
			if absf(move.stairs)>.72:
				count+=1
				if visibility>.08: seen+=1
		print("Stair gait toe clearance ",seen,"/",count)
		check(count>=50 and seen>count*.5,"Toes consistently obscured on steps")

func _initialize():
	var body := Runner.new()
	var walker := Walk.new([])
	walker.add_pavement(Rect2(-75.,52.,19.7,9.))
	root.add_child(body)
	var dt := 1./120.
	var poses := 0
	for scenario in [
		[Vector3(2.5,1.62,42.), Vector3.FORWARD, false],
		[Vector3(2.5,1.62,42.), Vector3.FORWARD, true],
		[Vector3(2.5,1.62,-42.), Vector3.BACK, true],
		[Vector3(-2.5,1.62,27.), Vector3.RIGHT, true],
		[Vector3(0.,1.62,-12.), Vector3.FORWARD, true],
		[Vector3(.89,1.62,12.), Vector3.BACK, true],
		[Vector3(0.,7.02,-25.), Vector3.BACK, false],
		[Vector3(2.5,1.62,3.), Vector3.ZERO, false],
		[Vector3(-57.1,12.42,55.92), Vector3.RIGHT, true],
	]:
		var move := Locomotion.new(scenario[0])
		body.pose(move.pose(0.,0.),walker,0.)
		evaluate(body,move,0.)
		for frame in 780:
			if frame==196:
				move.request_jump()
			move.advance(walker,dt,scenario[1] if frame<675 else Vector3.ZERO,0.,scenario[2])
			body.pose(move.pose(0.,0.),walker,dt)
			evaluate(body,move,dt)
			poses+=1
	stair_views(body,walker)
	check(arm_max<1.002 and leg_max<1.025,"IK chain overstretched")
	check(wrist_speed<6.21 and foot_speed<15.,"Abrupt joint motion")
	check(level_samples>5000 and penetration<.001,"Flat ground contact")
	print("Maximum length factors, arm ",arm_max," leg ",leg_max)
	print("Peak joint speed, wrist ",wrist_speed," foot ",foot_speed," floor overlap ",penetration)
	print("Runner poses checked ",poses,", failed ",invalid)
	body.free()
	quit(1 if invalid else 0)
