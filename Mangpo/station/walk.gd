extends RefCounted
## Ground reference with a 22 cm body radius and a fixed eye offset.
## Vertical motion and view effects are handled separately in locomotion.gd.
## Stair surfaces use the same profiles as the architectural generators.
const Core = preload("res://station/core.gd")
const Entrance = preload("res://station/entrance.gd")
const Access=preload("res://station/access.gd")
const EXITS=Access.EXITS
const EYE := 1.62
const RADIUS := .22
const B1 := 5.4
const STREET := 10.8
const SPINE := 8.46
const SUBSTEP := .065
const MARGIN := .065
var _hall: Array[Rect2]=[]
var _street: Array[Rect2]=[]
var sidewalks:Array[Rect2]=[]
func add_pavement(area:Rect2):
	sidewalks.append(area)
static func forward(id:int)->Vector3:
	return Access.forward(id)
static func right_of(id:int)->Vector3:
	return Vector3.UP.cross(forward(id))

static func inside_train(x:float,z:float)->bool:
	if absf(z)>57.45 or x>7.19: return false
	var door=absf(fposmod(z,4.95)-2.475)
	if x<4.16: return door<.69
	if x<4.91: return door<.369
	var offset=absf(x-6.02)
	var end=absf(fposmod(z,19.8)-9.9)
	if end>9.35: return offset<.181
	if door>.58: return offset<=.641
	return offset<1.168

var overhead:Array[AABB]=[]

func jump_room(eye:Vector3) -> float:
	# Ease into a lower jump envelope just before reaching a hanging sign.
	var allowed:=INF
	if eye.y<2. and eye.x>3.15 and eye.x<8.2:
		var door:=absf(fposmod(eye.z,4.95)-2.475)
		allowed=minf(allowed,.171+1.4*smoothstep(0.,.93,maxf(4.33-eye.x,eye.x-4.92)))
		if eye.x>4.35:
			allowed=minf(allowed,.395)
			if door<.46 or absf(eye.x-6.02)>.298 or absf(fposmod(eye.z,19.8)-9.9)>9.13:
				allowed=minf(allowed,.135)
	for box:AABB in overhead:
		var gap:=box.position.y-eye.y-.145
		if gap<0. or gap>2.5: continue
		var dx:=maxf(box.position.x-eye.x,eye.x-box.end.x)
		var dz:=maxf(box.position.z-eye.z,eye.z-box.end.z)
		var d:=maxf(dx,dz)
		if d<1.4: allowed=minf(allowed,maxf(.50,gap)+1.2*smoothstep(.18,1.4,d))
	return allowed

func _init(keep_out:Array):
	for bounds:Rect2 in keep_out:
		_hall.append(bounds.grow(RADIUS))
	# The two shafts, hose cabinets and underpass guard rails are built by
	# different scene modules. All of them intrude into the walkable hall.
	for cx in [0.,16.92]:
		_hall.append(Rect2(cx-1.25,32.9,2.5,2.5).grow(RADIUS))
		for z in [-19.5,19.5]:
			var x=-4.97 if cx==0 else 21.89
			_hall.append(Rect2(x-.07,z-.42,.14,.84).grow(RADIUS))
	_hall.append(Rect2(8.93,37.,.06,2.4).grow(RADIUS))
	# Match hall.gd's jambs and the 71 mm stiles on the two glass leaves.
	var opening=2.61-.62-.61-.071*.5
	_hall.append(Rect2(SPINE-.19,42.94,.38,.17).grow(RADIUS))
	for left in [SPINE-2.67,SPINE+opening]:
		_hall.append(Rect2(left,42.94,2.67-opening,.12).grow(RADIUS))
	for id in EXITS:
		var origin:Vector3=EXITS[id]
		var point=origin+forward(id)*12.7+right_of(id)*2.25
		var pole=Vector2(point.x,point.z)
		add_street_obstacle(Rect2(pole-Vector2(.19,.19),Vector2(.38,.38)))

func add_street_obstacle(bounds:Rect2):
	_street.append(bounds.grow(RADIUS))

func _platform(dx:float,z:float) -> bool:
	var x=absf(dx)
	var a=absf(z)
	if x>3.94 or a>58.91:
		return false
	for center in [0.,8.79,29.7,39.6,49.5]:
		if Vector2(dx,a-center).length_squared()<.886*.886:
			return false
	# Real widths of the bench and free-standing information board.
	if x<.48 and absf(z-3.73)<1.426:
		return false
	if x<.304 and absf(z+3.75)<1.38:
		return false
	for center in [34.2,44.1,54.]:
		if x<.48 and absf(a-center)<1.43 and (z<0 or center>35.):
			return false
	if x<1.47 and z>32.68 and z<35.62:
		return false
	if absf(x-.925)<.505 and absf(z+8.79)<.643:
		return false
	if x<.57 and absf(a-1.236)<.76:
		return false
	if x<.485 and absf(z-5.54)<.47:
		return false
	return true

func _concourse(p:Vector2) -> bool:
	# Counterpart of the floor patches in hall.gd, inset only on exposed edges.
	var x=p.x
	var z=p.y
	var a=absf(z)
	if x< -12.65 or (x>29.57 and (z<29.985 or z>35.115)):
		return false
	if a<29.985:
		if a<=2.715:
			if x>21.74:
				return false
		elif x< -7.86 or x>21.74:
			return false
	elif a>35.115:
		if z<0.:
			if minf(absf(x+10.54),absf(x-27.46))>2.09:return false
		elif absf(x-SPINE)>2.31 and absf(x-15.5)>2.08 and absf(x-30.9)>2.09:
			return false
	for area in _hall:
		if area.has_point(p):
			return false
	return true

func _pavement(p:Vector2) -> bool:
	var found=false
	for zone in sidewalks:
		if zone.has_point(p):
			found=true
			break
	if not found: return false
	for area in _street:
		if area.has_point(p):
			return false
	return true

func _floor(p:Vector2, near_y:float) -> float:
	var dx=p.x-(0. if p.x<SPINE else 16.92)
	var side=absf(dx)
	var core_z=absf(p.y)-12.75
	# The even landing at each end is extended by the body radius. This prevents
	# jumping into either flight through a side wall, including at equal heights.
	if near_y<1. and p.x>3.94 and p.x<SPINE:
		return 0. if inside_train(p.x,p.y) else INF
	if near_y<8.7 and side<1.75+RADIUS and core_z> -RADIUS and core_z<12.+RADIUS:
		if p.y>0:
			if side<.352 or side>1.244:
				return INF
			return Core.floor_y("escalator",core_z)
		if side>1.268:
			return INF
		return Core.floor_y("stairs",core_z)
	if near_y<B1*.5:
		return 0. if _platform(dx,p.y) else INF
	# These corridors share a plan projection with the pavement. They can be
	# entered from the adjoining corridor or pavement only through the open end.
	for id in EXITS:
		var origin:Vector3=EXITS[id]
		var rel:=Access.local(id,Vector3(p.x,0,p.y))
		var local_x=rel.x
		if absf(local_x)>2.4+RADIUS: continue
		var local_z=rel.z
		# The corridor ends at a wall with a 6 cm projecting base trim.
		var rear_margin=RADIUS if near_y>8.7 else RADIUS+.07
		if local_z< -rear_margin or local_z>12.+RADIUS:
			continue
		if absf(local_x)>1.79:
			return INF
		if id==1 or id==8:
			if local_x<-.23 and (local_x> -1.035 or local_x< -1.725):
				return INF
		elif (id==4 and absf(local_x-.56)<.254) or (id==7 and local_x>1.5):
			return INF
		return origin.y+Entrance.floor_y(id,local_z,local_x)
	if near_y>8.7:
		return STREET if _pavement(p) else INF
	var link=Access.patch_height(p)
	if link!=INF:
		for area in _hall:
			if area.has_point(p): return INF
		return link
	if p.y>=-35.4 and p.y<=50. and _concourse(p):
		if p.x< -7.86 and absf(p.y)<29.985: return INF
		return B1+clampf((p.y-37.)*.5,0.,1.2)
	return INF

func move(from:Vector3,displacement:Vector3) -> Vector3:
	var p=Vector2(from.x,from.z)
	var step=Vector2(displacement.x,displacement.z)
	if step.is_zero_approx():
		return from
	var count=ceili(step.length()/SUBSTEP)
	step/=float(count)
	var ground=from.y-EYE
	# Preset cameras can be a little above or below normal eye level.
	var initial=_floor(p,ground)
	if absf(initial-ground)<.35:
		ground=initial
	for i in count:
		var dest=p+step
		var h=_floor(dest,ground)
		if absf(h-ground)<=MARGIN:
			ground=h
			p=dest
			continue
		# Retain the component along a blocking wall. Subdivision keeps thin
		# gate paddles solid even after a long frame or a large test move.
		var old=p
		for delta in [Vector2(step.x,0),Vector2(0,step.y)]:
			if delta.is_zero_approx():
				continue
			h=_floor(p+delta,ground)
			if absf(h-ground)<=MARGIN:
				p+=delta
				ground=h
		if old==p:
			break
	return Vector3(p.x,ground+EYE,p.y)

