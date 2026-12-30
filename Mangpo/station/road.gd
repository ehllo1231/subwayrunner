extends "res://station/geometry.gd"
## +X south, +Z west, metres. Simplify the skew of Yeongtong-ro into two
## offset approaches. Exit locations come from the same plan as the stairs.
const City = preload("res://station/city.gd")
const Palette = preload("res://station/palette.gd")
const Walk = preload("res://station/walk.gd")
const CARS = [
	preload("res://road/silver-sedan-car.glb"),
	preload("res://road/black-sedan-car.glb"),
	preload("res://road/white-crossover-suv.glb"),
	preload("res://road/modern-commuter-scooter.glb")
]
const CENTRE := -3.75
const ROAD := -.136
const HALF := 19.75
const CROSS := 2.70
const TOP := Basis(Vector3.RIGHT, -PI/2.)
var walker
var sun: DirectionalLight3D
var sky: Sky
var patch := ShaderMaterial.new()
var voids: Array[Rect2] = []
var reserved: Array[Rect2] = []
var rng := RandomNumberGenerator.new()

func _rect(at: Vector3, size: Vector2) -> Rect2:
	return Rect2(Vector2(at.x,at.z) - size*.5,size)

func _obstacle(at: Vector3, size: Vector2) -> void:
	var bounds := _rect(at,size)
	walker.add_street_obstacle(bounds)
	reserved.append(bounds.grow(.24))

func _free(at: Vector3, size: Vector2) -> bool:
	var area := _rect(at,size)
	for bounds in reserved:
		if bounds.intersects(area):
			return false
	return true

func car(at: Vector3, id: int, yaw: float) -> void:
	var scooter := id == 3
	if scooter:
		_obstacle(at, Vector2(.94,1.98))
	var model: Node3D = CARS[id].instantiate()
	var vehicle: MeshInstance3D = model.find_children("*","MeshInstance3D")[0]
	var bounds := vehicle.get_aabb()
	var ratio := (1.82 if scooter else 4.43)/bounds.size.z
	vehicle.visibility_range_end = 98. if scooter else 182.
	vehicle.visibility_range_end_margin = 5.
	model.position = at + Vector3.UP * (.009 - bounds.position.y * ratio)
	model.rotation.y = yaw
	model.scale = Vector3.ONE * ratio
	root.add_child(model)
	var q := QuadMesh.new()
	q.size = Vector2(1.36,2.15) if scooter else Vector2(2.74,5.67)
	put(q,patch,at+Vector3.UP*.011,Basis(Vector3.UP,yaw)*TOP)

func city(kind: String, at: Vector3, yaw:=.0, scale:=Vector3.ONE) -> Node3D:
	var p: Node3D = pivot(at,yaw)
	p.scale = scale
	City.new(p,m).build(kind)
	if kind in ["tree","rack","lamp","bike"]:
		var size: Vector2 = {"tree":Vector2(1.27,1.27),"rack":Vector2(5.20,2.32),
			"lamp":Vector2(.51,.51),"bike":Vector2(.65,1.81)}[kind]
		size *= Vector2(scale.x,scale.z)
		if absf(sin(yaw))>.70: size = Vector2(size.y,size.x)
		_obstacle(at,size)
		if kind=="tree":
			for node: GeometryInstance3D in p.find_children("*","GeometryInstance3D"):
				node.visibility_range_end = 110.
				node.visibility_range_end_margin = 6.
	return p

func _setup() -> void:
	var palette = Palette.new()
	patch.shader = preload("res://station/contact.gdshader")
	m.pavement = palette.shader(preload("res://station/sidewalk.gdshader"),{"albedo":preload("res://surfaces/pavement_02_Diffuse.jpg")})
	var a := StandardMaterial3D.new()
	a.albedo_texture = preload("res://surfaces/asphalt_02_Diffuse.jpg")
	a.normal_enabled = true
	a.normal_texture = preload("res://surfaces/asphalt_02_nor_gl.jpg")
	a.normal_scale = .63
	a.roughness_texture = preload("res://surfaces/asphalt_02_arm.jpg")
	a.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	a.ao_enabled = true
	a.ao_texture = a.roughness_texture
	a.uv1_triplanar = true
	a.uv1_world_triplanar = true
	a.uv1_scale = Vector3.ONE * .25
	a.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.road = a
	m.cycle = a.duplicate()
	m.cycle.albedo_color = Color(1.18,.51,.43)
	m.office = palette.plain("566d80",.28,.26)
	m.azure = palette.plain("326471",.22,.34)
	m.scrim = palette.plain("884d41",.72)
	m.pearl = palette.plain("d9d4c6",.48)
	m.tint = palette.plain("5f6862",.27,.26)
	m.line = palette.plain("eee9d8",.78)
	m.stripe = palette.plain("eaa430",.79)
	m.traffic = palette.finish("3a4548",.41,.54)
	m.light_red = palette.plain("fc2519",.41,.09,3.)
	for name in ["deogyeong","yeongtong","junction","walk"]:
		var mat: StandardMaterial3D = palette.plain("ffffff",.56)
		mat.albedo_texture = load("res://road/"+name+".png")
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.texture_repeat = false
		if name=="walk":
			mat.emission_enabled = true
			mat.emission = Color.BLACK
			mat.emission_texture = mat.albedo_texture
			mat.emission_energy_multiplier = 1.9
		m["road_"+name] = mat
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54.,-32.,0.)
	sun.light_energy = 1.96
	sun.light_color = Color("fff2db")
	sun.shadow_enabled = true
	sun.shadow_bias = .033
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 85.
	root.add_child(sun)
	sky = Sky.new()
	var light = PanoramaSkyMaterial.new()
	light.panorama = preload("res://road/sky.hdr")
	light.energy_multiplier = .68
	sky.sky_material = light

func build(walk) -> void:
	walker = walk
	rng.seed = 2410241
	_setup()
	for id in Walk.EXITS:
		var origin: Vector3 = Walk.EXITS[id]
		origin.y = 0.
		var forward: Vector3 = Walk.forward(id)
		var across := Vector3.UP.cross(forward)
		var hole := _rect(origin+forward*6.,Vector2(12.,4.8) if absf(forward.x)>.5 else Vector2(4.8,12.))
		voids.append(hole)
		reserved.append(hole.grow(.19))
		reserved.append(_rect(origin+forward*14.5,Vector2(5.2,5.2)))
		var entry := origin+forward*12.
		# Seal the strip under the canopy wall where the stone facing stops
		# a few centimetres short of the nominal 4.8 metre opening.
		var stair_basis := Basis(Vector3.UP,atan2(forward.x,forward.z))
		for edge in [-1.,1.]:
			box(origin+forward*6.+across*2.385*edge-Vector3.UP*.069,Vector3(.138,.135,12.),"gray",stair_basis)
		box(origin-Vector3.UP*.069,Vector3(4.8,.135,.14),"gray",stair_basis)
		for i in range(-7,8):
			tactile(entry+forward*.45+across*(i*.3))
		for i in 5:
			tactile(entry+forward*(.75+.3*i),i==4,absf(forward.x)>.5)
		# Connect to the long tactile strips beside each entrance.
		var outer: float = {1:34.8,2:39.6,3:34.8,4:-36.,5:59.7,6:25.5,7:-36.,8:-36.}[id]
		var offset := outer-entry.x if absf(forward.z)>.5 else outer-entry.z
		var along := Vector3.RIGHT if absf(forward.z)>.5 else Vector3.BACK
		for i in range(1,maxi(2,roundi(absf(offset)/.3))):
			tactile(entry+forward*1.95+along*(signf(offset)*i*.3),false,absf(along.x)>.5)
	# Paved quadrants, with independent walkable boundaries at storefronts.
	_quarter(Rect2(-196.,-282.,172.5,316.),Rect2(-39.4,-224.,15.9,258.),Rect2(-130.,22.9,90.6,11.1))
	_quarter(Rect2(-196.,51.,172.5,196.),Rect2(-39.4,51.,15.9,131.),Rect2(-130.,51.,90.6,11.6))
	_quarter(Rect2(16.,-282.,153.,332.),Rect2(16.,-224.,23.4,274.),Rect2(39.4,36.3,68.6,13.7))
	_quarter(Rect2(16.,69.,153.,178.),Rect2(16.,69.,23.4,113.),Rect2(39.4,69.,68.6,11.))
	box(Vector3(CENTRE,ROAD-.12,-17.5),Vector3(39.5,.24,529.),m.road)
	box(Vector3(-109.75,ROAD-.12,42.5),Vector3(172.5,.24,17.),m.road)
	box(Vector3(92.5,ROAD-.12,59.5),Vector3(153.,.24,19.),m.road)
	_approach(Vector3(CENTRE,0.,29.),PI,HALF,6,311.,0)
	_approach(Vector3(CENTRE,0.,74.),0.,HALF,6,173.,1)
	_approach(Vector3(-29.,0.,42.5),-PI*.5,8.5,3,167.,2)
	_approach(Vector3(21.,0.,59.5),PI*.5,9.5,3,148.,3)
	# Dashed guide marks describe the offset of the two Yeongtong-ro legs.
	var start := Vector3(-23.5,ROAD+.004,42.5)
	var end := Vector3(16.,ROAD+.004,59.5)
	var angle := atan2(end.x-start.x,end.z-start.z)
	for i in 13:
		box(start.lerp(end,(i+.5)/13.),Vector3(.104,.006,1.05),m.line,Basis(Vector3.UP,angle))
	_tactile_routes()
	for x in [-37.71,21.76]:
		_cycle_path(x,-221.,20.)
		_cycle_path(x,83.,180.)
	_blocks()
	_furnish()
	flush()

func _quarter(slab: Rect2, main: Rect2, side: Rect2) -> void:
	# Subtract each staircase from both the paving geometry and the walkable deck.
	for part in _cut(slab):
		var c := part.get_center()
		box(Vector3(c.x,-.084,c.y),Vector3(part.size.x,.168,part.size.y),m.pavement)
	for walk_area in [main,side]:
		for part in _cut(walk_area):
			walker.add_pavement(part)

func _cut(area: Rect2) -> Array[Rect2]:
	var parts: Array[Rect2] = [area]
	for hole in voids:
		var output: Array[Rect2] = []
		for r in parts:
			if not r.intersects(hole):
				output.append(r)
				continue
			var cut := r.intersection(hole)
			for piece: Rect2 in [
				Rect2(r.position.x,r.position.y,r.size.x,cut.position.y-r.position.y),
				Rect2(r.position.x,cut.end.y,r.size.x,r.end.y-cut.end.y),
				Rect2(r.position.x,cut.position.y,cut.position.x-r.position.x,cut.size.y),
				Rect2(cut.end.x,cut.position.y,r.end.x-cut.end.x,cut.size.y)]:
				if piece.has_area(): output.append(piece)
		parts = output
	return parts

func _approach(at: Vector3, yaw: float, half: float, lanes: int, length: float, branch: int) -> void:
	# Each local +Z axis points away from the centre. Right-hand inbound
	# traffic therefore occupies the positive local X lanes.
	var b := Basis(Vector3.UP,yaw)
	var lane := (half-.19)/lanes
	var width := 2.*half
	var deck := Vector2(width+.6,2.*CROSS) if branch < 2 else Vector2(2.*CROSS,width+.6)
	walker.add_pavement(_rect(at,deck))
	box(at+Vector3.DOWN*.08,Vector3(width,.16,2.*CROSS),m.road,b)
	var bars := roundi(width/.90)
	for i in bars:
		var x := width*((i+.5)/bars-.5)
		box(at+b*Vector3(x,.002,0.),Vector3(.437,.005,CROSS*2.-.06),m.line,b)
	for s: float in [-1.,1.]:
		# Raised zebra deck, short ramps and flush kerbs across the full width.
		var ramp := b * Basis(Vector3.RIGHT,atan2(-ROAD,1.3)*s)
		box(at+b*Vector3(0.,ROAD*.5,(CROSS+.65)*s)-ramp.y*.08,Vector3(width,.16,1.3071),m.road,ramp)
		for j in range(-8,9):
			tactile(at+b*Vector3(s*(half+.36),0,j*.3))
		for j in range(-3,floori(length/1.24)):
			var dist := j*1.24+.62
			if absf(dist)<CROSS: continue
			box(at+b*Vector3(s*(half+.093),-.065,dist),Vector3(.186,.143,1.235),"gray",b)
		for dx in [.106,half-.25,half-.435]:
			box(at+b*Vector3(s*dx,ROAD+.004,(length+4.1)*.5),Vector3(.109,.007,length-4.1),m.stripe,b)
		for j in range(1,lanes):
			var x: float = j*lane*s
			for k in range(6,floori(length-2.),6):
				box(at+b*Vector3(x,ROAD+.004,k),Vector3(.119,.007,2.7),m.line,b)
		_signals(at+b*Vector3((half+.62)*s,0,-3.49*s),yaw,s,branch,half)
	box(at+b*Vector3(half*.5,ROAD+.004,5.17),Vector3(half-.39,.007,.51),m.line,b)
	# Straight and turning arrows with a solid paint head and stem.
	for i in lanes:
		var x := (i+.5)*lane
		for dist in [22.,55.,97.]:
			var base: Vector3 = at+b*Vector3(x,ROAD+.005,dist)
			var direction := -1 if i==0 else (1 if i==lanes-1 else 0)
			box(base+b.z*.57,Vector3(.175,.007,2.64),m.line,b)
			var tip := base-b.z*.74
			var mark := b
			if direction!=0:
				box(tip+b.x*direction*.25,Vector3(.59,.007,.175),m.line,b)
				tip += b.x*direction*.46
				mark = b*Basis(Vector3.UP,-direction*PI/2.)
			for side in [-1.,1.]:
				box(tip+mark*Vector3(.195*side,0,-.285),Vector3(.144,.008,.78),m.line,mark*Basis(Vector3.UP,-side*.61))
		# Waiting traffic stops clear of the crossing. Keep sight down each road.
		var queue := 1 + int((i+branch)%3 == 0)
		for n in queue:
			var dist := 8.45 + n*6.2 + rng.randf_range(-.4,.72)
			car(at+b*Vector3(x,ROAD,dist),(i+branch+n)%3,yaw+PI)
	for i in range(0,ceili((length-32.)/23.)):
		var dist := 28.+23.*i+rng.randf_range(-4.,4.)
		var s := -1. if i%3!=2 else 1.
		var x := (rng.randi_range(0,lanes-1)+.5)*lane*s
		car(at+b*Vector3(x,ROAD,dist),rng.randi_range(0,2),yaw+(PI if s>0 else 0.))
	# Offset the tree rows to avoid the bicycle shelters and entrance markers.
	for s: float in [-1.,1.]:
		for i in range(12,mini(225,floori(length-3.)),12):
			var p := at+b*Vector3(s*(half+.65),0,i+2.6)
			if i%36==0 and _free(p,Vector2(1.,1.)):
				city("lamp",p,yaw-s*PI/2.)
			if i<165 and not (branch==0 and s>0. and i==36):
				p = at+b*Vector3(s*(half+1.13),0,i-2.9)
				if _free(p,Vector2(2.1,2.1)):
					city("tree",p,rng.randf_range(-PI,PI),Vector3.ONE*rng.randf_range(.85,1.08))

func _signals(base: Vector3, yaw: float, side: float, branch: int, half: float) -> void:
	var b := Basis(Vector3.UP,yaw)
	var h := 6.66 if side>0. else 3.75
	var up := Vector3.UP
	_obstacle(base,Vector2(.44,.44))
	cyl(base+up*.052,.215,.098,m.traffic,24)
	cyl(base+up*.314,.157,.48,m.traffic,20,Basis.IDENTITY,.74)
	cyl(base+up*(.34+h*.5),.106,h,m.traffic,24,Basis.IDENTITY,.74)
	for i in 3:
		cyl(base+up*(.70+i*.208),.109,.072,"yellow",24)
	# Pedestrian heads face the opposite footway.
	var ped_yaw := yaw-side*PI/2.
	var ped := Basis(Vector3.UP,ped_yaw)
	var head := base+up*2.85+ped.z*.223
	box(head,Vector3(.389,.802,.265),m.traffic,ped)
	for s: float in [-1.,1.]:
		var lens: Vector3 = head+up*.19*s
		box(lens+ped.z*.144,Vector3(.345,.341,.053),"black",ped)
		box(lens+ped*Vector3(0,.165,.216),Vector3(.354,.015,.141),m.traffic,ped)
		if s<0.: face(lens+ped.z*.174,Vector2(.31,.31),m.road_walk,ped_yaw)
	if side<0.: return
	var arm := 11.75 if half>12. else 7.45
	var origin := base+up*6.36
	bar(origin+b.x*.24,origin-b.x*arm,.082,m.traffic)
	bar(origin+up*.44,origin-b.x*(arm*.78),.017,"steel")
	bar(origin-up*.91,origin-b.x*1.84,.048,m.traffic)
	for u in [1.21,arm-.31]:
		cyl(origin-b.x*u,.096,.081,"steel",24,Basis(Vector3.BACK,PI/2.))
	var board := origin-b.x*2.13-up*.59
	box(board,Vector3(3.36,1.05,.078),"aluminium",b)
	face(board+b.z*.044,Vector2(3.32,1.01),m.road_yeongtong if branch<2 else m.road_deogyeong,yaw)
	face(board-b.z*.044,Vector2(3.32,1.01),m.road_junction,yaw+PI)
	for u in [1.,3.21]:
		box(origin-b.x*u-up*.587-b.z*.064,Vector3(.044,1.10,.036),"steel",b)
	var offsets := [5.37,arm-1.18] if half>12. else [arm-1.20]
	for u in offsets:
		var center: Vector3 = origin-b.x*u-up*.52
		for s in [-1.,1.]:
			box(center+b.x*s*.72+up*.402,Vector3(.082,.297,.096),m.traffic,b)
		box(center,Vector3(1.92,.558,.282),m.traffic,b)
		box(center+b.z*.14,Vector3(1.86,.488,.067),"black",b)
		for j in 4:
			var pt := center+b*Vector3((j-1.5)*.449,0,.193)
			cyl(pt,.187,.055,m.traffic,32,b*TOP)
			cyl(pt+b.z*.031,.153,.029,m.light_red if j==0 else "black",32,b*TOP)
			box(pt+b*Vector3(0,.181,.133),Vector3(.376,.027,.26),m.traffic,b)
			for s in [-1.,1.]:
				box(pt+b*Vector3(.184*s,.095,.118),Vector3(.018,.174,.218),m.traffic,b)

func _route(a: Vector3, b: Vector3) -> void:
	var count := maxi(1,roundi(a.distance_to(b)/.30))
	for i in count:
		var p := a.lerp(b,float(i)/count)
		if _free(p,Vector2(.27,.27)):
			tactile(p,false,absf(a.x-b.x)>.01)

func _tactile_routes() -> void:
	for x in [-36.,34.8]:
		_route(Vector3(x,0,-225.),Vector3(x,0,25.5 if x<0. else 39.6))
		_route(Vector3(x,0,59.7 if x<0. else 75.),Vector3(x,0,183.))
	for z in [25.5,59.7]:
		_route(Vector3(-130.,0,z),Vector3(-29.,0,z))
		_route(Vector3(-29.,0,z),Vector3(-29.,0,33.5 if z<40. else 51.5))
	for z in [39.6,75.]:
		_route(Vector3(108.,0,z),Vector3(21.,0,z))
		_route(Vector3(21.,0,z),Vector3(21.,0,49.5 if z<50. else 69.5))
	# Complete the two long corner kerbs formed by the offset side streets.
	for i in 2:
		var x := -23.6 if i==0 else 16.1
		var start := 51. if i==0 else 32.72
		var length := 19.28 if i==0 else 17.28
		var n := ceili(length/1.24)
		for j in n:
			box(Vector3(x,-.065,start+(j+.5)*length/n),Vector3(.19,.143,length/n-.005),"gray")
		_rail(Vector3(x+signf(x)*.16,0,start+1.85),Vector3(x+signf(x)*.16,0,start+length-1.85))
	for z in [29.,74.]:
		_route(Vector3(-24.08,0,z),Vector3(-36.,0,z))
		_route(Vector3(16.58,0,z),Vector3(34.8,0,z))

func _rail(a: Vector3, b: Vector3) -> void:
	var n := ceili(a.distance_to(b)/2.25)
	for j in n+1:
		var pt := a.lerp(b,float(j)/n)
		cyl(pt+Vector3.UP*.49,.045,.98,m.traffic,16)
		cyl(pt+Vector3.UP*.04,.082,.074,m.traffic,16)
		cyl(pt+Vector3.UP*.996,.052,.053,"steel",16)
		cyl(pt+Vector3.UP*.841,.047,.044,"yellow",16)
	for y in [.31,.69,.958]:
		bar(a+Vector3.UP*y,b+Vector3.UP*y,.021 if y<.9 else .031,"steel")
	_obstacle((a+b)*.5,Vector2(absf(a.x-b.x)+.12,absf(a.z-b.z)+.12))

func _cycle_path(x: float, first: float, last: float) -> void:
	# The red cycle strip continues beside the tactile route, clear of
	# stair voids, waiting passengers and the transverse pedestrian lanes.
	var center := Vector3(x,.001,(first+last)*.5)
	box(center,Vector3(1.54,.003,last-first),m.cycle)
	for side in [-1.,1.]:
		box(center+Vector3.RIGHT*.796*side,Vector3(.054,.003,last-first),m.line)
	for z in range(ceili(first+11.),floori(last-3.),29):
		var p := Vector3(x,.004,z)
		for side in [-1.,1.]:
			for i in 16:
				var angle := TAU*i/16.
				box(p+Vector3(.208*cos(angle),0,.334*side+.208*sin(angle)),
					Vector3(.038,.002,.088),m.line,Basis(Vector3.UP,-angle))
		var outline := [Vector2(0,-.334),Vector2(.281,-.235),Vector2(.027,-.033),
			Vector2(0,-.334),Vector2(.315,-.243),Vector2(.29,.169),
			Vector2(.027,-.033),Vector2(.29,.169),Vector2(0,.334),
			Vector2(.39,.11),Vector2(.402,.216)]
		for i in outline.size()-1:
			var a: Vector2 = outline[i]
			var b: Vector2 = outline[i+1]
			box(p+Vector3(a.x+b.x,0,a.y+b.y)*.5,Vector3(.044,.002,a.distance_to(b)),m.line,
				Basis(Vector3.UP,atan2(b.x-a.x,b.y-a.y)))
		box(p+Vector3(.32,0,-.24),Vector3(.063,.002,.168),m.line)

func _blocks() -> void:
	# Shop fronts are set back from the outer tactile strip. Vary the frontage,
	# depth of forecourts and upper floor count, keeping each party wall clear.
	for side: float in [-1.,1.]:
		for west: float in [-1.,1.]:
			var north: bool = side<0.
			var start: float = (22.6 if west<0 else 62.9) if north else (36.1 if west<0 else 80.3)
			var along := start
			var n := 11 if west<0. else 6
			for j in n:
				var width := rng.randf_range(18.2,23.0)
				var z: float = along+west*(width*.5+.35)
				var x: float = side*(46.9+rng.randf_range(.1,1.04))
				# Long podium and residential blocks behind the eastern entrances.
				if j>6 and (j==8 or j==10):
					city("tower",Vector3(side*49.,0,z),-side*PI*.5,Vector3(width/25.,rng.randf_range(.69,1.16),1.))
				else:
					var floors := rng.randi_range(4,8)
					if j==0: floors = (9 if west<0 else 6) if north else (5 if west<0 else 7)
					if j==1 and north and west<0.: floors = 5
					_shop_row(Vector3(x,0,z),-side*PI*.5,width,floors,j+2*int(north)+3*int(west>0.))
				along += west*(width+.80)
			# Secondary road facades face across Yeongtong-ro. Leave a passage
			# at the back of the corner shops, clear of entrances 2, 5 and 6.
			for j in (5 if north else 4):
				var x: float = side*(67.2+j*21.64)
				var z: float = start+west*(7.95+rng.randf_range(-.25,.41))
				_shop_row(Vector3(x,0,z),PI if west>0 else 0.,20.94,rng.randi_range(3,7),2*j+int(north)+3*int(west<0.))
	for side in [-1.,1.]:
		for j in 10:
			var x: float = side*rng.randf_range(71.,86.)
			var z := -168.+j*36.
			if z>3. and z<102.: continue
			city("tower",Vector3(x,0,z),-side*PI/2.,Vector3(rng.randf_range(.98,1.27),rng.randf_range(.67,1.13),1.))
		for j in 3:
			city("tower",Vector3(side*(74.+j*30.),0,118.+j*6.),PI,Vector3(1.,.95+j*.1,1.))
	# Keep the four sight lines open. The first rows flank the carriageways,
	# with different heights, orientations and visible end elevations.
	for side: float in [-1.,1.]:
		for z in [-249.,219.]:
			city("tower",Vector3(side*42.,0,z),rng.randf_range(-.4,.4),Vector3(1.1,rng.randf_range(.38,.87),1.))
		for x in [-181.,157.]:
			var z: float = (42.5 if x<0. else 59.5)+side*rng.randf_range(22.,39.)
			city("tower",Vector3(x,0,z),rng.randf_range(-.4,.4),Vector3(1.,rng.randf_range(.35,.82),1.))
	box(Vector3(CENTRE,ROAD-.125,-18.),Vector3(39.5,.22,884.),m.road)
	box(Vector3(-284.,ROAD-.125,42.5),Vector3(177.,.22,17.),m.road)
	box(Vector3(248.,ROAD-.125,59.5),Vector3(159.,.22,19.),m.road)

func _shop_row(at: Vector3, yaw: float, width: float, floors: int, index: int) -> void:
	var p: Node3D = pivot(at,yaw)
	# Keep the entrance height consistent, with a one-storey variation on
	# either side. Additional height is carried by set-back glazed penthouses.
	var scale_y := clampf(floors/6.,.78,1.32)
	p.scale = Vector3(width/21.55,scale_y,1.)
	var model := City.new(p,m)._add("market",posmod(index,6))
	var style := posmod(index,5)
	var face_basis := Basis(Vector3.UP,yaw)
	if style==0 or style==2:
		# Two different second skins above the shop podium. Leave a vertical
		# bay of the original tenant signs visible at one side.
		var band := .802 if style==2 else .610
		var off := width*(.5-band*.5)*(-1. if style==2 else 1.)
		var center := at+face_basis*Vector3(off,13.14*scale_y,6.94)
		box(center,Vector3(width*band,18.52*scale_y,.41),m.azure if style==2 else m.tint,face_basis)
		for j in 6:
			var y := (4.07+j*3.574)*scale_y
			box(at+face_basis*Vector3(off,y,7.21),Vector3(width*band+.14,.631,.211),m.pearl if style==2 else m.scrim,face_basis)
		for j in 11:
			var x := (j*.1-.5)*width*band
			box(center+face_basis*Vector3(x,0,.229),Vector3(.077,18.51*scale_y,.077),"aluminium",face_basis)
	elif style==3 or style==4:
		for j in 6:
			var x := (j*.2-.5)*(width-.215)
			box(at+face_basis*Vector3(x,13.31*scale_y,6.76),Vector3(.32,18.71*scale_y,.46),m.scrim if style==3 else m.pearl,face_basis)
		box(at+face_basis*Vector3(0,22.49*scale_y,6.65),Vector3(width,.632,.931),"slate",face_basis)
	if floors<7 and style==1:
		model.visibility_range_end = 223.
		model.visibility_range_end_margin = 8.
	if floors>=7:
		var b := Basis(Vector3.UP,yaw)
		var h := 22.55*scale_y
		var upper := at+Vector3.UP*(h+1.82)-b.z*.82
		box(upper,Vector3(width*.88,3.62,9.11),"slate",b)
		box(upper+b.z*4.63,Vector3(width*.83,2.28,.21),m.office,b)
		box(upper+Vector3.UP*1.79,Vector3(width*.90,.241,9.32),"panel",b)
		for j in range(-5,6):
			box(upper+b*Vector3(width*.074*j,0,4.75),Vector3(.09,2.58,.11),"aluminium",b)

func _furnish() -> void:
	# Exit 5 has a front lighting pole and a pair of advertising panels
	# on the narrow side-wall forecourt. Reuse the hall's original artwork.
	city("lamp",Vector3(-56.85,0,52.06),PI)
	var billboard := Vector3(-50.4,1.65,62.04)
	_obstacle(billboard,Vector2(6.6,.31))
	box(billboard,Vector3(6.6,3.3,.28),"slate")
	for j in 3:
		var ad := StandardMaterial3D.new()
		ad.albedo_texture = preload("res://hall/artwork.png")
		ad.uv1_scale = Vector3(.125,.19140625,1.)
		ad.uv1_offset = Vector3(.42724609375 if j==1 else .5615234375,.77392578125,0.)
		ad.texture_repeat = false
		face(billboard+Vector3((j-1)*2.17,0,-.145),Vector2(2.118,3.19),ad,PI)
	for i in 4:
		box(billboard+Vector3((i-1.5)*2.17,0,-.146),Vector3(.047,3.276,.047),"aluminium")
	# Uncovered racks, individually parked bikes and kickstands at the kerb.
	for spot: Vector3 in [Vector3(25.,0,102.),Vector3(-26.31,0,-13.4),
			Vector3(-32.64,0,-148.),Vector3(25.,0,-105.)]:
		if _free(spot,Vector2(1.86,4.86)):
			city("rack",spot,signf(spot.x)*PI*.5,Vector3(.91,.96,.76))
	for spot: Vector3 in [Vector3(27.22,0,37.72),Vector3(25.38,0,37.68),
			Vector3(25.34,0,105.8),Vector3(25.34,0,107.21),
			Vector3(-26.36,0,-17.8),Vector3(-26.07,0,-19.1),
			Vector3(-31.93,0,-153.4),Vector3(-33.52,0,-153.4)]:
		if _free(spot,Vector2(1.92,.78)):
			city("bike",spot,PI/2.+rng.randf_range(-.13,.13))
	# Shelters and cycle parking near the exits, set clear of the stair mouths.
	for stand: Vector3 in [Vector3(25.,0,-100.),Vector3(25.,0,-114.),
			Vector3(27.05,0,47.28),Vector3(25.7,0,95.),Vector3(-26.,0,101.),
			Vector3(-26.2,0,-7.9),Vector3(-26.7,0,-22.),Vector3(-25.7,0,-146.)]:
		var angle := 0. if absf(stand.z-47.)<.5 else -signf(stand.x)*PI*.5
		var bounds := Vector2(5.05,1.95) if absf(stand.z-47.)<.5 else Vector2(1.95,5.05)
		if _free(stand,bounds):
			city("rack",stand,angle,Vector3(.925,1.,.81))
	for at: Vector3 in [Vector3(-46.,0,32.9),Vector3(-51.,0,32.9),Vector3(-51.,0,52.42)]:
		if _free(at,Vector2(4.7,1.79)):
			city("rack",at,PI if at.z>40. else 0.,Vector3(.87,.96,.75))
	for at: Vector3 in [Vector3(23.36,0,-113.),Vector3(23.36,0,90.),Vector3(23.36,0,93.2),
			Vector3(-25.5,0,112.),Vector3(-33.9,0,-151.),Vector3(-33.9,0,-153.),
			Vector3(-51.,0,58.95),Vector3(26.9,0,35.48),Vector3(28.03,0,35.56),
			Vector3(26.73,0,99.65),Vector3(-26.2,0,-16.12),Vector3(-31.91,0,-151.38)]:
		if _free(at,Vector2(1.11,2.35)): car(at,3,.136*signf(at.x))
	for z in [-124.,-75.,-42.,-12.,14.,81.,114.,148.]:
		var p := Vector3(27.,0,z)
		if _free(p,Vector2(2.,2.)): city("tree",p,rng.randf_range(.0,PI))
	for z in [-137.,-122.,-88.,-64.,-47.,-30.,-16.,2.,10.,20.,86.,119.,134.]:
		var at := Vector3(25.92,0,z)
		if _free(at,Vector2(1.8,1.8)):
			city("tree",at,rng.randf_range(-PI,PI),Vector3.ONE*rng.randf_range(.79,1.15))
	_rail(Vector3(16.37,0,85.),Vector3(16.37,0,101.))
	_rail(Vector3(-23.88,0,-60.),Vector3(-23.88,0,-28.))
	_bus_stop(Vector3(19.65,0,-86.),-PI*.5,1)
	_bus_stop(Vector3(-27.3,0,-69.),PI*.5,7)
	var post := Vector3(-42.37,0,32.18)
	_obstacle(post,Vector2(.53,.55))
	box(post+Vector3.UP*.055,Vector3(.48,.11,.46),"dark")
	box(post+Vector3.UP*.612,Vector3(.462,1.018,.44),"red")
	box(post+Vector3.UP*1.136,Vector3(.483,.039,.466),"red")
	box(post+Vector3(0,.902,.224),Vector3(.339,.082,.014),"black")
	box(post+Vector3(0,.966,.244),Vector3(.354,.038,.069),"steel")
	box(post+Vector3(0,.421,.224),Vector3(.395,.552,.013),"slate")
	box(post+Vector3(0,.422,.232),Vector3(.378,.533,.009),"red")
	face(post+Vector3(0,.76,.223),Vector2(.313,.129),Palette.new().print_mat("postbox"))
	cyl(post+Vector3(.139,.492,.244),.024,.02,"steel",24,TOP)
	for i in 2: box(post+Vector3(-.183,.235+i*.376,.243),Vector3(.024,.064,.025),"steel")

func _bus_stop(at: Vector3, yaw: float, exit_id: int) -> void:
	var b := Basis(Vector3.UP,yaw)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .19
	glass.albedo_color = Color(.31,.52,.54,.34)
	var sign_mat: StandardMaterial3D = Palette.new().plain("ffffff",.49)
	sign_mat.albedo_texture = load("res://road/stop"+str(exit_id)+".png")
	sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_obstacle(at,Vector2(1.49,5.85))
	for j in range(-2,3):
		var post := at+b*Vector3(1.426*j,0,-.645)
		box(post+Vector3.UP*1.365,Vector3(.106,2.73,.114),m.traffic,b)
		box(post+Vector3.UP*.065,Vector3(.206,.13,.228),m.traffic,b)
		box(post+b*Vector3(0,2.61,.674),Vector3(.095,.122,1.918),m.traffic,b)
		if j==2: continue
		box(post+b*Vector3(.713,1.29,0),Vector3(1.33,2.21,.026),glass,b)
		for h in [.926,1.044]:
			box(post+b*Vector3(.713,h,.018),Vector3(1.325,.043,.015),"paint",b)
	box(at+b*Vector3(0,2.69,.098),Vector3(5.991,.076,2.11),m.traffic,b)
	box(at+b*Vector3(0,2.55,1.171),Vector3(5.98,.349,.094),m.traffic,b)
	box(at+b*Vector3(0,2.558,.51),Vector3(4.38,.049,.14),"panel",b)
	for side in [-1.,1.]:
		box(at+b*Vector3(2.93*side,1.288,0),Vector3(.018,2.245,1.31),glass,b)
		box(at+b*Vector3(2.93*side,1.303,.66),Vector3(.073,2.51,.064),m.traffic,b)
		var seat := at+b*Vector3(1.32*side,.463,-.191)
		for x in [-.85,.85]:
			box(seat+b*Vector3(x,-.24,0),Vector3(.104,.45,.31),m.traffic,b)
		for j in 5:
			box(seat+b.z*(j-2)*.087,Vector3(2.28,.057,.075),"steel",b)
	box(at+b*Vector3(0,2.43,-.704),Vector3(4.41,.691,.123),m.traffic,b)
	face(at+b*Vector3(0,2.43,-.771),Vector2(4.32,.612),sign_mat,yaw+PI)
	face(at+b*Vector3(0,2.43,-.637),Vector2(4.32,.612),sign_mat,yaw)

