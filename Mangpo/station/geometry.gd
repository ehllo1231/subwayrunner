extends RefCounted
## Reuse meshes and batch repeated fittings by material within each architectural bay.
var root:Node3D
var m:Dictionary
var buckets:Dictionary={}
var default_layer=1
var overhead:Array[AABB]=[]

func ceiling_box(center:Vector3,size:Vector3,rot:=Basis.IDENTITY):
	overhead.append(root.global_transform * Transform3D(rot,center) * AABB(-size*.5,size))

static var shapes:Dictionary={}

func _init(owner:Node3D,materials:Dictionary):
	root=owner
	m=materials

func pivot(at:Vector3,yaw:=.0):
	var item=Node3D.new()
	root.add_child(item)
	item.position=at
	item.rotation.y=yaw
	return item

func put(mesh:Mesh,mat,at:Vector3,basis:=Basis.IDENTITY,layer:=1):
	if layer==1: layer=default_layer
	var material:Material=m[mat] if mat is String else mat
	var chunk=0
	if mesh is CylinderMesh and mesh.radial_segments<=12:
		chunk=floori(at.x/14.)*1000+floori(at.z/14.)
	var key=Vector4i(mesh.get_instance_id(),material.get_instance_id(),layer,chunk)
	if not buckets.has(key): buckets[key]=[mesh,material,layer,[]]
	buckets[key][3].append(Transform3D(basis,at))

func flush():
	for batch in buckets.values():
		var n:GeometryInstance3D
		if batch[3].size()==1:
			n=MeshInstance3D.new()
			n.mesh=batch[0]
			n.transform=batch[3][0]
		else:
			n=MultiMeshInstance3D.new()
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=batch[0]
			mm.instance_count=batch[3].size()
			for i in mm.instance_count: mm.set_instance_transform(i,batch[3][i])
			n.multimesh=mm
		n.material_override=batch[1]
		n.layers=batch[2]
		if batch[0] is CylinderMesh and batch[0].radial_segments<=12 and batch[3].size()>160:
			n.layers=64
			n.visibility_range_end=28.0
			n.visibility_range_end_margin=2.0
		root.add_child(n)
	buckets.clear()

func box(at:Vector3,size:Vector3,mat,rot:=Basis.IDENTITY,layer:=1):
	if not shapes.has("box"): shapes.box=BoxMesh.new()
	put(shapes.box,mat,at,rot*Basis.from_scale(size),layer)

func cyl(at:Vector3,r:float,h:float,mat,count:=32,rot:=Basis.IDENTITY,top:=1.0):
	var key=Vector2(count,top)
	if not shapes.has(key):
		var mesh=CylinderMesh.new()
		mesh.radial_segments=count
		mesh.rings=0
		mesh.top_radius=top
		mesh.bottom_radius=1.
		mesh.height=1.
		shapes[key]=mesh
	put(shapes[key],mat,at,rot*Basis.from_scale(Vector3(r,h,r)))

func bar(a:Vector3,b:Vector3,r:float,mat,sides:=16):
	cyl((a+b)*.5,r,a.distance_to(b),mat,sides,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func face(at:Vector3,size:Vector2,mat,yaw:=.0):
	if not shapes.has("face"):
		var mesh=QuadMesh.new()
		mesh.size=Vector2.ONE
		shapes.face=mesh
	put(shapes.face,mat,at,Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3(size.x,size.y,1.)))

func arc(at:Vector3,r:float,width:float,h:float,angle:float,mat):
	var key=Vector3(r,width,h)
	if not shapes.has(key):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 48:
			for offset in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var u=(i+offset.x)/48.
				var theta=(u-.5)*width/r
				var norm=Vector3(sin(theta),0,cos(theta))
				st.set_normal(norm)
				st.set_uv(Vector2(u,offset.y))
				st.add_vertex(norm*r+Vector3.UP*(.5-offset.y)*h)
		st.index()
		shapes[key]=st.commit()
	put(shapes[key],mat,at,Basis(Vector3.UP,angle))

func plate(at:Vector3,side:int):
	if not shapes.has("triangle"):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in [Vector3(-.09,0,-.133),Vector3(.09,0,0),Vector3(-.09,0,.133)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
		shapes.triangle=st.commit()
	put(shapes.triangle,"dark",at,Basis(Vector3.UP,PI if side<0 else 0.))

func tactile(at:Vector3,point:=true,along_x:=false):
	box(at+Vector3.UP*.002,Vector3(.298,.005,.298),"yellow")
	if point:
		for i in 6:
			for j in 6:
				cyl(at+Vector3((i-2.5)*.049,.007,(j-2.5)*.049),.014,.006,"yellow",12,Basis.IDENTITY,.79)
	else:
		for i in 4:
			var d=(i-1.5)*.071
			box(at+Vector3(0 if along_x else d,.007,d if along_x else 0),Vector3(.262 if along_x else .032,.006,.032 if along_x else .262),"yellow")

# Broad ceiling fixtures light the path below without shining back onto their own panels.
func ceiling_light(at:Vector3,r:float,power:float,color:=Color("fffbf5")):
	var lamp=SpotLight3D.new()
	lamp.rotation.x=-PI/2
	lamp.spot_range=r
	lamp.spot_angle=81.
	lamp.spot_attenuation=1.22
	lamp.spot_angle_attenuation=.61
	lamp.light_color=color
	lamp.light_energy=power
	lamp.light_specular=.0
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=23.
	lamp.distance_fade_length=10.
	lamp.position=at
	root.add_child(lamp)

func light(at:Vector3,r:float,power:float,shade:=false,color:=Color("fffaf5")):
	var bulb=OmniLight3D.new()
	bulb.omni_range=r
	bulb.omni_attenuation=1.22
	bulb.light_color=color
	bulb.light_energy=power
	bulb.light_specular=.0
	bulb.shadow_enabled=shade
	bulb.shadow_blur=2.5
	bulb.shadow_bias=.025
	bulb.light_size=.24
	bulb.distance_fade_enabled=true
	bulb.distance_fade_begin=23.
	bulb.distance_fade_length=10.
	root.add_child(bulb)
	bulb.position=at
	return bulb

