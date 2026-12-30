extends "res://station/geometry.gd"

const PSD=preload("res://station/psd.gd")
const Fixtures=preload("res://station/fixtures.gd")
const STEP=4.95
const EDGE=4.2
const H=3.18
var fixtures=Fixtures.new()
var doors=PSD.new()
var up:=true

func ceiling(z:float):
	var in_core=abs(z)>14.85 and abs(z)<24.75
	var edge_start=12.75
	if abs(z)<14.85 and abs(z)>9.9:
		var len=edge_start-9.9
		box(Vector3(0,H+.045,sign(z)*(9.9+len*.5)),Vector3(3.5,.072,len),"slate")
	elif abs(z)>24.75 and abs(z)<29.7:
		box(Vector3(0,H+.045,sign(z)*27.225),Vector3(3.5,.072,STEP),"slate")
	elif not in_core:
		box(Vector3(0,H+.045,z),Vector3(3.5,.072,STEP),"slate")
	for s in [-1,1]: box(Vector3(s*2.975,H+.045,z),Vector3(2.45,.072,STEP),"slate")
	for i in 14:
		var x=(i-6.5)*.6
		for j in 8:
			var off=(j-3.5)*STEP/8.
			if abs(x)<1.75 and abs(z+off)>12.9 and abs(z+off)<24.75: continue
			box(Vector3(x,H+.006,z+off),Vector3(.593, .012,STEP/8.-.007),m.platform_panel)
	for side in [-1,1]:
		var x=side*3.59
		box(Vector3(x,H-.01,z),Vector3(.196,.022,STEP),"aluminium")
		box(Vector3(x,H-.023,z),Vector3(.164,.012,STEP),"slate")
		for j in 4:
			var center=z+(j-1.5)*STEP/4.
			box(Vector3(x,H-.03,center),Vector3(.139,.013,STEP/4.-.031),"lamp" if j!=2 else "warm")
			for s in [-1,1]:
				box(Vector3(x+.085*s,H-.026,center),Vector3(.011,.021,STEP/4.-.004),"paint")
		for j in 2:
			var center=z+(j-.5)*STEP*.5
			# Reflected light from the linear strip in front of the door head.
			ceiling_light(Vector3(x,3.06,center),3.13,.39,Color("fffcfb"))
			var p=Vector3(side*(2.1 if abs(center)>12.3 and abs(center)<25.0 else 1.5),H-.012,center)
			box(p,Vector3(.590,.026,.595),"aluminium")
			box(p-Vector3.UP*.014,Vector3(.547,.008,.512),"warm" if side==1 else "lamp")
			var vent=p+Vector3(.003,-.001,.615)
			cyl(vent,.273,.03,"gray",64)
			cyl(vent-Vector3.UP*.015,.26,.017,"paint",64)
			cyl(vent-Vector3.UP*.025,.203,.01,"slate",64)
			for i in 3: cyl(vent-Vector3.UP*(.032+i*.018),.167-.043*i,.02,"panel",48,Basis.IDENTITY,1.17)
		for p in [-1,1]:
			if abs(z+p*1.18)>12.55 and abs(z+p*1.18)<24.75: continue
			cyl(Vector3(side*.88,H-.024,z+p*1.18),.052,.056,"paint")
			cyl(Vector3(side*.88,H-.058,z+p*1.18),.035,.026,"gray")
			cyl(Vector3(side*.88,H-.08,z+p*1.18),.062,.025,"paint")
		var tint=Color("fffaf7") if z<0 else Color("fbfcff")
		ceiling_light(Vector3(side*2.65,2.87,z),4.94,.64,tint)
		light(Vector3(side*2.47,2.62,z),4.64,.43 if abs(z)>12. and abs(z)<25. else .74,false,tint)
	if abs(z-STEP*.5)>12.55 and abs(z-STEP*.5)<24.75: return
	box(Vector3(0,H-.012,z-STEP*.5),Vector3(8.39,.024,.089),"aluminium")

func baffle(z:float):
	ceiling_box(Vector3(0,2.94,z),Vector3(8.36,.45,.048))
	var pane=StandardMaterial3D.new()
	pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color=Color(.72,.81,.83,.09)
	pane.roughness=.085
	for y in [2.73,3.162]:
		box(Vector3(0,y,z),Vector3(8.36,.029,.038),"steel")
	for i in range(-3,4):
		box(Vector3(i*1.38,2.94,z),Vector3(.025,.43,.027),"aluminium")
	for i in range(-3,3):
		box(Vector3((i+.5)*1.38,2.94,z),Vector3(1.36,.4,.008),pane)

func badge(z:float,blue:bool):
	var p=Vector3(0,0,z)
	cyl(p+Vector3.UP*1.59,.636,H,"slate",96)
	cyl(p+Vector3.UP*.045,.652,.09,"rubber",96)
	for pair in [[.09,.90],[.9,1.84],[1.84,2.82],[2.82,3.18]]:
		var h=(pair[0]+pair[1])*.5
		cyl(p+Vector3.UP*h,.645,pair[1]-pair[0]-.005,"blue" if blue else "paint",112)
		for s in [-1,1]: box(p+Vector3(.645*s,h,0),Vector3(.0015,pair[1]-pair[0]-.005,.0035),"gray")
	for s in [-1,1]:
		if s==1 and z<0: continue
		var yaw=s*PI/2
		arc(p+Vector3.UP*1.45,.657,.779,1.143,yaw,"post"+str(-s))
		for a in [-.558,.558]:
			for y in [1.07,1.79]:
				var norm=Vector3(sin(yaw+a),0,cos(yaw+a))
				bar(p+Vector3.UP*y+norm*.656,p+Vector3.UP*y+norm*.661,.006,"steel")
	if not blue:
		fixtures.speaker(pivot(p+Vector3(.645,2.65,0)),m)

func information_case(z:float):
	# V63: shallow silver cabinets on either side of the round column.
	var p=Vector3(0,0,z)
	box(p+Vector3.UP*.058,Vector3(.556,.11,.979),"rubber")
	box(p+Vector3.UP*.938,Vector3(.59,1.674,1.022),"aluminium")
	box(p+Vector3.UP*1.782,Vector3(.611,.034,1.038),"steel")
	for s in [-1,1]:
		var front=p+Vector3(.298*s,0,0)
		box(front+Vector3.UP*.928,Vector3(.01,1.607,.977),"slate")
		box(front+Vector3(.009*s,.928,0),Vector3(.013,1.596,.964),"paint")
		box(front+Vector3(.022*s,1.238,0),Vector3(.018,.854,.795),"steel")
		box(front+Vector3(.033*s,1.238,0),Vector3(.008,.805,.756),"dark")
		face(front+Vector3(.04*s,1.24,0),Vector2(.561,.789),m.case_poster,s*PI/2)
		box(front+Vector3(.017*s,.429,0),Vector3(.005,.023,.61),"yellow")
		box(front+Vector3(.016*s,.661,.363),Vector3(.021,.174,.046),"steel")
		bar(front+Vector3(.036*s,.61,.363),front+Vector3(.036*s,.71,.363),.013,"rubber")
		for k in 8: box(front+Vector3(.017*s,.177+.014*k,0),Vector3(.004,.006,.367),"gray")

func way_sign(x:float,z:float,n:int):
	var w=1.96
	ceiling_box(Vector3(x,2.496,z),Vector3(w+.024,.44,.112))
	for dx in [-.68,.68]:
		bar(Vector3(x+dx,2.68,z),Vector3(x+dx,H,z),.014,"steel")
		cyl(Vector3(x+dx,H-.019,z),.038,.032,"aluminium")
	box(Vector3(x,2.496,z),Vector3(w+.024,.44,.112),"steel")
	for s in [-1,1]:
		var num=n
		if s<0: num=0 if n else (4 if up else 1)
		face(Vector3(x,2.496,z+s*.057),Vector2(w,.412),"way"+str(num),PI if s<0 else 0.)

func rail(x:float,z:float):
	var sign_x=sign(x)
	var cx=x+sign_x*2.13
	if sign_x>0 and up: cx=6.02
	box(Vector3(cx,-1.56,z),Vector3(4.26,.19,STEP),"concrete")
	box(Vector3(x+sign_x*4.22,1.,z),Vector3(.12,5.,STEP),"concrete")
	for j in 8:
		var zp=z+(j-3.5)*STEP/8
		box(Vector3(cx,-1.36,zp),Vector3(2.46,.23,.27),"slate")
		for d in [-1,1]:
			box(Vector3(cx+d*.72,-1.225,zp),Vector3(.32,.042,.18),"rubber")
	for d in [-1,1]:
		for profile in [[-1.18,.15,.029],[-1.115,.034,.13],[-1.034,.078,.05]]:
			box(Vector3(cx+.72*d,profile[0],z),Vector3(profile[1],profile[2],STEP),"steel")
	for y in [.14,.22,.31,1.78,1.84]:
		bar(Vector3(cx+sign_x*1.96,y,z-STEP*.5),Vector3(cx+sign_x*1.96,y,z+STEP*.5),.023,"dark")
	box(Vector3(cx+sign_x*1.92,1.45,z),Vector3(.18,3.9,.25),"dark")

func bay(index:int):
	var z=(index+.5)*STEP
	ceiling(z)
	for s in [-1,1]:
		var side=EDGE*s
		default_layer=4 if s>0 else 8
		rail(side,z)
		default_layer=1
		var place=pivot(Vector3(side,0,z),PI if s<0 else 0.)
		var number=posmod((index if up else -index-1)+12,24)
		doors.build(place,m,"%d-%d"%[1+int(number/4),1+number%4],up,posmod(index,4),s<0,up and s>0)
		for j in 7:
			tactile(Vector3(side-s*.754,0,z+(j-3.)*.3))
		for d in [-1,1]:
			plate(Vector3(side-s*.705,.011,z+d*.79),-s)
		plate(Vector3(side-s*.803,.011,z),s)

func probe(z:float):
	var rp=ReflectionProbe.new()
	rp.size=Vector3(8.68,3.52,15.1)
	rp.interior=true
	rp.box_projection=true
	rp.intensity=.93
	rp.max_distance=28.
	rp.cull_mask=1|4|8|32
	rp.enable_shadows=false
	root.add_child(rp)
	rp.position=Vector3(0,1.59,z)

func build(outbound:=false):
	up=not outbound
	if not m.has("platform_panel"):
		# The ceiling stays in shade between the two continuous rows of lights.
		m.platform_panel=m.panel.duplicate()
		m.platform_panel.set_shader_parameter("tint",Color("a3a09e"))
	var stone=m.floor.duplicate()
	stone.set_shader_parameter("center_x",16.92 if outbound else 0.0)
	m["stone"+str(up)]=stone
	box(Vector3(0,-.14,0),Vector3(8.4,.28,STEP*24),stone,Basis.IDENTITY,2)
	box(Vector3(0,-.14,0),Vector3(8.4,.28,STEP*24),"gray",Basis.IDENTITY,32)
	for i in range(-12,12):
		bay(i)
		if posmod(i,3)==2: flush()
	for s in [-1,1]:
		for i in range(3,6):
			badge(s*i*9.9,i==3)
			if s<0 or i!=3: fixtures.bench(pivot(Vector3(0,0,s*(i*9.9+4.5))),m)
			if i!=4:
				baffle(s*(i*9.9+1.8))
				way_sign(2.38,s*(i*9.9+2.5),3 if up else 2)
				way_sign(-2.38,s*(i*9.9+2.5),0)
		fixtures.display(pivot(Vector3(-2.6,0,s*27.1),PI),m,up)
		# Glazed end wall, restrained utility panels and two dark tunnel mouths.
		var z=s*59.34
		box(Vector3(0,1.52,z),Vector3(8.39,3.36,.15),"blue")
		for q in [-1,1]:
			box(Vector3(q*2.79,1.14,z-s*.11),Vector3(1.3,2.29,.12),"steel")
			box(Vector3(q*2.79,1.58,z-s*.18),Vector3(.98,.89,.037),"dark")
			bar(Vector3(q*2.42,1.16,z-s*.23),Vector3(q*2.42,.85,z-s*.23),.021,"steel")
			var x=6.02 if q>0 and up else q*6.33
			for j in range(17):
				var a=PI/16.*j
				var p=Vector3(x+2.02*cos(a),1.18+2.02*sin(a),z)
				box(p,Vector3(.19,.413,1.42),"concrete",Basis(Vector3.BACK,a))
			if up and q>0:
				# Close the exposed side of the platform slab and tunnel cheeks.
				for k in [-1,1]:
					box(Vector3(x+1.996*k,-.159,z),Vector3(.19,2.725,1.43),"concrete")
				box(Vector3(4.098,.92,z+s*.41),Vector3(.21,4.75,1.34),"concrete")
				if s<0:box(Vector3(4.12,-.804,0.),Vector3(.152,1.19,118.8),"concrete")
				box(Vector3(4.198,1.04,z-s*.14),Vector3(.085,4.9,.64),"concrete")
				box(Vector3(x,3.52,s*70.74),Vector3(4.42,.39,23.91),"concrete")
				box(Vector3(x,3.26,s*59.26),Vector3(4.13,.113,1.52),"concrete")
				for j in 17:
					var angle=PI/16.*j
					var b=Basis(Vector3.BACK,angle)
					box(Vector3(x+2.102*cos(angle),1.18+2.102*sin(angle),s*71.75),Vector3(.16,.429,23.42),"concrete",b)
				for k in [-1,1]:
					box(Vector3(x+2.048*k,-.146,s*71.75),Vector3(.141,2.69,23.46),"concrete")
				for j in 8:
					for k in [-1,1]:
						var pos=Vector3(x+1.868*k,1.27,s*(60.58+j*2.92))
						box(pos,Vector3(.071,.087,.681),"slate")
						box(pos-Vector3.RIGHT*k*.04,Vector3(.018,.046,.55),"warm")
						if j%2==0: light(pos-Vector3.RIGHT*k*.28,2.19,.28,false,Color("f4dfbb"))
			for j in 5: rail(EDGE*q,s*(61.875+STEP*j))
			box(Vector3(x,1.,s*84.),Vector3(4.35,5.,.4),"black")
		for j in 8:
			tactile(Vector3((j-3.5)*.30,0,s*12.35))
		for j in 7:
			tactile(Vector3(s*.75,0,s*(10.25+j*.30)),false)
		for j in 11:
			tactile(Vector3(s*(.75-j*.30),0,s*9.95),j==0 or j==10,true)
	badge(0,false)
	baffle(.85)
	light(Vector3(1.61,2.98,-6.48),.72,.35,false,Color("50ffbf"))
	for s in [-1,1]: badge(s*8.79,true)
	way_sign(2.13,2.33,3 if up else 2)
	way_sign(-2.13,-1.60,0)
	fixtures.bench(pivot(Vector3(0,0,3.73)),m)
	fixtures.board(pivot(Vector3(0,0,-3.75)),m)
	fixtures.display(pivot(Vector3(2.56,0,-6.43)),m,up)
	fixtures.cctv(pivot(Vector3(3.16,H,4.8)),m)
	fixtures.cctv(pivot(Vector3(-3.16,H,-4.8)),m)
	if fixtures.has_method("security"):
		fixtures.security(pivot(Vector3(3.43,H,-6.53)),m)
		fixtures.escape(pivot(Vector3(1.61,H,-6.47)),m)
		fixtures.cleaner(pivot(Vector3(.935,0,-8.79)),m)
		fixtures.bin(pivot(Vector3(0.,0,5.54)),m)
		fixtures.cleaner(pivot(Vector3(-.935,0,-8.79),PI),m)
		if not m.has("case_poster"): m.case_poster=preload("res://station/palette.gd").new().print_mat("nav_ad",.34)
		for s in [-1,1]: information_case(1.236*s)
	flush()
	probe(-4.89)
	probe(4.89)


