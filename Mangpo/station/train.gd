extends "res://station/geometry.gd"
## One stationary six-car EMU aligned to the 24 existing bays.
const Palette=preload("res://station/palette.gd")
const Cab=preload("res://station/train_cab.gd")
const PITCH=4.95
const CENTER=6.02
const TRACK=4
const LEN=19.8
var stock={}
var trim={}
var cab=Cab.new()
var pal=Palette.new()

func prepare():
	for key in ["saloon","shut","board","arch","end_bay"]:
		var node=load("res://train/"+key+".glb").instantiate()
		var src=node if node is MeshInstance3D else node.find_children("*","MeshInstance3D")[0]
		stock[key]=src.mesh
		node.free()
	for key in ["ivory","alloy","trim","rubber","dark","black","skirt","chrome","door","shadow","edge","bronze","strap","guard","band","amber","glass"]:
		trim[key]=m.get(key,m.steel)
	trim.ivory=pal.finish("f6f2e8",.29,.06)
	trim.alloy=pal.finish("bbc0c3",.31,.61,.93)
	trim.trim=pal.finish("b7baba",.28,.46,.64)
	trim.chrome=pal.finish("d3d6d7",.17,.83,.36)
	trim.door=pal.finish("c4c6c4",.31,.55,.78)
	trim.skirt=pal.plain("686968",.53,.32)
	trim.shadow=pal.plain("383b3e",.56)
	trim.edge=pal.plain("224c70",.73)
	trim.bronze=pal.finish("958269",.33,.32)
	trim.strap=pal.plain("f9b531",.39,.01,.05)
	trim.guard=pal.finish("f5f1e4",.38,.08)
	trim.band=pal.finish("f7b511",.27,.26)
	trim.amber=pal.plain("f4bd2d",.47)
	trim.diffuser=pal.plain("fffefc",.44,0.,3.25)
	trim.milk=pal.plain("f7f9ff",.44,0.,4.32)
	trim.signal=pal.plain("ff4f27",.33,.0,2.1)
	trim.glass=pal.shader(preload("res://station/rail_window.gdshader"),{})
	trim.grounding=ShaderMaterial.new()
	trim.grounding.shader=preload("res://station/contact.gdshader")
	trim.patch=QuadMesh.new()
	trim.patch.size=Vector2(.88,3.88)
	trim.chrome=ShaderMaterial.new()
	trim.chrome.shader=preload("res://station/rail_chrome.gdshader")
	for t in [["ocean","25578e"],["leather","99604a"],["deck","aaa695"]]:
		trim[t[0]]=pal.shader(preload("res://station/rail_surface.gdshader"),{"tint":Color(t[1]),"fabric":0. if t[0]=="deck" else 1.})
	for key in ["placard0","placard1","placard2","placard3","ribbon","next","dot","warn","operator","destination","priority","notice","unit0","unit1","unit2","unit3","unit4","unit5"]:
		var mat=pal.plain("ffffff",.49)
		mat.albedo_texture=load("res://train/"+key+".png")
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.texture_repeat=false
		mat.emission_enabled=true
		mat.emission=Color.BLACK
		mat.emission_texture=mat.albedo_texture
		mat.emission_energy_multiplier=1.66 if key in ["next","dot","destination"] else .17
		trim[key]=mat

func portion(kind:String, z:float, side:=1., length:=1.):
	var part=MeshInstance3D.new()
	part.mesh=stock[kind]
	# Imported meshes are cached across the reference and editable stations.
	# Keep their material names intact when building another train.
	for j in part.mesh.get_surface_count():
		part.set_surface_override_material(j,trim[part.mesh.surface_get_material(j).resource_name])
	part.position.z=z
	part.scale=Vector3(side,1.,length)
	part.layers=TRACK
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)

func door(side:int,z:float,car:int,num:int):
	portion("board" if side<0 else "shut",z,side)
	var yaw=-side*PI/2.
	face(Vector3(side*1.260,2.111,z),Vector2(1.376,.174),trim.ribbon,yaw)
	if side>0:
		for d in [-1,1]:
			face(Vector3(side*1.435,1.049,z+.315*d),Vector2(.361,.087),trim.warn,yaw)
	else:
		for i in 4:
			var center=z-.418+i*.278
			box(Vector3(-1.585,.005,center),Vector3(.048,.009,.27),trim.trim)
			for k in [-1,1]: cyl(Vector3(-1.585,.011,center+.106*k),.006,.003,trim.dark,12)
		for s in [-1,1]:
			var stop=z+s*.605
			box(Vector3(-1.482,.043,stop),Vector3(.157,.063,.044),trim.skirt)
			box(Vector3(-1.486,.082,stop),Vector3(.139,.016,.046),trim.trim)
			for h in [.136,.57,1.68,1.967]:
				cyl(Vector3(-1.457,h,stop-s*.009),.007,.007,trim.alloy,12,Basis(Vector3.RIGHT,PI/2))
	if num==2:
		box(Vector3(side*1.569,2.055,z+.974),Vector3(.02,.124,.563),m.black)
		face(Vector3(side*1.582,2.055,z+.974),Vector2(.534,.108),trim.destination,-yaw)
	if num in [1,3]:
		face(Vector3(side*1.57,.622,z-.957),Vector2(.414,.109),trim["unit"+str(car)],-yaw)
	if num==1 or num==2:
		face(Vector3(side*1.57,.593,z+2.475),Vector2(.736,.205),trim.operator,-yaw)
	if num==0 or num==3:
		face(Vector3(side*1.405,1.443,z+(.806 if num==0 else -.806)),Vector2(.176,.226),trim.notice,yaw)
	for d in [-1,1]:
		var x=1.37*side
		var q=z+d*.738
		box(Vector3(x,1.731,q),Vector3(.077,.151,.076),trim.trim)
		box(Vector3(x-.043*side,1.73,q),Vector3(.012,.049,.049),"red")

func link_end(z:float,d:int):
	var yaw=PI if d>0 else 0.
	for s in [-1,1]:
		box(Vector3(s*.95,1.148,z),Vector3(.978,2.296,.13),trim.ivory)
		box(Vector3(s*.46,1.035,z-d*.013),Vector3(.066,2.069,.154),trim.trim)
		box(Vector3(s*.919,.063,z-d*.071),Vector3(.932,.126,.027),trim.skirt)
		face(Vector3(s*.93,1.446,z-d*.068),Vector2(.346,.444),trim.notice,yaw)
		box(Vector3(s*1.256,1.18,z-d*.073),Vector3(.145,.373,.04),trim.trim)
		for k in 6: box(Vector3(s*1.256,1.28-.011*k,z-d*.094),Vector3(.097,.005,.005),"dark")
		cyl(Vector3(s*1.256,1.114,z-d*.109),.031,.034,"red",24,Basis(Vector3.RIGHT,PI/2))
		for k in 5:
			box(Vector3(s*(.51+.024*(k%2)),1.,z+d*(.086+.044*k)),Vector3(.106,2.04,.044),"dark" if k%2 else "rubber")
			box(Vector3(0,2.05,z+d*(.087+.044*k)),Vector3(.94,.07,.044),"rubber")
			box(Vector3(s*(1.38+.041*(k%2)),1.105,z+d*(.086+.044*k)),Vector3(.09,2.54,.044),"rubber")
	box(Vector3(0,2.17,z),Vector3(1.,.31,.127),trim.ivory)
	box(Vector3(0,2.132,z-.089*d),Vector3(1.001,.176,.092),m.black)
	face(Vector3(0,2.132,z-.136*d),Vector2(.928,.127),trim.dot,yaw)
	box(Vector3(0,.005,z+d*.139),Vector3(1.067,.016,.32),trim.alloy)
	for k in 9: box(Vector3(0,.016,z+d*(.015+.032*k)),Vector3(.96,.005,.008),"slate")

func inside(i:int,z:float):
	var front=i==0
	var tail=i==5
	var low=-8.32 if front else -9.73
	var high=8.32 if tail else 9.73
	var mid=(low+high)*.5
	box(Vector3(0,-.134,z+mid),Vector3(3.12,.222,high-low),trim.alloy)
	box(Vector3(0,-.013,z+mid),Vector3(2.97,.026,high-low),trim.deck)
	for s in [-1,1]:
		box(Vector3(.719*s,.001,z+mid),Vector3(.016,.002,high-low),trim.skirt)
		for j in range(-1,2):
			put(trim.patch,trim.grounding,Vector3(1.181*s,.003,z+j*4.95),Basis(Vector3.RIGHT,-PI/2.))
	for j in range(-1,2): box(Vector3(0.,.001,z+j*4.95),Vector3(1.434,.002,.006),trim.skirt)
	for s in [-1,1]:
		box(Vector3(s*1.523,-.011,z+mid),Vector3(.07,.021,high-low),trim.alloy)
		if (s<0 and front) or (s>0 and tail):
			cab.cab(pivot(Vector3(0,0,z+s*8.32),PI if s<0 else 0.),front)
			for a in [-1,1]:
				box(Vector3(a*1.49,1.144,z+s*8.212),Vector3(.141,2.288,.216),trim.ivory)
				box(Vector3(a*1.5604,1.144,z+s*8.212),Vector3(.001,2.288,.216),trim.alloy)
				for k in [.825,2.157]: box(Vector3(a*1.561,k,z+s*8.212),Vector3(.006,.17 if k<1. else .09,.216),trim.band)
		else:
			link_end(z+s*9.656,s)
			for a in [-1,1]:
				portion("end_bay",z+s*8.9175,a)
				face(Vector3(a*1.392,1.587,z+s*8.918),Vector2(.458,.122),trim.priority,-a*PI/2.)
		for j in [-1,0,1]:
			var center=z+j*PITCH
			portion("saloon",center,s)
			for gap in [-1,1]:
				var at=Vector3(s*1.335,2.012,center+gap*.789)
				box(at,Vector3(.035,.259,1.35),trim.trim,Basis(Vector3.BACK,s*.248))
				put(shapes.face,trim["placard"+str(posmod(i+j+gap+s,4))],at+Vector3(-s*.021,-.006,0),Basis(Vector3.BACK,s*.248)*Basis(Vector3.UP,-s*PI/2.)*Basis.from_scale(Vector3(1.309,.232,1.)))
	for j in 4:
		var dz=(j-1.5)*PITCH
		for side in [-1,1]: door(side,z+dz,i,j)
		var a=maxf(dz-PITCH*.5,low)
		var b=minf(dz+PITCH*.5,high)
		portion("arch",z+(a+b)*.5,1.,(b-a)/PITCH)
		for k in [-1,1]:
			var lamp=light(Vector3(0.,1.818,z+(a+b)*.5+(b-a)*k*.25),3.75,.84,false,Color("fffefa"))
			lamp.light_cull_mask=TRACK|256
			lamp.light_specular=0.0
		if j in [1,2]:
			var at=Vector3(0,2.041,z+dz)
			box(at,Vector3(.953,.245,.086),"dark")
			for s in [-1,1]:
				face(at+Vector3.BACK*s*.044,Vector2(.881,.192),trim.next,0. if s>0 else PI)
				bar(at+Vector3(.303*s,.11,0),at+Vector3(.303*s,.255,0),.019,trim.chrome)
	cab.gear(pivot(Vector3(0.,0.,z)))
	flush()

func build():
	prepare()
	default_layer=TRACK
	for i in 6: inside(i,(i-2.5)*LEN)
