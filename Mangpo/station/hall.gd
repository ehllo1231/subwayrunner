extends "res://station/geometry.gd"
const Furnish=preload("res://station/hall_items.gd")
const Palette=preload("res://station/palette.gd")
const Fixtures=preload("res://station/fixtures.gd")
const C=8.46
var f=Furnish.new()
var fixtures=Fixtures.new()
var keep_out:Array=[]
var gate_z=[]
var pane=StandardMaterial3D.new()
var marks={}

func solid(x,z,w,d):
	keep_out.append(Rect2(x-w*.5,z-d*.5,w,d))

func floor_patch(x1,x2,z1,z2,h:=.0):
	box(Vector3((x1+x2)*.5,h-.092,(z1+z2)*.5),Vector3(x2-x1,.184,z2-z1),m.hall if h==0 else m.upper,Basis.IDENTITY,2)

func lid(x1,x2,z1,z2,h:=.0):
	var w=x2-x1
	var d=z2-z1
	var center=Vector3((x1+x2)*.5,h+3.418,(z1+z2)*.5)
	box(center,Vector3(w,.028,d),"slate")
	var nx=roundi(w/.62)
	var nz=roundi(d/.62)
	for i in nx:
		for j in nz:
			var p=center+Vector3(w*((i+.5)/nx-.5),-.023,d*((j+.5)/nz-.5))
			var lamp=(i%6==nx%6/2 and j%5==2)
			var grille=i%8==2 and j%11==4
			box(p,Vector3(w/nx-.005,.018,d/nz-.005),"dark" if grille else "panel")
			if lamp:
				box(p-Vector3.UP*.019,Vector3(w/nx-.025,.022,d/nz-.025),"steel")
				box(p-Vector3.UP*.032,Vector3(w/nx-.058,.012,d/nz-.064),"lamp" if i%4==0 else "warm")
			if grille:
				for k in 10: box(p+Vector3((k-4.5)*w/nx*.096,-.012,0),Vector3(.035,.012,d/nz-.025),"aluminium")
	for i in maxi(1,roundi(w/5.3)):
		for j in maxi(1,roundi(d/5.3)):
			ceiling_light(center+Vector3(w*((i+.5)/maxi(1,roundi(w/5.3))-.5),-.45,d*((j+.5)/maxi(1,roundi(d/5.3))-.5)),5.64,2.39 if h<1. else 2.46)

func wall(x1,z1,x2,z2,h:=.0,skin:="blue"):
	var a=Vector3(x1,h,z1)
	var b=Vector3(x2,h,z2)
	var d=a.distance_to(b)
	var rot=Basis(Vector3.UP,PI/2. if x1==x2 else 0.)
	var n=ceili(d/.95)
	box((a+b)*.5+Vector3.UP*1.69,Vector3(d,3.42,.068),"slate",rot)
	box((a+b)*.5+Vector3.UP*.065,Vector3(d,.13,.119),"rubber",rot)
	for i in n:
		var p=a.lerp(b,(i+.5)/n)
		for j in 4:
			box(p+Vector3.UP*(.13+.8175*(j+.5)),Vector3(d/n-.006,.81,.109),skin,rot)

func rail(a:Vector3,b:Vector3):
	var d=a.distance_to(b)
	if d<.06:return
	var rot=Basis(Vector3.UP,PI*.5 if a.x==b.x else 0.)
	var n=ceili(d/1.8)
	for i in n+1:
		var p=a.lerp(b,float(i)/n)
		cyl(p+Vector3.UP*.5,.031,1.,"steel",16)
		cyl(p+Vector3.UP*.016,.075,.032,"steel",24)
		if i<n:
			box(a.lerp(b,(i+.5)/n)+Vector3.UP*.50,Vector3(d/n-.064,.808,.022),pane,rot)
	bar(a+Vector3.UP,b+Vector3.UP,.04,"steel")
	bar(a+Vector3.UP*.112,b+Vector3.UP*.112,.017,"steel")
	solid((a.x+b.x)*.5,(a.z+b.z)*.5,abs(b.x-a.x)+.04,abs(b.z-a.z)+.04)

func direction(x,z,yaw,front,back,h:=.0):
	var p=Vector3(x,2.57+h,z)
	var rot=Basis(Vector3.UP,yaw)
	ceiling_box(p,Vector3(2.888,.542,.095),rot)
	box(p,Vector3(2.888,.542,.095),"aluminium",rot)
	for s in [-1,1]:
		var at=p+rot.x*s*1.08
		bar(at+Vector3.UP*.265,at+Vector3.UP*.84,.023,"steel")
		cyl(at+Vector3.UP*.793,.059,.042,"aluminium")
		var key=front if s>0 else back
		if key=="": continue
		if not marks.has(key): marks[key]=Palette.new().print_mat("nav_"+key,.45)
		face(p+rot.z*.049*s,Vector2(2.86,.51),marks[key],yaw if s>0 else yaw+PI)

func gates(x,side,z):
	var yaw=side*PI/2
	for j in 6:
		var gz=z+(j-2.5)*1.08
		f.gate(pivot(Vector3(x,0,gz),yaw),m)
		solid(x,gz,1.755,.3)
	for i in 5:
		for j in [-1,1]:
			tactile(Vector3(x+1.26*j,0,z+(i-2)*1.08))
	direction(x,z,yaw,"up" if side>0 else "down","main" if z<0 else "walk")
	for j in 10: tactile(Vector3(x+side*(1.56+.3*j),0,z),false,true)

func pillar(x,z):
	var a=Vector3(x,0,z)
	box(a+Vector3.UP*1.7,Vector3(1.025,3.4,1.025),"slate")
	for j in 4:
		box(a+Vector3.UP*(.132+(j+.5)*.817),Vector3(1.04,.811,1.04),"blue")
	box(a+Vector3.UP*.065,Vector3(1.052,.13,1.052),"rubber")
	solid(x,z,1.05,1.05)

func build():
	pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color=Color("629b97",.48)
	pane.roughness=.15
	m.nav_stripe=Palette.new().plain("25599c",.37)
	m.hall=m.floor.duplicate()
	m.hall.set_shader_parameter("hall",true)
	m.hall.set_shader_parameter("reflectivity",.37)
	m.upper=m.hall.duplicate()
	m.upper.set_shader_parameter("reflectivity",.16)
	# Paid islands and the public spine. No floor polygons cross the stair voids.
	floor_patch(-5.1,-1.75,-29.7,29.7)
	floor_patch(1.75,15.17,-29.7,29.7)
	floor_patch(18.67,22.02,-29.7,29.7)
	for x in [0.,16.92]:
		for ends in [[-29.7,-24.75],[-12.75,12.75],[24.75,29.7]]:
			floor_patch(x-1.75,x+1.75,ends[0],ends[1])
		var s=1 if x==0 else -1
		var edge=x+4.8*s
		var outer=x-5.1*s
		wall(outer,-29.7,outer,29.7)
		solid(outer,0,.11,59.4)
		for z in [-19.5,19.5]:
			gates(edge,s,z)
			f.fire(pivot(Vector3(outer+.13*s,0,z),s*PI/2),m)
			for j in 21:
				tactile(Vector3(x+2.94*s,0,sign(z)*(19.8+j*.3)),false)
			for j in 13:
				tactile(Vector3(x+s*(2.94-j*.3),0,sign(z)*26.1),j==0 or j==12,true)
		for ends in [[-29.7,-22.2],[-16.8,16.8],[22.2,29.7]]:
			rail(Vector3(edge,0,ends[0]),Vector3(edge,0,ends[1]))
		for z in [-29.7,29.7]: rail(Vector3(outer,0,z),Vector3(edge,0,z))
		for z in [-9.,0.,9.]:
			pillar(x,z)
			pillar(edge,z)
		fixtures.bench(pivot(Vector3(x,0,4.5)),m)
		solid(x,4.5,.51,2.4)
		f.ad(pivot(Vector3(x+2.8*s,0,-6)),m)
		solid(x+2.8*s,-6,1.65,1.65)
	for z in [-24.,-12.,0.,12.,24.]:
		lid(-5.1,22.02,max(-29.7,z-6.),min(29.7,z+6.))
		flush()
	# Recessed fire hose panel facing the passenger leaving gates 109–110.
	for sign_x in [-1]:
		var edge=8.46+sign_x*6.685
		f.fire(pivot(Vector3(edge,0,19.72),-sign_x*PI/2),m)
		solid(edge,19.72,.16,.89)
		var conduit=Vector3(edge,2.37,19.72)
		bar(conduit-Vector3.UP*.17,conduit+Vector3.UP, .014,"steel")
		box(conduit,Vector3(.08,.16,.19),"paint")
		cyl(conduit-Vector3.RIGHT*.052*sign_x,.043,.044,"red",24,Basis(Vector3.BACK,PI/2))
	# Equipment backs to the fare line. East and west end connections remain open.
	# V22–24. Timber slats on dark steel hoops parallel to the glass rail.
	var seat=Vector3(5.31,0,23.72)
	var grain=fixtures._finish("wood").duplicate()
	grain.albedo_color=Color("ad7962")
	for k in [-1,0,1]:
		box(seat+Vector3(.132*k,.422,0),Vector3(.126,.046,1.98),grain)
	for s in [-1,1]:
		for h in [.027,.378]:
			box(seat+Vector3(0,h,.892*s),Vector3(.409,.041,.039),"black")
		for side in [-1,1]:
			box(seat+Vector3(.183*side,.206,.892*s),Vector3(.043,.39,.039),"black")
			cyl(seat+Vector3(.131*side,.446,.892*s),.006,.002,"steel",12)
			box(seat+Vector3(.183*side,.008,.892*s),Vector3(.053,.016,.054),"rubber")
	for h in [.856,.94]: bar(seat+Vector3(-.26,h,-1.08),seat+Vector3(-.26,h,1.08),.024,"steel")
	for s in [-1,1]: bar(seat+Vector3(-.26,.01,s*1.08),seat+Vector3(-.26,.941,s*1.08),.024,"steel")
	solid(5.31,23.72,.56,2.16)
	f.library(pivot(Vector3(5.26,0,26.71),PI/2),m)
	solid(5.26,26.71,.70,3.43)
	f.lockers(pivot(Vector3(5.26,0,-13.61),PI/2),m)
	solid(5.26,-13.61,.68,2.96)
	f.booth(pivot(Vector3(11.35,0,-24.64),-PI/2),m)
	solid(11.35,-24.64,2.2,3.60)
	f.toilet(pivot(Vector3(11.19,0,-12.51),-PI/2),m)
	solid(11.19,-12.51,1.80,4.8)
	f.shop(pivot(Vector3(11.,0,4.4),-PI/2),m)
	solid(11.,4.4,2.1,5.4)
	for i in 3: f.ticket(pivot(Vector3(5.38,0,11.7+i*.95),PI/2),m)
	solid(5.38,12.65,.87,2.85)
	fixtures.board(pivot(Vector3(5.1,0,-5.3)),m)
	solid(5.1,-5.3,.17,2.29)
	for z in [14.,24.,-4.]:
		f.ad(pivot(Vector3(10.92,0,z)),m)
		solid(10.92,z,1.65,1.65)
		if z!=24.:
			for s in [-1,1]:
				face(Vector3(10.92,1.28,z+.832*s),Vector2(1.52,2.19),Palette.new().print_mat("nav_ad",.56),PI if s<0 else 0.)
	light(Vector3(9.86,1.06,24.83),3.80,1.07,false,Color("ff9a57"))
	for z in [-26.,26.]:
		fixtures.cctv(pivot(Vector3(7.72,3.4,z-1.12)),m)
	direction(C,23.35,0.,"left","walk")
	direction(C,-23.,0.,"east","platforms")
	direction(C,15.,PI,"right","east")
	for i in range(-107,122):
		var z=.3*i
		tactile(Vector3(C,0,z),i in [-107,-65,65,107])
	flush()
	ends_and_corridor()
	var shadow=ShaderMaterial.new()
	shadow.shader=preload("res://station/contact.gdshader")
	var patch=QuadMesh.new()
	patch.size=Vector2.ONE
	for r in keep_out:
		if maxf(r.size.x,r.size.y)>6.: continue
		put(patch,shadow,Vector3(r.get_center().x,.001,r.get_center().y),Basis(Vector3.RIGHT,-PI/2)*Basis.from_scale(Vector3(r.size.x+.6,r.size.y+.64,1)),2)
	flush()
	for z in [-20.,19.5]:
		var probe=ReflectionProbe.new()
		probe.size=Vector3(14.,3.78,22.)
		probe.interior=true
		probe.cull_mask=1
		probe.box_projection=true
		probe.max_distance=25.
		root.add_child(probe)
		probe.position=Vector3(C,1.64,z)

func ends_and_corridor():
	for s in [-1,1]:
		var a=-35.4 if s<0 else 29.7
		var b=a+5.7
		floor_patch(-12.94,29.86,a,b)
		lid(-12.94,29.86,a,b)
		wall(-12.94,a,-12.94,b)
		if s<0: wall(29.86,a,29.86,b)
		wall(22.02,s*29.7,29.86,s*29.7)
		wall(-12.94,s*29.7,-8.14,s*29.7)
		if s<0: wall(-8.14,a,25.06,a)
		else:
			wall(-12.94,b,5.76,b)
			wall(11.16,b,13.1,b)
			wall(17.9,b,28.5,b)
		for j in range(-63,64): tactile(Vector3(C+.30*j,0,32.1*s),j in [-63,63],true)
		direction(-6.64,s*32.45,PI if s<0 else .0,"platforms","east" if s<0 else "platforms")
		direction(3.2,s*32.45,PI/2,"east" if s<0 else "platforms","platforms")
		direction(21.6,s*32.45,-PI/2,"east" if s<0 else "side","platforms")
	for x in [-10.54,27.46]:
		for j in 10: tactile(Vector3(x,0,-32.4-.3*j),j==9)
	floor_patch(-8.14,-5.1,-29.7,29.7)
	lid(-8.14,-5.1,-29.7,29.7)
	wall(-8.14,-29.7,-8.14,29.7)
	for i in range(-106,107): tactile(Vector3(-6.64,0,.3*i),i==0)
	floor_patch(5.76,11.16,35.4,37.)
	lid(5.76,11.16,35.4,37.)
	for s in [-1,1]:
		wall(C+2.7*s,35.4,C+2.7*s,39.4,0.,"paint")
		wall(C+2.7*s,39.4,C+2.7*s,50.,1.2,"paint")
		for h in [.67,.92]:
			bar(Vector3(C+2.56*s,h,37.),Vector3(C+2.56*s,h+1.2,39.4),.025,"steel")
			for j in 4:
				var pin=Vector3(C+2.56*s,h+j*.33-.018,37.15+j*.66)
				bar(pin,pin+Vector3.UP*.09,.013,"steel")
				bar(pin,pin+Vector3.RIGHT*s*.13,.013,"steel")
				bar(pin+Vector3.RIGHT*s*.069,pin+Vector3.RIGHT*s*.091,.038,"aluminium")
			for n in [0,1]:
				var end=Vector3(C+s*2.56,h+1.2*n,37.+2.4*n)
				bar(end,end+Vector3.BACK*(n-.5)*.6,.025,"steel")
	var core=load("res://station/core.gd").new(root,m)
	core._prepare()
	for j in 11:
		tactile(Vector3(5.93+j*.296,0,36.65))
		tactile(Vector3(5.93+j*.296,1.2,39.77))
	for j in 8:
		box(Vector3(7.36,j*.15+.07,37.15+j*.30),Vector3(3.21,.16,.30),core.finishes.stone)
		box(Vector3(7.36,j*.15+.151,37.039+j*.30),Vector3(3.17,.004,.046),"dark")
		box(Vector3(10.06,j*.15+.125,37.23+j*.30),Vector3(2.11,.013,.021),"dark",Basis(Vector3.RIGHT,-atan(.5)))
		box(Vector3(C,.15*j+3.471,37.15+.3*j),Vector3(5.4,.16,.31),"panel")
	box(Vector3(C,3.814,38.20),Vector3(5.39,.143,2.70),"paint",Basis(Vector3.RIGHT,-atan(.5)))
	box(Vector3(10.06,.532,38.2),Vector3(2.19,.127,2.684),core.finishes.stone,Basis(Vector3.RIGHT,-atan(.5)))
	bar(Vector3(8.96,.94,37.),Vector3(8.96,2.14,39.4),.026,"steel")
	for i in 4: cyl(Vector3(8.96,i*.4+.47,37.+.8*i),.023,.94,"steel")
	floor_patch(5.76,11.16,39.4,50.,1.2)
	lid(5.76,11.16,39.4,50.,1.2)
	direction(C,44.2,0.,"platforms","",1.2)
	for s in [-1,1]:
		var x=C+2.61*s
		box(Vector3(x,2.85,43.),Vector3(.12,3.25,.10),"steel")
		var v=Vector3(x-.62*s,2.77,43.)
		box(v,Vector3(1.22,2.98,.025),pane)
		for y in [1.31,4.23]: box(Vector3(v.x,y,v.z),Vector3(1.27,.092,.047),"steel")
		box(Vector3(v.x-s*.61,v.y,v.z),Vector3(.071,2.96,.075),"steel")
		bar(Vector3(v.x-s*.48,2.,42.96),Vector3(v.x-s*.48,2.45,42.96),.022,"steel")
		box(v-Vector3.UP*.35,Vector3(1.2,.044,.031),"aluminium")
		for j in 6:
			box(v+Vector3((j-2.5)*.184,-.23,0),Vector3(.165,.047,.031),"nav_stripe")
		box(Vector3(x,3.87,37.98),Vector3(.10,1.25,2.93),"paint")
	box(Vector3(C,2.86,43.),Vector3(.119,3.26,.124),"steel")
	box(Vector3(C,4.345,43.),Vector3(5.18,.16,.14),"aluminium")
	for s in [-1,1]:
		box(Vector3(C+s*.685,4.05,43.),Vector3(1.229,.45,.022),pane)
		box(Vector3(C+s*.685,3.81,43.),Vector3(1.288,.073,.088),"steel")
		for dx in [.19,1.16]:
			var a=Vector3(C+s*dx,2.05,43.081)
			bar(a,a+Vector3.UP*.57,.021,"steel")
			for h in [.058,.51]:
				var mount=a+Vector3.UP*h-Vector3.BACK*.08
				bar(a+Vector3.UP*h,mount,.016,"steel")
				bar(mount,Vector3(C if dx<.5 else C+s*1.38,mount.y,mount.z),.018,"steel")
	box(Vector3(C,1.206,43.),Vector3(5.15,.012,.115),"steel")
	for n in range(1,9): m["to_exit"+str(n)]=Palette.new().print_mat("to_exit"+str(n),.59)
	m.turn_hall=Palette.new().print_mat("to_turn",.6)
	m.to_hall=Palette.new().print_mat("to_hall",.59)
	m.nav_ad=Palette.new().print_mat("nav_ad",.24)
	m.public_info=[m.nav_ad]
	for n in 3:m.public_info.append(Palette.new().print_mat("to_poster"+str(n),.27))
	preload("res://station/access.gd").build(self)
	direction(C,41.6,PI,"walk","",1.2)
	direction(-5.,52.5,PI/2,"walk","platforms",1.2)
	direction(-25.,52.5,PI/2,"4576","platforms",1.2)
	direction(-30.2,38.4,0.,"67","platforms",1.2)
	direction(-34.1,55.9,PI/2,"45","bend",1.2)
	direction(8.46,-28.,0.,"18","platforms")
	direction(14.32,32.45,-PI/2,"123","platforms")
	# The lower landing in V03 has a yellow call point opposite the stair.
	var safe=Vector3(-27.935,2.704,56.36)
	box(safe,Vector3(.21,2.206,1.039),"steel")
	face(safe-Vector3.RIGHT*.107,Vector2(1.021,2.185),Palette.new().print_mat("to_safe",.24),-PI/2)
	box(safe-Vector3.RIGHT*.13,Vector3(.088,.242,.139),"slate")
	cyl(safe-Vector3.RIGHT*.191,.043,.049,"red",24,Basis(Vector3.BACK,PI/2.))
	box(safe+Vector3(-.071,1.175,0),Vector3(.242,.088,.982),"steel")
	box(safe+Vector3(-.071,1.124,0),Vector3(.173,.027,.783),"warm")
	cyl(safe+Vector3(-.137,1.276,.423),.073,.111,"red")
	light(safe+Vector3(-.34,1.03,0),1.1,.47)
	solid(safe.x,safe.z,.4,1.04)
	for side in [-1,1]:
		var z=55.9+side*.97
		box(Vector3(-39.27,1.205,z),Vector3(5.46,.009,1.58),"slate")
		for x in [-42.,-36.54]:
			box(Vector3(x,1.21,z),Vector3(.06,.014,1.61),"steel")
	for y in [1.96,2.17]:
		bar(Vector3(-28.18,y,55.17),Vector3(-28.18,y,58.12),.022,"steel")
		for z in [55.26,57.84]:
			bar(Vector3(-28.18,y,z),Vector3(-27.88,y,z),.015,"steel")
	var ads=[m.nav_ad]
	for j in 3: ads.append(Palette.new().print_mat("to_poster"+str(j),.28))
	for z in [53.61,58.19]:
		for x in [-39.96,-38.2]:
			box(Vector3(x,2.804,z),Vector3(1.64,2.33,.14),"steel")
			face(Vector3(x,2.804,z+(.072 if z<55. else -.072)),Vector2(1.55,2.224),ads.pop_front(),0. if z<55. else PI)
	for j in 192: tactile(Vector3(-30.2,1.2,55.9-j*.3),j in [0,11,89,191])
	for j in range(1,126): tactile(Vector3(-32.6,1.2,55.9+j*.3),j==125)
	for j in range(1,126): tactile(Vector3(-30.2+.3*j,1.2,52.6),j==125,true)
	for j in range(1,44): tactile(Vector3(-30.2-.3*j,1.2,55.9),j in [8,43],true)
	for j in range(1,38): tactile(Vector3(-30.2-.3*j,1.2,29.2),j==37,true)
	for x in [-3.6,2.7]:
		f.fire(pivot(Vector3(x,1.2,54.87),PI),m)
		solid(x,54.87,.85,.18)
		box(Vector3(x+1.57,2.8,54.90),Vector3(1.75,1.12,.08),"aluminium")
		face(Vector3(x+1.57,2.8,54.855),Vector2(1.71,1.08),Palette.new().print_mat("nav_map",.22),PI)
		cyl(Vector3(x,3.57,54.84),.081,.055,"red",28,Basis(Vector3.RIGHT,PI/2))
