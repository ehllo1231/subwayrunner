extends "res://station/geometry.gd"
## +Z climbs from the concourse to the pavement. 4–7 start in the raised
## underpass. Lengths and the allocation of escalators are design assumptions.
const Core := preload("res://station/core.gd")
const ART := preload("res://entrance/identity.png")
const OUT := Basis(Vector3.UP,PI)
const ROOF := 3.28
static var paints := {}
var number:int
var level:float
var mechanical:bool
var cycle:bool
var graphics = SurfaceTool.new()

static func street_height(exit_id:int) -> float:
	return 4.2 if exit_id in [4,5,6,7] else 5.4

static func floor_y(exit_id:int, z:float, x:float) -> float:
	if exit_id in [1,8] and x<-.70:
		return Core.floor_y("escalator",z)
	return street_height(exit_id)*.5*(clampf((z-.36)/5.04,0.,1.)+clampf((z-6.6)/5.04,0.,1.))

func _materials():
	if not paints.is_empty():
		return
	var standard = Core.new(root,m)
	standard._prepare()
	paints.stone = Core.finishes.stone
	paints.cleat = Core.finishes.cleat
	var glass = Core.finishes.car.duplicate()
	glass.albedo_color = Color("15495c",.72)
	glass.roughness = .093
	glass.metallic = .13
	paints.glass = glass
	var paper = StandardMaterial3D.new()
	paper.albedo_texture = ART
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.roughness = .41
	paper.emission_enabled=true
	paper.emission=Color.BLACK
	paper.emission_texture=ART
	paper.emission_energy_multiplier=.26
	paints.paper = paper
	paints.exit_sign = load("res://station/palette.gd").new().print_mat("nav_exit",.44)
	var trim = m.paint.duplicate()
	trim.set_shader_parameter("tint",Color("bbbdbe"))
	trim.set_shader_parameter("rough",.316)
	trim.set_shader_parameter("metal",.32)
	paints.trim = trim

func _print(at:Vector3, size:Vector2, uv:Rect2, rot:=Basis.IDENTITY):
	for p in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		graphics.set_normal(rot.z)
		graphics.set_uv((uv.position+p*uv.size)/Vector2(3072,2048))
		graphics.add_vertex(at+rot*Vector3((p.x-.5)*size.x,(.5-p.y)*size.y,0))

func build(exit_id:int):
	assert(exit_id>=1 and exit_id<=8)
	number = exit_id
	level = street_height(number)
	mechanical = number in [1,8]
	cycle = number in [4,7]
	_materials()
	graphics.begin(Mesh.PRIMITIVE_TRIANGLES)
	graphics.set_material(paints.paper)
	_enclosure()
	_steps()
	if mechanical:
		_escalator()
	_canopy()
	_pylon()
	graphics.index()
	put(graphics.commit(),paints.paper,Vector3.ZERO)
	flush()

func _enclosure():
	var rows = 6 if level<5 else 7
	var wall_h = level+.835
	var h = wall_h/rows
	for s in [-1,1]:
		box(Vector3(2.286*s,wall_h*.5,6.),Vector3(.172,wall_h,12.),"slate")
		for col in 12:
			var z=col+.5
			for row in rows:
				# Long white ceramic panels above dark base trim (V00–09).
				if (row+1)*h<floor_y(number,col,0)-.28:
					continue
				box(Vector3(2.191*s,(row+.5)*h,z),Vector3(.022,h-.005,.995),"paint")
			box(Vector3(2.382*s,level+.409,z),Vector3(.032,.826,.995),paints.stone)
		box(Vector3(2.282*s,level+.842,6.),Vector3(.232,.046,12.),"steel")
		box(Vector3(2.289*s,level+.872,6.),Vector3(.209,.022,12.),"rubber")
		box(Vector3(s*2.272,1.70,.012),Vector3(.241,3.40,.076),"aluminium")
		for z in [2.,5.96,9.92]:
			var y=floor_y(number,z,0)+1.91
			box(Vector3(2.169*s,y,z),Vector3(.025,.076,.208),"steel")
			box(Vector3(2.155*s,y,z),Vector3(.008,.055,.174),"warm")
	# Lower ceiling and the stairwell's rear wall. The stepped reveal projects
	# into the opening only where there is still 2.5 m of clear headroom.
	var cap_z = 2.12
	ceiling_box(Vector3(0,3.398,cap_z*.5),Vector3(4.39,.135,cap_z))
	box(Vector3(0,3.40+(level-3.4)*.5,cap_z*.5),Vector3(4.39,level-3.4,cap_z),"slate")
	box(Vector3(0,level+.005,cap_z*.5),Vector3(4.39,.031,cap_z),paints.stone)
	for j in 8:
		box(Vector3(0,3.391,(j+.5)*cap_z/8.),Vector3(4.362,.018,cap_z/8.-.004),"panel")
	for j in 4:
		box(Vector3((j-1.5)*1.09,(level+3.40)*.5,cap_z+.012),Vector3(1.084,level-3.4,.024),"paint")
	box(Vector3(0,3.364,1.324),Vector3(2.28,.046,.329),"aluminium")
	box(Vector3(0,3.338,1.324),Vector3(2.235,.016,.284),"lamp")
	box(Vector3(0,3.42,cap_z+.027),Vector3(4.363,.081,.013),"steel")
	box(Vector3(0,level+.4,.095),Vector3(4.39,.831,.169),"slate")
	for j in 5:
		var x=(j-2)*.876
		for s in [-1,1]:
			box(Vector3(x,level+.396,.096+.088*s),Vector3(.87,.831,.015),paints.stone)
	box(Vector3(0,level+.837,.098),Vector3(4.403,.059,.194),"steel")
	# Underground wayfinding towards the individual numbered exit.
	for x in [-.91,.91]:
		bar(Vector3(x,3.082,.25),Vector3(x,3.4,.25),.014,"steel")
	box(Vector3(0,2.902,.25),Vector3(2.684,.409,.096),"steel")
	face(Vector3(.355,2.902,.199),Vector2(1.91,.386),paints.exit_sign,PI)
	_print(Vector3(-.983,2.902,.199),Vector2(.688,.381),Rect2((number-1)*202,1960,194,84),OUT)
	box(Vector3(-.615,2.902,.198),Vector3(.008,.383,.01),"dark")
	light(Vector3(0,2.866,1.55),4.04,.65)
	light(Vector3(.28,level*.50+2.19,5.82),4.6,.55,false,Color("fff7ed"))
	light(Vector3(0,level+1.97,10.4),5.2,.57,false,Color("fffbf4"))

func _steps():
	var n=14 if level<5 else 18
	var pitch=5.04/n
	var left=-.589 if mechanical else -2.177
	var right=.556 if number==4 else 2.177
	var center=(left+right)*.5
	var width=right-left
	for j in 2:
		var start=.36+j*6.24
		var base=j*level*.5
		for k in n:
			var z=start+(k+1)*pitch
			var y=base+(k+1)*.15
			box(Vector3(center,y-.078,z),Vector3(width,.156,pitch),paints.stone)
			# Metal nosing, dark insert and individual holding screws.
			var edge=z-pitch*.5
			box(Vector3(center,y-.009,edge+.028),Vector3(width-.05,.021,.065),"steel")
			for s in [-1,1]:
				box(Vector3(center+s*width*.249,y+.002,edge+.029),Vector3(width*.489,.002,.046),"rubber")
				cyl(Vector3(center+s*width*.453,y+.003,edge+.029),.006,.002,"aluminium",8)
			if (k+number)%5==1:
				box(Vector3(center+sin(k*1.61)*.62,y+.0036,edge+.03),Vector3(.052,.001,.042),"gray")
			if k%6==0:
				box(Vector3(center,y+.0036,edge+.03),Vector3(.146,.001,.047),"paint")
	for flat in [[0.,.36+pitch*.5,0.],[5.4+pitch*.5,6.6+pitch*.5,level*.5],[11.64+pitch*.5,12.,level]]:
		box(Vector3(center,flat[2]-.055,(flat[0]+flat[1])*.5),Vector3(width,.11,flat[1]-flat[0]),paints.stone)
	for s in [-1,1]:
		var x=left+.14 if s<0 else 2.037
		var edge=left if s<0 else 2.177
		var zz=[.062,.36,5.4,6.6,11.64,11.94]
		for i in zz.size()-1:
			var a=zz[i]
			var b=zz[i+1]
			var low=floor_y(number,a,0)
			var high=floor_y(number,b,0)
			var rot=Basis(Vector3.RIGHT,-atan2(high-low,b-a))
			var length=Vector2(b-a,high-low).length()
			for h in [.677,.881]:
				bar(Vector3(x,low+h,a),Vector3(x,high+h,b),.024,"steel",20)
			box(Vector3(edge,(low+high)*.5+.015,(a+b)*.5),Vector3(.042,.239,length+.017),"rubber",rot)
			if number==4 and s>0:
				var mid=Vector3(1.377,(low+high)*.5-.062,(a+b)*.5)
				box(mid,Vector3(1.65,.126,length+.004),paints.stone,rot)
				if abs(high-low)>.01:
					for j in 18:
						var v=(j+.5)/18.
						box(Vector3(1.38,lerp(low,high,v)+.011,lerp(a,b,v)),Vector3(1.496,.011,.045),"gray",rot)
				for k in 2:
					bar(Vector3(.56,low+.68+k*.22,a),Vector3(.56,high+.68+k*.22,b),.024,"steel")
				for t in [0.,.5]:
					cyl(Vector3(.56,lerp(low,high,t)+.45,lerp(a,b,t)),.026,.913,"steel")
			if number==7 and s>0:
				# One narrow wheel channel along the wall, not a step-free walkway.
				var p=Vector3(1.899,(low+high)*.5+.093,(a+b)*.5)
				box(p,Vector3(.311,.056,length+.017),"aluminium",rot)
				for dx in [-.14,.14]:
					box(p+Vector3(dx,.054,0),Vector3(.023,.089,length+.017),"steel",rot)
		for h in [.677,.881]:
			for end in [.062,11.94]:
				var y=floor_y(number,end,0)+h
				bar(Vector3(x,y,end),Vector3(edge,y,end),.024,"steel")
		for i in 12:
			var z=i+.495
			var y=floor_y(number,z,0)
			if mechanical and s<0:
				bar(Vector3(x,y-.075,z),Vector3(x,y+.881,z),.024,"steel")
				cyl(Vector3(x,y+.016,z),.058,.029,"aluminium")
			else:
				for h in [.677,.881]:
					var p=Vector3(x,y+h-.084,z)
					bar(p,p+Vector3.UP*.084,.013,"steel")
					bar(p,Vector3(edge,y+h-.084,z),.013,"steel")
					bar(Vector3(edge-s*.015,y+h-.084,z),Vector3(edge+s*.008,y+h-.084,z),.037,"aluminium")
	if cycle:
		_print(Vector3(2.177,1.637,.836),Vector2(.304,.423),Rect2(2640,1240,420,578),Basis(Vector3.UP,-PI/2))

func _escalator():
	# Same green glazing and rounded return as the internal installation.
	var parts=Core.RAIL.instantiate()
	var source:MeshInstance3D=parts if parts is MeshInstance3D else parts.find_children("*","MeshInstance3D")[0]
	var mesh=source.mesh
	parts.free()
	var x=-1.38
	for s in [-1,1]:
		var rail=MeshInstance3D.new()
		rail.mesh=mesh
		for idx in mesh.get_surface_count():
			var key=mesh.surface_get_material(idx).resource_name
			rail.set_surface_override_material(idx,m[key] if m.has(key) else Core.finishes[key])
		root.add_child(rail)
		rail.position=Vector3(x+s*.61,0,0)
	for i in 27:
		var z=1.32+(i+1)*Core.STEP
		var h=(i+1)*.2
		box(Vector3(x,h-.106,z),Vector3(1.008,.212,Core.STEP-.001),paints.cleat)
		box(Vector3(x,h+.001,z-Core.STEP*.5+.014),Vector3(1.001,.003,.023),"yellow")
	for j in 2:
		var gap=1.32+Core.STEP*(.5-j)
		var end=12.*j
		var dir=1-2*j
		box(Vector3(x,j*level-.045,end+dir*gap*.5),Vector3(1.592,.09,gap),"steel")
		for n in 72:
			box(Vector3(x+(n-35.5)*.013,j*level+.003,end+dir*(gap-.046)),Vector3(.006,.007,.091),"aluminium")
	var slope=Basis(Vector3.RIGHT,-atan2(level,Core.RUN))
	box(Vector3(x,2.36,6.),Vector3(1.587,.221,Vector2(Core.RUN,level).length()),"aluminium",slope)

func _canopy():
	var soffit=level+ROOF
	# The fifth exit sits between shops and has a longer roof lip over the sign.
	var front=10.82 if number==5 else 11.53
	var dark=number in [1,2,6,8]
	var glass_w=front/7.
	for s in [-1,1]:
		for k in 7:
			face(Vector3(2.271*s,level+1.981,(k+.5)*glass_w),Vector2(glass_w-.017,2.252),paints.glass,s*PI/2.)
		for k in 8:
			var z=clampf(k*glass_w,.085,front)
			box(Vector3(2.276*s,level+2.041,z),Vector3(.145,2.408,.084),"aluminium")
			box(Vector3(2.358*s,level+2.041,z),Vector3(.026,2.408,.051),"steel")
			box(Vector3(2.211*s,level+2.041,z),Vector3(.019,2.408,.088),"rubber")
		box(Vector3(s*2.275,level+1.142,front*.5),Vector3(.086,.082,front),"steel")
		box(Vector3(2.235*s,level+1.542,front),Vector3(.305,3.073,.345),"slate")
		for k in 6:
			var y=level+.263+k*.526
			box(Vector3(2.235*s,y,front),Vector3(.324,.518,.373),paints.trim if k>1 else paints.stone)
		box(Vector3(2.282*s,level+1.548,.145),Vector3(.215,3.096,.282),paints.trim)
		bar(Vector3(2.376*s,level+.069,.372),Vector3(2.376*s,soffit,.372),.021,"steel")
		for k in 3:
			cyl(Vector3(2.376*s,level+.18+k*1.34,.372),.025,.044,"aluminium")
		var logo=Rect2(2640,0,420,645) if s>0 else Rect2(2640,668,420,548)
		_print(Vector3(2.235*s,level+1.638,front+.19),Vector2(.273,.426 if s>0 else .362),logo)
	for k in 4:
		face(Vector3((k-1.5)*1.072,level+1.973,.154),Vector2(1.064,2.24),paints.glass,PI)
	for i in 5:
		box(Vector3((i-2)*1.072,level+2.03,.156),Vector3(.086,2.384,.121),"aluminium")
	box(Vector3(0,level+3.139,6.),Vector3(4.758,.129,11.953),"slate")
	for k in 12:
		box(Vector3(0,soffit-.064,k+.5),Vector3(4.799,.17,.994),paints.trim)
		for s in [-1,1]:
			box(Vector3(2.365*s,soffit-.155,k+.5),Vector3(.067,.28,.994),"aluminium" if dark else paints.trim)
		for sub in 3:
			box(Vector3(0,soffit-.218,k+(sub+.5)/3.),Vector3(4.716,.021,.327),"panel")
		if k%3==2:
			box(Vector3(0,soffit-.248,k+.52),Vector3(2.034,.047,.29),"aluminium")
			box(Vector3(0,soffit-.274,k+.52),Vector3(1.98,.013,.236),"warm")
	for z in [.054,11.946]:
		box(Vector3(0,soffit-.151,z),Vector3(4.792,.289,.104),paints.trim)
	ceiling_box(Vector3(0,level+2.712,front+.015),Vector3(4.166,.548,.15))
	var p=Vector3(0,level+2.712,front+.015)
	box(p,Vector3(4.205,.579,.144),"steel")
	_print(p+Vector3.BACK*.074,Vector2(4.166,.548),Rect2(0,(number-1)*244,1698,230))
	_print(p+Vector3.FORWARD*.074,Vector2(4.166,.548),Rect2(0,(number-1)*244,1698,230),OUT)
	for s in [-1,1]:
		bar(p+Vector3(1.663*s,.258,0),p+Vector3(1.663*s,.477,0),.022,"steel")
		box(Vector3(s*2.263,level+3.037,front*.5),Vector3(.21,.152,front),"aluminium")

func _pylon():
	var p=Vector3(2.25,level,12.7)
	cyl(p+Vector3.UP*.023,.192,.046,"steel",32)
	cyl(p+Vector3.UP*.071,.144,.053,paints.trim,32,Basis.IDENTITY,.75)
	cyl(p+Vector3.UP*1.166,.079,2.296,"steel",24)
	for k in 6:
		var v=Vector3(sin(k*PI/3.)*.16,.052,cos(k*PI/3.)*.16)
		cyl(p+v,.016,.018,"aluminium",6)
	var center=p+Vector3.UP*3.039
	box(center,Vector3(.422,1.884,.422),paints.trim)
	for s in [-1,1]:
		box(center+Vector3.UP*.94*s,Vector3(.446,.042,.446),"steel")
		for t in [-1,1]:
			box(center+Vector3(s*.21,0,t*.21),Vector3(.013,1.876,.013),"aluminium")
	var row=0 if number<=4 else 1
	for i in 4:
		var rot=Basis(Vector3.UP,i*PI/2.)
		_print(center+rot.z*.213,Vector2(.399,1.827),Rect2(1742+((number-1)%4)*222,row*985,208,966),rot)

