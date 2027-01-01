extends Node3D
## All editor boxes share one multimesh. Horizontal decks are clipped on rebuild,
## not per frame. No lights, shadow maps or 3D text during editing.
const P=preload("res://editor/plan.gd")
const L=preload("res://editor/layout.gd")
const SHADE=preload("res://editor/massing.gdshader")
const CEILING="333a43"
const PALETTE={"hall":"accee0","platform":"92b6d0","passage":"b9d5e4","walk":"e3cfad","road":"aa9983","train":"426e98"}
var sources={}
var batches={}
var plan
var runtime=false
var cut=0
var active=1
var spread=0.
var level_offsets=[]
var visible_ids={}
var materials={}
var geometry
var palette={}
var gate_kit
var train_factory
var signs=[]

static func play_environment()->Environment:
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("a6cae4")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.88
	return env

func lift(index:int)->float:
	return level_offsets[index]

func base(o)->float:
	return plan.y(o)+lift(o.level)

func high(o)->float:
	if o.k in P.LINKS: return plan.top(o)+lift(o.to)
	return base(o)+o.h

func allowed(o)->bool:
	if runtime or cut==0: return true
	if cut==1: return not plan.outside(o)
	if cut==2: return plan.outside(o) or o.k=="exit"
	return o.level==active or (o.k in P.LINKS and o.to==active)

func build(layout,game:bool,mode:int,current:int,explode:bool,plan_only:=false):
	for n in get_children(): n.free()
	geometry=layout
	plan=layout.plan
	runtime=game
	if runtime and palette.is_empty():
		palette=load("res://station/palette.gd").new().materials(GradientTexture2D.new())
		gate_kit=load("res://station/hall_items.gd").new()
		train_factory=load("res://station/train.gd")
	cut=mode
	active=current
	spread=0. if game or not explode or mode>1 else (90. if mode==0 else 40.)
	level_offsets=[]
	var heights=[]
	for lv in plan.data.levels: heights.append(lv.y)
	heights.sort()
	for lv in plan.data.levels: level_offsets.append(spread*heights.find(lv.y))
	batches={}
	sources={}
	visible_ids={}
	signs=[]
	for o in plan.data.items:
		if allowed(o): visible_ids[o.id]=true
	if plan_only: return
	for r in layout.decks:
		if allowed(r.o): _deck(r)
	for r in layout.walls:
		if not allowed(r.o): continue
		var y=base(r.o)
		if runtime:
			_box(r.c,r.d,y+(r.h-r.y)*.5,r.w,r.h-r.y,r.l,"424953" if r.street else "dfd6c8",4 if r.street else 5)
		else:
			var w=.45 if r.street else .22
			var h=1.22 if r.street else .93
			_box(r.c,r.d,y+h*.5,w,h,r.l,"977f61" if r.street else "517694")
			_box(r.c,r.d,y+h,w*1.12,.09,r.l,"f6ead6" if r.street else "e2f4fc")
	for r in layout.links:
		if allowed(r.o): _link(r)
	for r in layout.solids:
		if not allowed(r.o) or r.has("street"): continue
		var o=r.o
		var y=base(o)
		var h=o.h
		var c=r.c
		if r.has("transfer_end"):
			_transfer_wall(r,y)
		elif r.has("transfer_rail"):
			_box(c,r.d,y+1.19,r.w,.22,r.l,"526271")
			_box(c-r.d*.065,r.d,y+1.19,r.w,.105,.015,"ed774d")
			_box(c,r.d,y+.5,r.w,.12,r.l,"667682")
		elif runtime and o.k=="wall" and plan.outside(o):
			_box(c,r.d,y+h*.5,r.w,h,r.l,"424953",4)
		elif o.k=="gate":
			if o.get("transfer_end",false):
				# Closed readers have a red stop bar instead of the standard green arrows.
				_box(c,r.d,y+h*.5,r.w,h,r.l,"8594a1")
				_box(c,r.d,y+h,r.w+.014,.045,r.l,"d9e4e8")
				var front=c-r.d*r.l*.5
				_box(front,r.d,y+h*.77,r.w*.87,.23,.04,"202e39")
				_box(front-r.d*.024,r.d,y+h*.77,r.w*.64,.055,.014,"ff4c38")
				continue
			if runtime and absf(r.l-1.755)<.001 and absf(h-1.04)<.001:
				var part=Node3D.new()
				add_child(part)
				part.position=world(r.c,y)
				part.rotation.y=deg_to_rad(o.a)
				gate_kit.gate(part,palette,0,geometry.parts[o.id].lanes+1)
				continue
			_box(c,r.d,y+h*.5,r.w,h,r.l,"6a8295")
			_box(c,r.d,y+h,r.w+.014,.045,r.l,"d9e4e8")
			_box(c-r.d*r.l*.3,r.d,y+h+.035,.22,.03,.29,"0b9992")
		elif o.k=="train":
			_box(c,r.d,y+h*.5,r.w,h,r.l,"e2ebf0")
			_box(c,r.d,y+1.59,r.w+.02,.77,r.l,"345469")
			_box(c,r.d,y+.86,r.w+.03,.21,r.l,"f1ad2c")
			if runtime and r.l>1:
				var inside=r.u*signf((P.center(o)-c).dot(r.u))
				_box(c+inside*.32,r.d,y+.23,.54,.46,r.l*.91,"457ca8")
		else:
			if runtime and o.k=="pillar" and not plan.outside(o) and is_equal_approx(h,P.TYPES.pillar[3]):
				for floor in geometry.cell(c)[0]:
					if absf(floor.y-y)<.035 and L.contains(floor,c):
						h=L.ceiling_height(floor.o)
						break
			_box(c,r.d,y+h*.5,r.w,h,r.l,"54809a" if o.k=="pillar" else "5a6c7c")
			_box(c,r.d,y+h-.02,r.w+.01,.045,r.l+.01,"d5e1ec")
			if o.k=="pillar":
				_box(c,r.d,y+.14,r.w+.025,.28,r.l+.025,"3a5369")
				_box(c,r.d,y+h*.7,r.w+.015,.155,r.l+.015,"cbe1ea")
	if runtime:
		signs=preload("res://editor/wayfinding.gd").new().generate(layout)
		preload("res://editor/exit_signs.gd").new().build(self,signs)
	_finish()

func _transfer_wall(r,y):
	_box(r.c,r.d,y+L.HALL_HEIGHT*.5,r.w,L.HALL_HEIGHT,r.l,"516170")
	_box(r.c-r.d*.1,r.d,y+1.2,r.w,.14,.035,"e57d55")
	_box(r.c-r.d*.1,r.d,y+2.45,r.w,.7,.035,"253a49")
	if runtime:
		_transfer_text(r,y+2.45,0.,r.o.n.left(16)+"   |   통행 종료",minf(.006,r.w/1050.))
		var n=maxi(1,floori(r.w/2.))
		for i in n:
			_transfer_text(r,y+1.65,r.w*((i+.5)/n-.5),"통행 종료",minf(.0036,r.w/310.))

func _transfer_text(r,y:float,offset:float,title:String,pixel:float):
	var sign_text=Label3D.new()
	sign_text.font=preload("res://editor/style.gd").font(true)
	sign_text.font_size=56
	sign_text.pixel_size=pixel
	sign_text.text=title
	sign_text.position=world(r.c-r.d*.13+r.u*offset,y)
	sign_text.rotation.y=deg_to_rad(r.o.a)+PI
	add_child(sign_text)

func _material(key:int):
	if not materials.has(key):
		var m=ShaderMaterial.new()
		m.shader=SHADE
		m.set_shader_parameter("instanced",key>=0)
		var f=-key-1 if key<0 else key
		m.set_shader_parameter("finish",f)
		if f in [1,2,3]:
			var file=["","pavement_02","terrazzo_tiles","asphalt_02"][f]
			m.set_shader_parameter("paving",load("res://surfaces/"+file+"_Diffuse.jpg"))
		materials[key]=m
	return materials[key]

func _finish():
	for k in sources:
		var mi=MeshInstance3D.new()
		mi.mesh=sources[k].commit()
		mi.material_override=_material(k)
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	for k in batches:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=BoxMesh.new()
		mm.instance_count=batches[k].size()
		for i in mm.instance_count:
			var data=batches[k][i]
			mm.set_instance_transform(i,data[0])
			mm.set_instance_custom_data(i,data[1])
		var mi=MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.material_override=_material(k)
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	batches.clear()
	sources.clear()

static func world(p:Vector2,y:float)->Vector3:
	return Vector3(p.x,y,p.y)

func _box(c:Vector2,d:Vector2,y:float,w:float,h:float,l:float,color:String,key:=0,tilt:=0.):
	if minf(w,minf(h,l))<=.0001: return
	var b=Basis(Vector3(d.y,0,-d.x),Vector3.UP,world(d,0.))
	if tilt: b=b*Basis(Vector3.RIGHT,-tilt)
	var tr=Transform3D(b.scaled_local(Vector3(w,h,l)),world(c,y))
	if not batches.has(key): batches[key]=[]
	batches[key].append([tr,Color(color)])

func _poly(poly,y:float,color:String,key:int):
	if not sources.has(key):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sources[key]=st
	var tool=sources[key]
	tool.set_normal(Vector3.UP)
	tool.set_color(Color(color))
	for i in range(2,poly.size()):
		for j in [0,i-1,i]: tool.add_vertex(world(poly[j],y))

func _slab_side(a:Vector2,b:Vector2,y:float,depth:float,color:String):
	# The cut polygons already cover the entire walking surface. A narrow box
	# here would compete with the floor at every cut, even inside a single slab.
	var delta=b-a
	if delta.length_squared()<.000001: return
	var tool:SurfaceTool=sources[-1]
	tool.set_normal(Vector3(delta.y,0.,-delta.x).normalized())
	tool.set_color(Color(color))
	var top_a=world(a,y)
	var top_b=world(b,y)
	var drop=Vector3.DOWN*depth
	for v in [top_a,top_b,top_b+drop,top_a,top_b+drop,top_a+drop]:
		tool.add_vertex(v)

func _deck(r):
	var o=r.o
	var y=base(o)
	var color=PALETTE[o.k]
	var lid=y+L.ceiling_height(o)
	if runtime and not plan.outside(o):
		var ceiling=[L.rect(r.c,r.u,r.d,r.w,r.l)]
		for flight in geometry.links:
			if absf(flight.y-r.y)<.035 and L.bounds(r).intersects(L.bounds(flight)): ceiling=L.subtract(ceiling,flight)
		for piece in ceiling: _poly(piece,lid,CEILING,-1)
	if runtime and o.k=="train" and L.standard_train(o):
		var car=Node3D.new()
		add_child(car)
		car.position=world(r.c,y)
		car.rotation.y=deg_to_rad(o.a)
		var builder=train_factory.new(car,palette)
		if not builder.shapes.has("face"):
			builder.shapes.face=QuadMesh.new()
			builder.shapes.face.size=Vector2.ONE
		builder.build()
		for sign_side in [-1,1]:
			_box(r.c+r.u*sign_side*1.685,r.d,y-.03,.275,.054,r.l,"495964")
		return
	var depth=L.SLAB if runtime else 1.5
	for poly in r.polys:
		var mat=-1
		if runtime: mat={"road":-4,"walk":-2}.get(o.k,-3)
		_poly(poly,y,color,mat)
		_poly(poly,y-depth,"8797a4" if not plan.outside(o) else "b4a48b",-1)
		for i in poly.size():
			var a=poly[i]
			var b=poly[(i+1)%poly.size()]
			if a.distance_to(b)<.001: continue
			var edge="62839c" if not plan.outside(o) else "a48d72"
			if runtime:
				_slab_side(a,b,y,depth,edge)
			else:
				_box((a+b)*.5,a.direction_to(b),y-depth*.5,.022,depth,a.distance_to(b),edge)
	if o.k=="platform":
		for side in [-1,1]:
			_box(r.c+r.u*side*(r.w*.5-.42),r.d,y+.012,.29,.02,r.l,"f5c14e")
			_box(r.c+r.u*side*(r.w*.5-.13),r.d,y+.014,.17,.02,r.l,"eef5f4")
			for j in mini(100,roundi(r.l/4.95)):
				var point=r.c+r.u*side*(r.w*.5-.79)+r.d*(2.475+4.95*j-r.l*.5)
				_box(point,r.d,y+.015,.38,.025,1.32,"407a9d")
	if o.k=="road":
		_box(r.c,r.d,y+.016,.21,.018,r.l,"f8dc86")
		var n=clampi(roundi(r.w/3.5),2,12)
		for i in range(1,n):
			if absf(float(i)/n-.5)<.05: continue
			for j in range(0,int(r.l),7):
				_box(r.c+r.u*r.w*(float(i)/n-.5)+r.d*(j-r.l*.5+1.4),r.d,y+.018,.115,.024,minf(2.8,r.l-j),"f4eee3")
		for side in [-1,1]:
			_box(r.c+r.u*side*(r.w*.5-.18),r.d,y+.018,.21,.022,r.l,"fff3d8")
	if o.k=="train":
		var cars=clampi(roundi(r.l/19.8),1,28)
		var length=r.l/cars
		for j in cars:
			var c=r.c+r.d*((j+.5)*length-r.l*.5)
			_box(c,r.d,y+o.h,r.w,.15,length-.14,"467498")
			_box(c,r.d,y+o.h+.19,r.w*.67,.29,length*.70,"d2e3ed")
			for s in [-1,1]:
				_box(c+r.d*s*length*.33,r.d,y+o.h+.36,r.w*.42,.16,length*.16,"859dad")
				if runtime: _box(c+r.u*s*r.w*.29,r.d,y+o.h-.09,.16,.04,length-.26,"fffef2")
	if runtime and not plan.outside(o) and not r.has("joint") and o.k in ["platform","hall","passage"]:
		for i in range(1,int(r.l),5):
			var c=r.c+r.d*(i-r.l*.5)
			var valid=true
			for link in geometry.links:
				if minf(absf(r.y-link.h),absf(r.y-link.y))<.035 and L.contains(link,c,1.75): valid=false
			if not valid: continue
			if o.k=="platform" and r.w>3.:
				for side in [-1,1]:
					var mid=c+r.u*side*r.w*.28+r.d
					if absf((mid-r.c).dot(r.d))+1.95>r.l*.5: continue
					_box(mid,r.d,lid-.045,.24,.09,3.90,"707883")
					_box(mid,r.d,lid-.11,.18,.043,3.82,"ffffff",6)
			else:
				_box(c,r.d,lid-.045,minf(r.w*.64,3.3),.072,.36,"c8cfd1")
				_box(c,r.d,lid-.097,minf(r.w*.6,3.),.041,.29,"ffffff",6)

func _link(r):
	var o=r.o
	var y=base(o)
	var rise=r.h-r.y
	var gap=lift(o.to)-lift(o.level)
	if cut==2 and o.k=="exit": gap=0.
	var a=r.c-r.d*(r.l*.5)
	var b=r.c+r.d*(r.l*.5)
	var mech=o.k=="escalator"
	var outside=o.k=="exit"
	var color="218e90" if mech else ("e6a326" if outside else "4a769d")
	var count=clampi(roundi(absf(rise)/.165),4,75)
	var bands=[[0.,r.w]]
	if o.get("mixed",false) and r.w>2.5: bands=[[-r.w*.25-.35,r.w*.5-.7],[r.w*.25-.35,r.w*.5+.7]]
	for band in bands:
		var offset=band[0]
		for j in count:
			var t=(j+.5)/count
			var level=L.profile(r,t,offset)+lift(o.level)
			var pos=a+r.d*(t*r.l)+r.u*offset
			_box(pos,r.d,level-.128,band[1],.25,r.l/count+.005,"608892" if mech or offset<0 else "b2bec7")
			var stripe="dce8ea" if j%4 else "f0bf5b"
			if runtime:
				# Wrap the tread marking over its front edge. From below, a
				# top-only stripe disappears behind the riser at eye height.
				var tread=r.l/count
				var nose=minf(.058,tread*.30)
				var front=pos-r.d*(tread*.5+.008-nose*.5)
				_box(front,r.d,level-.0195,band[1]-.012,.042,nose,stripe)
			else:
				_box(pos-r.d*r.l/count*.42,r.d,level-.01,band[1],.023,minf(.047,r.l/count*.29),stripe)
	var rails=[-r.w*.5+.09,r.w*.5-.09]
	if mech and r.w>2.5: rails.append(0.)
	if bands.size()>1: rails.append(-.7)
	for edge in rails:
		var u=r.u*edge
		var ratios=[0.,.11,.89,1.] if mech or (bands.size()>1 and edge<-.7) else ([0.,.03,.45,.55,.97,1.] if r.l>4 else [0.,1.])
		for i in range(1,ratios.size()):
			var t=(ratios[i]+ratios[i-1])*.5
			var low=L.profile(r,ratios[i-1],edge)+lift(o.level)
			var high_y=L.profile(r,ratios[i],edge)+lift(o.level)
			var dist=(ratios[i]-ratios[i-1])*r.l
			var angle=atan2(high_y-low,dist)
			var len=Vector2(dist,high_y-low).length()
			var mid=a+r.d*r.l*t+u
			_box(mid,r.d,(high_y+low)*.5+.42,.17,1.18,len+.06,"7397a6" if mech else "8fa8bb",0,angle)
			_box(mid,r.d,(high_y+low)*.5+1.04,.20,.094,len+.08,color,0,angle)
		if absf(edge)>r.w*.38:
			if runtime:
				_box(r.c+u,r.d,y+(rise+1.05)*.5,.145,absf(rise)+1.04,r.l,"8299a6")
				_box(r.c+u,r.d,y+rise+1.05,.20,.12,r.l,color)
			elif gap>0 and cut==0:
				_box(r.c+u,r.d,y+rise+gap+.25,.18,.5,r.l,color)
			elif cut in [2,3] and active==o.to and o.level!=o.to:
				_box(r.c+u,r.d,y+(rise+1.05)*.5,.145,absf(rise)+1.04,r.l,"8299a6")
	if runtime and rise>2.8:
		_box(a,r.d,y+rise-.18,r.w,.59,.15,"647b8d")
		_box(a,r.d,y+rise+.46,r.w,1.,.15,"8398a3")
		_box(a,r.d,y+rise+1.05,r.w,.18,.22,color)
		_box(b,r.d,y+rise*.5-.20,r.w,maxf(.2,rise-.48),.15,"7f98ac")
	elif runtime and not outside and rise>0. and o.level==o.to and r.bottom and r.upper:
		# A short rise inside the concourse needs a lid over the steps, too.
		var top=y+rise+L.HALL_HEIGHT
		_box(r.c,r.d,top+.025,r.w,.05,r.l,CEILING,6)
		_box(a,r.d,top-rise*.5,r.w,rise,.05,"d8dee4")
		for sign_ in [-1.,1.]:
			var height=L.HALL_HEIGHT-1.05
			_box(r.c+r.u*sign_*(r.w*.5-.09),r.d,top-height*.5,.145,height,r.l,"d8dee4")
	if gap>0 and (cut==0 or not outside):
		# Do not stretch walkable steps in the exploded illustration.
		_box(b,r.d,y+rise+gap+.05,r.w,.1,.62,color)
	if outside:
		var pos=b-r.d*.35
		for side in [-1,1]:
			_box(pos+r.u*side*(r.w*.5-.095),r.d,y+rise+1.48,.165,3.03,.21,"385063")
		_box(pos,r.d,y+rise+3.09,r.w+.2,.44,.36,"253c50")
		_box(pos,r.d,y+rise+3.35,r.w+.26,.105,.4,"ffc136")
		if runtime:
			var sign_label=Label3D.new()
			sign_label.text="%s    %s"%[o.n,"EXIT"]
			sign_label.font_size=64
			sign_label.pixel_size=minf(.005,r.w*.78/maxi(1,sign_label.text.length()*55))
			sign_label.modulate=Color("ffdc67")
			sign_label.outline_size=0
			sign_label.position=world(pos+r.d*.2,y+rise+3.08)
			sign_label.rotation.y=deg_to_rad(o.a)
			add_child(sign_label)
			var reverse=sign_label.duplicate()
			reverse.position=world(pos-r.d*.2,y+rise+3.08)
			reverse.rotation.y+=PI
			add_child(reverse)
