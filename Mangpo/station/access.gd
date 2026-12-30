extends RefCounted
## Local +Z is west, +X south. Street mouths are the reference points, not the
## underground ends. The rectilinear connecting passages are a design estimate.
const EXITS={
	1:Vector3(30.9,5.4,-97.),
	2:Vector3(17.9,5.4,43.4),
	3:Vector3(30.9,5.4,91.3),
	4:Vector3(-32.6,6.6,94.5),
	5:Vector3(-43.3,6.6,55.9),
	6:Vector3(-42.7,6.6,29.2),
	7:Vector3(-30.2,6.6,-2.7),
	8:Vector3(-28.4,5.4,-141.8)
}
# Each entry covers a floor/ceiling patch, in x1,x2,z1,z2 order.
const BASE=[
	[-12.94,-8.14,-41.6,-35.4],[-30.8,-8.14,-46.4,-41.6],[-30.8,-26.,-141.8,-46.4],
	[25.06,29.86,-41.6,-35.4],[25.06,33.3,-46.4,-41.6],[28.5,33.3,-97.,-46.4],
	[13.1,17.9,35.4,45.8],[29.86,33.3,29.7,35.4],[28.5,33.3,35.4,91.3]
]
const UPPER=[
	[-32.6,11.16,50.,55.],[-32.6,-27.8,-2.7,50.],
	[-42.7,-32.6,26.8,31.6],[-43.3,-32.6,53.5,58.3],
	[-32.6,-27.8,55.,58.3],[-35.,-30.2,58.3,94.5]
]
# Perimeter runs x1,z1,x2,z2. The openings coincide with EXITS.
const WALLS=[
	[-12.94,-35.4,-12.94,-41.6],[-8.14,-35.4,-8.14,-46.4],[-12.94,-41.6,-30.8,-41.6],
	[-30.8,-41.6,-30.8,-141.8],[-26.,-141.8,-26.,-46.4],[-26.,-46.4,-8.14,-46.4],
	[25.06,-35.4,25.06,-46.4],[29.86,-35.4,29.86,-41.6],[29.86,-41.6,33.3,-41.6],
	[25.06,-46.4,28.5,-46.4],[28.5,-46.4,28.5,-97.],[33.3,-41.6,33.3,-97.],
	[13.1,35.4,13.1,45.8],[13.1,45.8,17.9,45.8],[17.9,35.4,17.9,41.],
	[29.86,29.7,33.3,29.7],[33.3,29.7,33.3,91.3],[28.5,35.4,28.5,91.3]
]
const PASSAGE=[
	[11.16,50.,11.16,55.],[11.16,55.,-27.8,55.],[-27.8,50.,5.76,50.],
	[-27.8,-2.7,-27.8,50.],[-32.6,-2.7,-32.6,26.8],[-32.6,31.6,-32.6,53.5],
	[-42.7,26.8,-32.6,26.8],[-42.7,31.6,-32.6,31.6],[-43.3,53.5,-32.6,53.5],
	[-43.3,58.3,-35.,58.3],[-27.8,55.,-27.8,58.3],[-27.8,58.3,-30.2,58.3],
	[-35.,58.3,-35.,94.5],[-30.2,58.3,-30.2,94.5]
]
static func forward(id:int)->Vector3:
	if id==2: return Vector3.RIGHT
	if id in [5,6]: return Vector3.LEFT
	return Vector3.BACK if id in [3,4] else Vector3.FORWARD
static func yaw(id:int)->float:
	var d=forward(id)
	return atan2(d.x,d.z)
static func local(id:int,p:Vector3)->Vector3:
	return Basis(Vector3.UP,-yaw(id))*(p-EXITS[id])

static func patch_height(p:Vector2)->float:
	for r in BASE:
		if p.x>=r[0] and p.x<=r[1] and p.y>=r[2] and p.y<=r[3]:return 5.4
	for r in UPPER:
		if p.x>=r[0] and p.x<=r[1] and p.y>=r[2] and p.y<=r[3]:return 6.6
	return INF

static func build(hall):
	for upper in [false,true]:
		var h:=1.2 if upper else 0.
		for patch in (UPPER if upper else BASE):
			hall.floor_patch(patch[0],patch[1],patch[2],patch[3],h)
			hall.lid(patch[0],patch[1],patch[2],patch[3],h)
		for line in (PASSAGE if upper else WALLS):
			var x=line[0]
			var z=line[1]
			var dx=line[2]-x
			var dz=line[3]-z
			hall.wall(x,z,line[2],line[3],h,"paint" if upper else "blue")
			var length=absf(dx)+absf(dz)
			hall.solid(x+dx*.5,z+dz*.5,absf(dx)+.12,absf(dz)+.12)
			if length>14.:
				var axis=Vector3(dx,0,dz).normalized()
				for k in range(5,int(length-2.),8):
					var p=Vector3(x,h+1.46,z)+axis*k
					var along=absf(axis.z)>.9
					var side=Vector3.RIGHT if along else Vector3.BACK
					var yaw=PI/2 if along else 0.
					var base=Vector2(p.x,p.z)
					if patch_height(base+Vector2(side.x,side.z))==INF: side=-side; yaw+=PI
					hall.box(p+side*.076,Vector3(1.23,1.66,.043),"steel",Basis(Vector3.UP,yaw))
					hall.face(p+side*.101,Vector2(1.17,1.59),hall.m.public_info[posmod(k/8+(2 if along else 0),4)],yaw)
			hall.flush()
	for id in EXITS:
		var d=forward(id)
		var target:Vector3=EXITS[id]-d*1.44-Vector3.UP*5.4
		for i in (0 if id==5 else 8): hall.tactile(target+d*(.30*i-.84),i==0 or i==7,d.x!=0.)
		var yaw=yaw(id)+PI
		var board=target+Vector3.UP*2.776
		hall.box(board,Vector3(1.36,.395,.086),"dark",Basis(Vector3.UP,yaw))
		hall.face(board-d*.045,Vector2(1.34,.37),hall.m["to_exit"+str(id)],yaw)
		hall.face(board+d*.045,Vector2(1.34,.37),hall.m.turn_hall if id==5 else hall.m.to_hall,yaw+PI)
		hall.ceiling_box(board,Vector3(1.36,.395,.086),Basis(Vector3.UP,yaw))
		for s in [-1,1]:
			var stem=board+Vector3.UP.cross(d)*s*.51
			hall.bar(stem+Vector3.UP*.19,stem+Vector3.UP*.62,.012,"steel")
	hall.flush()
