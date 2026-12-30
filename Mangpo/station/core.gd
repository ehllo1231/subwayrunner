extends "res://station/geometry.gd"
## B2 to B1 in 3.50 x 12.00 m. Lower entrance faces -Z.
## Dimensions are authored estimates. Reference stills V36–48 and V67.
const RAIL := preload("res://core/balustrade.glb")
const INK := preload("res://core/directions.png")
const TREAD := preload("res://station/core_tread.gdshader")
const RISE := 5.4
const RUN := 9.36
const STEP := RUN/27.
const FRONT := Basis(Vector3.UP, PI)
const TOP := Basis(Vector3.RIGHT, -PI/2.)
var up := true
var ink := SurfaceTool.new()
static var finishes := {}

static func floor_y(kind: String, z: float) -> float:
	if kind == "escalator":
		return RISE*clampf((z-1.32)/RUN,0.,1.)
	if kind == "stairs":
		return 2.7*(clampf((z-.36)/5.04,0.,1.)+clampf((z-6.60)/5.04,0.,1.))
	return 0.

func _prepare():
	if not finishes.is_empty():
		return
	for key in ["cleat", "stone"]:
		var shade = ShaderMaterial.new()
		shade.shader = TREAD
		shade.set_shader_parameter("stone",preload("res://surfaces/terrazzo_tiles_Diffuse.jpg"))
		shade.set_shader_parameter("grain",preload("res://surfaces/grain.png"))
		shade.set_shader_parameter("granite",key=="stone")
		finishes[key]=shade
	finishes.landing=m.steel.duplicate()
	finishes.landing.set_shader_parameter("truss",1.)
	finishes.landing.set_shader_parameter("tint",Color("ababaa"))
	var glass = StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color("217b65",.49)
	glass.metallic = .12
	glass.roughness = .15
	glass.metallic_specular=.72
	finishes.core_glass = ShaderMaterial.new()
	finishes.core_glass.shader = preload("res://station/core_glass.gdshader")
	var label = StandardMaterial3D.new()
	label.albedo_texture = INK
	label.roughness=.39
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.emission_enabled=true
	label.emission=Color.BLACK
	label.emission_texture=INK
	label.emission_energy_multiplier=.32
	finishes.label=label
	var car=glass.duplicate()
	car.albedo_color=Color("485f69",.48)
	finishes.car=car

func _label(at:Vector3, size:Vector2, sub:Rect2, orient:=Basis.IDENTITY):
	if sub.position.x==1600 and sub.position.y in [640.,1044.]:
		for i in 48:
			for pt in [Vector2.ZERO,Vector2.from_angle(TAU*i/48.),Vector2.from_angle(TAU*(i+1)/48.)]:
				ink.set_normal(orient.z)
				ink.set_uv((sub.get_center()+pt*sub.size.y*.49)/2048.)
				ink.add_vertex(at+orient*Vector3(pt.x*.187,-pt.y*.187,0))
		return
	for p in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		ink.set_normal(orient.z)
		ink.set_uv((sub.position+p*sub.size)/2048.)
		ink.add_vertex(at+orient*Vector3((p.x-.5)*size.x,(.5-p.y)*size.y,0))

func build(kind:String):
	_prepare()
	ink.begin(Mesh.PRIMITIVE_TRIANGLES)
	ink.set_material(finishes.label)
	if kind=="lift":
		_lift()
	else:
		assert(kind=="stairs" or kind=="escalator")
		_shell(kind)
		if kind=="stairs":
			_stairs()
		else:
			_escalator()
	ink.index()
	put(ink.commit(),finishes.label,Vector3.ZERO)
	flush()

func _shell(kind:String):
	# The lower part of the opening is covered by a short soffit.
	ceiling_box(Vector3(0,3.20,.87),Vector3(3.4,.14,1.74))
	# Framing on both sides of the shaft keeps the cut visible from B1 and B2.
	box(Vector3(0,4.285,.87),Vector3(3.32,2.214,1.74),"slate")
	for x in 5:
		for z in 3:
			box(Vector3((x-2)*.664,3.173,(z+.5)*.58),Vector3(.658,.016,.574),"panel")
		for y in 3:
			box(Vector3((x-2)*.664,3.18+(y+.5)*.74,1.748),Vector3(.658,.734,.016),"blue")
	box(Vector3(0,3.15,.92),Vector3(.51,.032,.461),"aluminium")
	box(Vector3(0,3.132,.92),Vector3(.46,.012,.438),"warm")
	box(Vector3(0,5.382,.87),Vector3(3.49,.036,1.74),finishes.stone)
	box(Vector3(0,3.209,1.759),Vector3(3.34,.065,.019),"steel")
	box(Vector3(0,3.47,1.769),Vector3(1.704,.417,.023),"steel")
	_label(Vector3(0,3.47,1.782),Vector2(1.685,.398),Rect2(0,640,1580,375))
	# Continuous B2 rear wall behind the upper landing.
	box(Vector3(0,2.675,11.94),Vector3(3.33,5.35,.09),"slate")
	for y in 6:
		for x in 5:
			box(Vector3((x-2)*.663, .45+y*.9,11.992),Vector3(.658,.895,.016),"blue")
	box(Vector3(0,.046,11.99),Vector3(3.34,.092,.018),"rubber")
	for side in [-1,1]:
		var sx = 1.692*side
		box(Vector3(sx,2.699,6.),Vector3(.085,5.398,11.976),"slate")
		# A full-height wall carries the sloped lights, its opposite side opens onto B1.
		if side==1:
			box(Vector3(sx,7.096,6.),Vector3(.085,3.405,11.976),"slate")
		var rows = 10 if side==1 else 6
		for y in rows:
			var hh = .90 if y<6 else .85
			var center = (y+.5)*.90 if y<6 else 5.4+(y-5.5)*.85
			for z in 15:
				for skin in [-1,1]:
					box(Vector3(sx+skin*.049*side,center,(z+.5)*.8),Vector3(.014,hh-.005,.795),"blue")
			for z in [.006,11.994]:
				box(Vector3(sx,center,z),Vector3(.112,hh-.005,.012),"blue")
		for y in [0.,5.4]:
			box(Vector3(1.742*side,y+.043,6.),Vector3(.015,.086,11.994),"rubber")
		for z in [1.08,10.92]:
			var center = Vector3(side*1.624,floor_y(kind,z)+1.49,z)
			var yaw = Basis(Vector3.UP,-side*PI/2.)
			box(center,Vector3(.025,.515,.38),"steel")
			_label(center+yaw.z*.014, Vector2(.356,.49),Rect2(1080,1370,480,662),yaw)
	# The long B1 guard overlooks the glass escalator. Close the low end as well.
	_guard(Vector3(-1.698,5.4,1.74),Vector3(1.63,5.4,1.74),3)
	_guard(Vector3(-1.698,5.4,1.74),Vector3(-1.698,5.4,11.87),9)
	box(Vector3(-1.693,5.407,6.),Vector3(.114,.018,12.),"steel")
	for z in [0.19,11.8]:
		var y = 2.675 if z<1 else 8.19
		var end_y = 3.18 if z<1 else 8.8
		for dx in [-.875,.875]:
			bar(Vector3(dx,y+.18,z),Vector3(dx,end_y,z),.014,"steel")
			cyl(Vector3(dx,end_y-.02,z),.035,.027,"aluminium")
		ceiling_box(Vector3(0,y,z),Vector3(2.68,.423,.089))
		box(Vector3(0,y,z),Vector3(2.68,.423,.089),"steel")
		_label(Vector3(0,y,z+.046),Vector2(2.66,.4),Rect2(0,0 if up else 320,2048,304))
		face(Vector3(0,y,z-.046),Vector2(2.625,.4),"way0",PI)
	# Ceiling over the opening is supplied by the B1 hall.
	for i in 9:
		var z = 2.03+i*1.095
		var lo = floor_y(kind,z-.483)
		var hi = floor_y(kind,z+.483)
		var angle = -atan2(hi-lo,.966)
		var at = Vector3(1.591,(hi+lo)*.5+2.154,z)
		var slope = Basis(Vector3.RIGHT,angle)
		box(at,Vector3(.093,.185,1.102),"aluminium",slope)
		box(at+Vector3.LEFT*.058,Vector3(.039,.133,1.046),"warm",slope)
		if i%2==0:
			light(at+Vector3(-.65,-.27,0),3.7,.69)
	light(Vector3(0,2.69,.97),3.62,1.13)
	light(Vector3(-.58,7.91,10.52),4.13,.66)

func _guard(a:Vector3,b:Vector3,n:int):
	var along = a.direction_to(b)
	var w = a.distance_to(b)/float(n)
	var yaw = Basis(Vector3.UP,-atan2(along.z,along.x))
	for j in n+1:
		var pos = a+along*(j*w)
		bar(pos,pos+Vector3.UP*1.123,.026,"steel")
		cyl(pos+Vector3.UP*.026,.066,.053,"aluminium")
		if j<n:
			var p = pos+along*w*.5+Vector3.UP*.563
			face(p,Vector2(w-.048,.92),finishes.core_glass,-atan2(along.z,along.x))
			for edge in [-1,1]:
				for h in [-.291,.291]:
					box(p+along*edge*(w*.5-.045)+Vector3.UP*h,Vector3(.056,.052,.032),"aluminium",yaw)
	for h in [.078,1.12]:
		bar(a+Vector3.UP*h,b+Vector3.UP*h,.031,"steel",24)

func _stairs():
	# Two equal flights. The collision profile is offset by half a tread.
	for j in 2:
		var z0 = .36 + 6.24*j
		for k in 18:
			var z = z0+(k+1)*.28
			var y = (j*18+k+1)*.15
			box(Vector3(0,y-.077,z), Vector3(3.276,.154,.28),finishes.stone)
			box(Vector3(0,y-.022,z-.142),Vector3(3.247,.039,.012),"aluminium")
			for strip in 3:
				box(Vector3(0,y+.001,z-.115+strip*.016),Vector3(3.245,.0025,.012),"rubber")
			if k==0 or k==17:
				box(Vector3(0,y+.001,z-.05),Vector3(3.247,.003,.034),"yellow")
	for landing in [[0.,.5,0.],[5.54,6.74,2.7],[11.78,12.,5.4]]:
		box(Vector3(0,landing[2]-.048,(landing[0]+landing[1])*.5),Vector3(3.274,.11,landing[1]-landing[0]),finishes.stone)
	for i in 10:
		tactile(Vector3((i-4.5)*.3,2.7,6.14))
	for side in [-1,1]:
		var x = 1.516*side
		for h in [.673,.906]:
			var zs = [.16,.36,5.26,5.50,6.5,6.74,11.64,11.88]
			for i in zs.size()-1:
				bar(Vector3(x,h+floor_y("stairs",zs[i]),zs[i]),Vector3(x,h+floor_y("stairs",zs[i+1]),zs[i+1]),.024,"steel",24)
			for end in [.16,11.88]:
				var y = h+floor_y("stairs",end)
				bar(Vector3(x,y,end),Vector3(side*1.646,y,end),.024,"steel")
			for i in 11:
				var z = .46+1.108*i
				var y = h+floor_y("stairs",z)
				bar(Vector3(x,y-.105,z),Vector3(x,y,z),.013,"steel")
				bar(Vector3(x,y-.105,z),Vector3(side*1.642,y-.105,z),.013,"steel")
				bar(Vector3(1.626*side,y-.105,z),Vector3(1.641*side,y-.105,z),.041,"aluminium")
			for i in 5:
				var z = 1.48+i*2.25
				var y = floor_y("stairs",z)+.32
				box(Vector3(side*1.626,y,z),Vector3(.027,.122,.226),"aluminium")
				box(Vector3(side*1.61,y,z),Vector3(.009,.065,.174),"lamp")

func _escalator():
	var parts = RAIL.instantiate()
	var source:MeshInstance3D = parts if parts is MeshInstance3D else parts.find_children("*","MeshInstance3D")[0]
	var mesh = source.mesh
	parts.free()
	box(Vector3(1.698,6.16,12.009),Vector3(.098,1.28,.013),"rubber")
	for n in 6:
		box(Vector3(1.698,5.64+n*.207,12.017),Vector3(.079,.102,.003),"yellow",Basis(Vector3.BACK,.16))
	for side in [-1,1]:
		var x = .8*side
		for dx in [-.61,.61]:
			var wall = MeshInstance3D.new()
			wall.mesh=mesh
			for i in mesh.get_surface_count():
				var key = mesh.surface_get_material(i).resource_name
				wall.set_surface_override_material(i, m[key] if m.has(key) else finishes[key])
			root.add_child(wall)
			wall.position=Vector3(x+dx,0,0)
		for i in 27:
			var z = 1.32+(i+1)*STEP
			var y = (i+1)*.2
			box(Vector3(x,y-.111,z), Vector3(1.005,.222,STEP-.001),finishes.cleat)
			box(Vector3(x,y+.001,z-STEP*.5+.013), Vector3(.996,.003,.023),"yellow")
			for edge in [-1,1]:
				box(Vector3(x+edge*.491,y+.001,z),Vector3(.016,.003,STEP-.002),"yellow")
		for j in 2:
			var y = j*RISE+.009
			var end = 12.*j
			var sign_z = 1-2*j
			var join = 1.32+STEP*.5 if j==0 else 12.-10.68-STEP*.5
			var entrance = (j==0 and side<0) or (j==1 and side>0)
			box(Vector3(x,y-.053,end+sign_z*join*.5),Vector3(1.59,.106,join),finishes.landing)
			for k in 3:
				var z = end+sign_z*(.16+k*.31)
				box(Vector3(x,y+.0005,z),Vector3(1.466,.001,.004),"dark")
			var plate_z = end+sign_z*(join-.115)
			box(Vector3(x,y+.002,plate_z),Vector3(1.011,.005,.227),"aluminium")
			for k in 82:
				box(Vector3(x+(k-40.5)*.012,y+.005,plate_z+sign_z*.079),Vector3(.006,.003,.07),"steel")
			var indicator = Rect2(1600,640,420,388) if entrance else Rect2(1600,1044,420,400)
			_label(Vector3(x,y+.003,end+sign_z*.299),Vector2(.375,.375),indicator,TOP*FRONT if j==0 else TOP)
			var post = Vector3(1.545*side,y,end+sign_z*.239)
			box(post+Vector3.UP*.514,Vector3(.126,1.007,.147),"steel")
			box(post+Vector3.UP*.054,Vector3(.139,.108,.158),"rubber")
			_label(post+Vector3(0,.826,-sign_z*.075),Vector2(.111,.114),Rect2(336,1370 if entrance else 1704,310,316),FRONT if j==0 else Basis.IDENTITY)
			box(post+Vector3(0,.438,-sign_z*.074),Vector3(.111,.527,.006),"paint")
			for k in 4:
				_label(post+Vector3(0,.246+k*.126,-sign_z*.08),Vector2(.083,.083),Rect2(1104,1524+k*130,72,72),FRONT if j==0 else Basis.IDENTITY)
	# The centre and wall gaps close at the slope, including the under-step void.
	var incline = Basis(Vector3.RIGHT,-atan2(RISE,RUN))
	box(Vector3(0,2.34,6.),Vector3(3.28,.262,sqrt(RUN*RUN+RISE*RISE)),"aluminium",incline)
	for j in 2:
		var p = Vector3(0,j*RISE, .139 if j==0 else 11.861)
		cyl(p+Vector3.UP*.033,.079,.067,"aluminium")
		bar(p,p+Vector3.UP*1.019,.034,"steel")
		for h in [.265,.971]:
			bar(p+Vector3.UP*h,p+Vector3.UP*h+Vector3(0,0,.96 if j==0 else -.96),.022,"steel")

func _lift():
	# Closed glass shaft and one stationary cabin at B2.
	for s in [-1,1]:
		for z in [.072,2.428]:
			box(Vector3(s*1.176,4.4,z),Vector3(.141,8.8,.141),"steel")
		for z in [.82,1.68]:
			box(Vector3(s*1.206,4.4,z),Vector3(.051,8.8,.053),"aluminium")
		for j in 4:
			face(Vector3(1.194*s,1.1+j*2.2,1.25),Vector2(2.322,2.174),finishes.car,s*PI/2.)
		bar(Vector3(.925*s,.04,2.213),Vector3(.925*s,8.79,2.213),.059,"steel")
		for x in range(3):
			bar(Vector3(s*(.56+x*.061),2.4,1.14),Vector3(s*(.56+x*.061),8.72,1.14),.013,"dark")
	for j in 4:
		face(Vector3(0,1.1+j*2.2,2.43),Vector2(2.291,2.167),finishes.car)
		box(Vector3(0,1.1+j*2.2,2.443),Vector3(.069,2.19,.068),"aluminium")
	for y in [.045,2.2,3.142,4.4,5.433,6.6,8.748]:
		for s in [-1,1]:
			box(Vector3(1.19*s,y,1.25),Vector3(.108,.091,2.388),"steel")
		box(Vector3(0,y,2.428),Vector3(2.435,.091,.112),"steel")
	for y in [.081,2.442]:
		box(Vector3(0,y,1.207),Vector3(2.09,.134,2.061),"aluminium")
	for s in [-1,1]:
		face(Vector3(s*1.016,1.245,1.2),Vector2(2.008,2.208),finishes.core_glass,s*PI/2.)
		bar(Vector3(.93*s,1.069,.255),Vector3(.93*s,1.069,2.094),.026,"steel")
	box(Vector3(0,2.35,1.25),Vector3(1.3,.053,.592),"warm")
	box(Vector3(0,4.29,.067),Vector3(2.29,2.22,.112),"blue")
	for j in 2:
		var y=j*RISE
		var ht=3.18 if j==0 else 3.4
		for s in [-1,1]:
			box(Vector3(s*.9,y+1.188,.09),Vector3(.44,2.377,.161),"steel")
			box(Vector3(s*.661,y+1.168,.066),Vector3(.058,2.335,.119),"aluminium")
			box(Vector3(s*.316,y+1.14,.104),Vector3(.621,2.258,.044),"aluminium")
			face(Vector3(s*.316,y+1.443,.072),Vector2(.508,1.046),finishes.car,PI)
			box(Vector3(s*.316,y+1.434,.079),Vector3(.529,1.075,.004),"slate")
			_label(Vector3(s*.317,y+1.15,.069),Vector2(.144,.178),Rect2(1600,1460,448,554),FRONT)
		box(Vector3(0,y+1.169,.142),Vector3(1.291,2.318,.019),"black")
		box(Vector3(0,y+2.316,.093),Vector3(1.384,.114,.177),"aluminium")
		box(Vector3(0,y+2.373+(ht-2.373)*.5,.095),Vector3(2.25,ht-2.373,.178),"blue")
		_label(Vector3(0,y+2.848,.003),Vector2(1.505,.309),Rect2(0,1032,1580,322),FRONT)
		_label(Vector3(-.902,y+1.668,.007),Vector2(.208,.18),Rect2(680,1370+334*j,374,316),FRONT)
		_label(Vector3(0,y+2.519,.003),Vector2(.174,.175),Rect2(0,1370,310,316),FRONT)
		var plate = Vector3(-.909,y+1.042,.007)
		box(plate,Vector3(.157,.391,.013),"slate")
		for r in [.046,.036]:
			bar(plate,plate+Vector3.FORWARD*.007,r,"steel" if r>.04 else "yellow")
		for k in 4:
			box(Vector3(0,y+.009,.025+k*.024),Vector3(1.394,.011,.015),"steel")

