"""Create the shared station prop kit with Blender 4.5.
Run from Mangpo with blender --background --python tools/fixtures.py.
All dimensions are authored in metres with Y up, positive Z toward the reader.
"""
from math import pi, sin, cos, radians
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix

out = Path(__file__).resolve().parents[1] / 'fixtures'
out.mkdir(exist_ok=True)
Y = Vector((0,1,0))
XZ = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
I = Matrix.Identity(4)
pivot = I

def move(p): return Matrix.Translation(p)

def part(b, mat, xform, bevel, seg):
    # Keep the main panel flats planar. Small fillets use connected smooth normals.
    if bevel:
        bmesh.ops.bevel(b, geom=[e for e in b.edges if e.calc_face_angle(0)>.50],
                        offset=bevel, segments=seg, affect='EDGES',clamp_overlap=True)
    b.transform(XZ @ pivot @ xform)
    b.normal_update()
    if mat not in labels: labels.append(mat)
    tag=labels.index(mat)
    for f in b.faces:
        f.material_index=tag
        f.smooth=True
    for e in b.edges: e.smooth=e.calc_face_angle(0)<.88
    temp=bpy.data.meshes.new('shell')
    b.to_mesh(temp)
    b.free()
    model.from_mesh(temp)
    bpy.data.meshes.remove(temp)

def block(mat,p,d,r=0,seg=3):
    b=bmesh.new()
    bmesh.ops.create_cube(b,size=1,matrix=Matrix.Diagonal(Vector((*d,1))))
    part(b,mat,move(p),r,seg)

def pin(mat,a,e,r,end=None,n=24,bevel=0):
    b=bmesh.new()
    v=Vector(e)-Vector(a)
    rot=Vector((0,0,1)).rotation_difference(v).to_matrix().to_4x4()
    bmesh.ops.create_cone(b,cap_ends=True,cap_tris=False,segments=n,
                         radius1=r,radius2=r if end is None else end, depth=v.length)
    part(b,mat,move((Vector(a)+Vector(e))*.5) @ rot,bevel,2)

def ring(mat,y,h,r,end=None,x=0,z=0,n=32,bevel=0):
    pin(mat,(x,y,z),(x,y+h,z),r,end,n,bevel)

def fastener(x,y,z):
    ring('steel',y,.002,.012,x=x,z=z,n=16)
    ring('aluminium',y+.002,.007,.0078,x=x,z=z,n=6)
    ring('dark',y+.009,.0006,.0032,x=x,z=z,n=6)

def bench():
    # Slab with glued lamellae, concealed supporting rail and brushed steel slab feet.
    block('wood',(0,.410,0),(.505,.074,2.40),.010,5)
    block('dark',(0,.354,0),(.103,.042,1.96),.005)
    for k in (-1,1):
        z=k*.873
        block('rubber',(0,.008,z),(.394,.014,.131),.005)
        block('steel',(0,.021,z),(.405,.014,.137),.004)
        block('steel',(0,.183,z),(.355,.317,.084),.010,4)
        block('aluminium',(0,.351,z),(.407,.033,.119),.004)
        block('rubber',(0,.370,z),(.403,.006,.121),.002)
        for d in (-1,1):
            for s in (-1,1): fastener(.148*d,.028,z+s*.055)
            pin('aluminium',(.177*d,.24,z),(.1795*d,.24,z),.012,n=20)
            pin('dark',(.1795*d,.24,z),(.180*d,.24,z),.004,n=6)
    # Countersunk seat discs.
    for z in (-.873,0,.873):
        ring('dark',.446,.0016,.016,z=z)
        ring('steel',.4476,.0011,.0145,z=z,bevel=.0004)
        ring('rubber',.4487,.0003,.004,z=z,n=6)

def board():
    # Round steel posts and footing collars.
    for d in (-1,1):
        z=d*1.065
        for y,h,r in [(0,.004,.080),(.004,.012,.076),(.016,.026,.049),(.042,2.20,.037)]:
            ring('rubber' if y==0 else 'steel',y,h,r,z=z,bevel=.0018)
        ring('steel',2.242,.013,.036,.029,z=z)
        ring('steel',2.255,.006,.029,.013,z=z)
        for i in range(4):
            a=(i+.5)*pi*.5
            fastener(.061*cos(a),.016,z+.061*sin(a))
        for y in (.772,1.978,2.195):
            ring('steel',y-.026,.052,.041,z=z,bevel=.002)
            for k in (-1,1): pin('dark',(k*.041,y,z),(k*.042,y,z),.004,n=6)
    for y in (.772,1.978,2.195):
        block('steel',(0,y,0),(.058,.036,2.083),.003)
    for z in (-1.011,1.011): block('steel',(0,1.375,z),(.058,1.181,.036),.003)
    block('aluminium',(0,1.375,0),(.039,1.177,1.991),.003)
    for d in (-1,1):
        block('rubber',(d*.021,1.375,0),(.005,1.15,1.99),.002)
        block('route',(d*.024,1.375,0),(.001,1.112,1.976))
        block('header',(d*.020,2.0865,0),(.002,.181,2.045))
        for z in (-1.012,1.012):
            for y in (.811,1.942,1.376):
                pin('aluminium',(.028*d,y,z),(.033*d,y,z),.006,n=14,bevel=.001)
                pin('dark',(.033*d,y,z),(.0335*d,y,z),.0028,n=6)
        for y in (.806,1.944): block('aluminium',(.024*d,y,0),(.006,.026,1.99),.0015)

def display():
    # Back-to-back departure displays on a common ceiling stem.
    ring('rubber',3.160,.020,.087,bevel=.003)
    ring('dark',2.941,.220,.047,bevel=.002)
    ring('dark',2.941,.044,.064,bevel=.002)
    block('dark',(0,2.58,0),(1.212,.749,.178),.008)
    for d in (-1,1):
        block('graphite',(0,2.58,d*.092),(1.22,.760,.025),.005)
        block('rubber',(0,2.58,d*.106),(1.068,.605,.008),.002)
        block('lcd',(0,2.58,d*.111),(1.056,.594,.002))
        block('rubber',(d*.501,2.254,d*.105),(.043,.008,.003),.001)
        pin('ready',(d*.487,2.254,d*.106),(d*.487,2.254,d*.108),.0025,n=12)
        for x in (-.547,0,.547):
            block('rubber',(x,2.201,d*.084),(.062,.015,.041),.003)
            pin('graphite',(x-.034,2.195,d*.096),(x+.034,2.195,d*.096),.009,bevel=.001)
            for side in (-1,1):
                pin('steel',(x+side*.019,2.196,d*.075),(x+side*.019,2.192,d*.075),.004,n=10)
    for s in (-1,1):
        for i in range(29):
            block('rubber',(s*(.131+i*.011),2.205,0),(.004,.002,.107))
        for i in range(21):
            block('rubber',(s*.6065,2.30+i*.009,0),(.002,.003,.116))
        for y in (2.24,2.918):
            for z in (-.063,.063): pin('steel',(.606*s,y,z),(.608*s,y,z),.004,n=8)

def cctv():
    ring('paint',-.016,.016,.056,bevel=.003)
    ring('aluminium',-.206,.192,.014)
    ring('paint',-.221,.023,.032,.023)
    ring('paint',-.242,.022,.071,.032)
    ring('paint',-.266,.025,.092,.071,n=40)
    ring('porcelain',-.323,.058,.093,.092,n=40,bevel=.003)
    ring('dark',-.325,.002,.090,n=40)
    ring('porcelain',-.333,.008,.093,n=40,bevel=.002)
    ring('rubber',-.338,.005,.083,n=40)
    # Smoked dome.
    for i in range(9):
        a,b=i*pi/18,(i+1)*pi/18
        ring('lens',-.338-.075*sin(b),.075*(sin(b)-sin(a)),.075*cos(b),.075*cos(a),n=40)
    for d in (-1,1):
        pin('steel',(d*.092,-.30,0),(d*.094,-.30,0),.004,n=10)
    pin('ready',(0,-.298,.092),(0,-.298,.094),.003,n=14)

def speaker():
    global pivot
    block('paint',(.011,0,0),(.027,.139,.072),.004)
    block('dark',(.059,0,0),(.084,.029,.027),.004)
    pin('steel',(.100,0,-.027),(.100,0,.027),.022,bevel=.002)
    for d in (-1,1):
        pin('steel',(.024,.052*d,0),(.028,.052*d,0),.006,n=12)
        pin('dark',(.028,.052*d,0),(.029,.052*d,0),.002,n=6)
    pivot=move((.151,0,0)) @ Matrix.Rotation(radians(-13),4,'Z')
    block('porcelain',(0,0,0),(.105,.345,.149),.013,4)
    block('dark',(.051,0,0),(.007,.333,.134),.003)
    block('porcelain',(.056,0,0),(.011,.331,.135),.005)
    block('grille',(.062,.009,0),(.003,.280,.115),.001)
    block('aluminium',(.062,-.145,0),(.003,.009,.036),.001)
    pivot=I

def cable(mat,points,r):
    # Parallel sections along the cable. The longest axis is its spine.
    b=bmesh.new()
    pts=list(map(Vector,points))
    old=None
    tangent0=(pts[1]-pts[0]).normalized()
    u=tangent0.orthogonal().normalized()
    for i,p in enumerate(pts):
        t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        u=(u-u.dot(t)*t).normalized()
        v=t.cross(u)
        row=[b.verts.new(p+r*(u*cos(j*pi/5)+v*sin(j*pi/5))) for j in range(10)]
        if old:
            for j in range(10): b.faces.new((old[j-1],old[j],row[j],row[j-1]))
        old=row
    part(b,mat,I,0,0)

def security():
    global pivot
    ring('paint',-.022,.022,.066,bevel=.004)
    ring('steel',-.042,.022,.039,bevel=.001)
    ring('porcelain',-.338,.302,.023,bevel=.001)
    ring('steel',-.343,.010,.036,bevel=.002)
    block('paint',(0,-.349,0),(.338,.012,.073),.002)
    block('paint',(0,-.622,0),(.338,.012,.073),.002)
    for s in [-1,1]:
        block('paint',(.163*s,-.486,0),(.012,.277,.073),.003)
        pin('aluminium',(.128*s,-.487,0),(.18*s,-.487,0),.034,bevel=.001)
        pin('steel',(.181*s,-.487,0),(.195*s,-.487,0),.021,n=6,bevel=.001)
        for h in (-.519,-.455):
            pin('steel',(.167*s,h,-.018),(.18*s,h,-.018),.013,n=6,bevel=.001)
    cable('rubber',[(.017,-.013,-.018),(.017,-.313,-.018),(.024,-.364,-.052),(.037,-.380,-.105),
                    (.044,-.396,-.203),(.057,-.467,-.263),(.058,-.538,-.27),(.056,-.653,-.213),
                    (.053,-.725,-.147),(.023,-.756,-.068),(.011,-.751,.010),(.003,-.724,.044),(0,-.607,.068)],.008)
    pivot=move((0,-.487,0)) @ Matrix.Rotation(radians(8),4,'X')
    block('porcelain',(0,0,-.018),(.256,.177,.444),.032,5)
    block('aluminium',(0,.046,-.015),(.261,.089,.462),.017)
    block('porcelain',(0,.085,.023),(.268,.033,.550),.015,5)
    for s in (-1,1):
        block('porcelain',(s*.129,.051,.023),(.017,.080,.550),.008)
        block('steel',(s*.127,-.019,-.020),(.005,.012,.367),.002)
        for z in (-.194,.183):
            pin('steel',(.126*s,0,z),(.133*s,0,z),.0075,n=10,bevel=.001)
    block('rubber',(0,-.003,.203),(.245,.166,.022),.010)
    block('porcelain',(0,-.004,.222),(.244,.163,.031),.014)
    block('dark',(0,.003,.239),(.174,.126,.013),.006)
    block('lens',(0,.003,.246),(.163,.113,.009),.004)
    for z,r,mat in ((.25,.043,'rubber'),(.252,.034,'graphite'),(.254,.024,'lens')):
        pin(mat,(0,.002,z),(0,.002,z+.0025),r,n=36,bevel=.001)
    for x,y in ((-.103,.000),(.103,.000),(-.061,-.071),(.061,-.071)):
        pin('steel',(x,y,.237),(x,y,.241),.007,n=12,bevel=.001)
        pin('dark',(x,y,.241),(x,y,.242),.0025,n=6)
    block('graphite',(0,-.094,.062),(.078,.020,.076),.005)
    pivot=I

def escape():
    block('porcelain',(-.12,-.022,0),(.612,.044,.126),.010)
    block('paint',(-.12,-.043,0),(.602,.009,.114),.003)
    block('porcelain',(0,-.197,0),(.342,.320,.050),.005)
    block('egress',(0,-.197,.026),(.329,.308,.003))
    block('reverse',(0,-.197,-.026),(.329,.308,.003))
    ring('aluminium',-.051,.006,.040,x=-.242)
    ring('dark',-.053,.003,.034,x=-.242)
    ring('paint',-.063,.019,.035,.039,x=-.357)
    ring('lens',-.081,.018,.019,.028,x=-.357)
    for x in (-.392,-.191,.156): pin('steel',(x,-.047,.038),(x,-.05,.038),.006,n=8)

def cleaner():
    global pivot
    for z in (-.348,.348):
        for x in (-.159,.159):
            block('dark',(x,.031,z),(.07,.061,.046),.011)
            pin('steel',(x,.031,z-.024),(x,.031,z+.024),.012,bevel=.001)
    block('graphite',(0,.056,0),(.419,.035,.778),.009)
    block('porcelain',(0,.938,0),(.486,1.745,.838),.011)
    block('aluminium',(.243,.967,0),(.004,1.668,.773),.001)
    for h,height in ((.574,.873),(1.296,.56),(1.685,.209)):
        block('porcelain',(.249,h,0),(.010,height,.766),.003)
    block('dark',(.255,.57,0),(.008,.784,.665),.002)
    block('filter',(.260,.57,0),(.004,.778,.659),.001)
    for z in [-.306,-.153,0,.153,.306]:
        block('paint',(.263,.57,z),(.006,.783,.006),.0015)
    for d in (-1,1):
        for h in (.206,.943):
            pin('steel',(.262,h,.319*d),(.267,h,.319*d),.006,n=12)
        for h in (.127,1.02,1.784):
            pin('steel',(0,h,d*.418),(0,h,d*.422),.007,n=10)
    block('airlabel',(.255,1.688,0),(.003,.166,.520))
    block('graphite',(.256,1.319,-.327),(.008,.213,.039),.003)
    for i in range(6):
        block('airled',(.261,1.33-.010*i,-.327),(.003,.006,.023),.001)
    for h in (1.360,1.397):
        pin('steel',(.26,h,-.327),(.263,h,-.327),.010,n=18)
    # Slotted sloping cap on the top panel.
    b=bmesh.new()
    pts=[b.verts.new((x,y,z)) for z in (-.418,.418)
         for x,y in ((-.242,1.807),(.242,1.807),(.002,1.940))]
    for indices in ((2,1,0),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)):
        b.faces.new([pts[i] for i in indices])
    part(b,'porcelain',I,.003,2)
    for side in (-1,1):
        pivot=move((side*.121,1.875,0)) @ Matrix.Rotation(radians(-28.8*side),4,'Z')
        block('outlet',(0,.002,0),(.242,.004,.796),.001)
        for x in (-.117,.117):
            block('paint',(x,.005,0),(.007,.003,.798),.001)
    pivot=I
    # Mount electrical fitting on the surface of the adjacent column, 29 cm behind.
    block('steel',(-.262,2.206,0),(.056,.113,.076),.006)
    block('aluminium',(-.234,2.206,0),(.005,.103,.072),.002)
    pin('rubber',(-.233,2.206,0),(-.185,2.206,0),.021,bevel=.003)
    for y in (2.162,2.25):
        pin('steel',(-.232,y,0),(-.230,y,0),.0045,n=12)
    ring('aluminium',2.255,.027,.012,x=-.272)
    ring('graphite',2.28,.899,.006,x=-.280)
    cable('rubber',[(-.186,2.206,0),(-.178,2.195,0),(-.177,2.18,0),
                    (-.183,2.103,0),(-.188,2.061,0),(-.202,2.014,0),(-.215,1.963,0),
                    (-.228,1.915,0),(-.228,1.806,0)],.006)

def bin():
    global pivot
    ring('rubber',.001,.017,.231,bevel=.003,n=48)
    ring('steel',.015,.031,.247,bevel=.004,n=48)
    for i in range(4):
        a=pi*.5*i+.65
        x,z=.235*cos(a),.235*sin(a)
        ring('steel',.041,.631,.008,x=x,z=z,n=10)
        for y in (.051,.65):
            ring('aluminium',y,.013,.010,x=x,z=z,n=12)
    # Open rolled metal rim and a creased film liner with a folded lip.
    for mat,sections in [('steel',[(.054,.236),(.054,.243),(.033,.243),(.033,.236),(.054,.236)]),
                         ('steel',[(.651,.234),(.651,.246),(.695,.246),(.703,.240),(.703,.226),(.695,.221),(.651,.221),(.651,.234)]),
                         ('steel',[(.338,.236),(.338,.242),(.363,.242),(.363,.236),(.338,.236)]),
                         ('liner',[(.046+i*.047,.216) for i in range(14)]+[(.704,.22),(.708,.241),(.688,.249),(.661,.247)])]:
        b=bmesh.new()
        old=None
        for y,r in sections:
            row=[]
            for i in range(84):
                a=i*pi/42
                dr=.005*sin(17*a+y*4)+.003*sin(19*a-23*y)+.004*cos(29*a-6*y) if mat=='liner' else 0
                row.append(b.verts.new(((r+dr)*cos(a),y,(r+dr)*sin(a))))
            if old:
                for i in range(84): b.faces.new((row[i-1],row[i],old[i],old[i-1]))
            old=row
        part(b,mat,I,0,0)
    # Loosely folded takeaway packaging, paper cups and a crushed water bottle.
    for i in range(23):
        a=i*2.4
        x,z=.135*sin(a),.139*cos(a)
        pivot=move((x,.077+.0063*i,z)) @ Matrix.Rotation(.43*i,4,'Y') @ Matrix.Rotation(.51*sin(i),4,'Z')
        if i%5==2:
            ring('paper',0,.095,.026,.042,n=12)
            ring('oat',.095,.002,.037,n=12)
        elif i%4==1:
            block('oat',(0,0,0),(.088,.051,.073),.010,2)
        elif i%3==0:
            ring('paper',0,.120,.033,.030,n=8)
            ring('paper',.120,.021,.030,.011,n=8)
            ring('graphite',.141,.015,.012,n=8)
        else:
            block('paper',(0,0,0),(.063,.051,.116),.016,2)
    pivot=I

def export(build):
    global model,labels
    bpy.ops.wm.read_factory_settings(use_empty=True)
    model=bmesh.new()
    labels=[]
    build()
    name=build.__name__
    mesh=bpy.data.meshes.new(name)
    for value in labels: mesh.materials.append(bpy.data.materials.new(value))
    model.to_mesh(mesh)
    model.free()
    mesh.update()
    uv=mesh.uv_layers.new()
    for face in mesh.polygons:
        axis=face.normal[:]
        mat=labels[face.material_index]
        for k in face.loop_indices:
            x,y,z=mesh.vertices[mesh.loops[k].vertex_index].co
            if mat=='lcd':
                a,b=(x if axis[1]<0 else -x)/1.056+.5,(z-2.58)/.594+.5
            elif mat in ('route','header'):
                w,h,c=(1.976,1.112,1.375) if mat=='route' else (2.045,.181,2.0865)
                a,b=(y if axis[0]>0 else -y)/w+.5,(z-c)/h+.5
            elif mat in ('egress','reverse'):
                a,b=(x if axis[1]<0 else -x)/.329+.5,(z+.197)/.308+.5
            elif mat=='filter':
                a,b=y/.659+.5,(z-.57)/.778+.5
            elif mat=='airlabel':
                a,b=y/.52+.5,(z-1.688)/.166+.5
            elif mat=='outlet':
                a,b=y/.796+.5,(abs(x)-.121)/.212+.5
            elif mat=='grille':
                a,b=y/.115+.5,(z+.014)/.28+.5
            elif mat=='wood':
                a,b=(y+1.2)/2.4,(x+.2525)/.505
                if abs(axis[0])>.60: b=(z-.373)/.505+.16
                if abs(axis[1])>.60: a,b=(x+.2525)/2.4,(z-.373)/.505+.16
            else:
                a,b=[(y,z),(x,z),(x,y)][max(range(3),key=lambda j:abs(axis[j]))]
            uv.data[k].uv=(a,b)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    mod=obj.modifiers.new('Weighted flats','WEIGHTED_NORMAL')
    mod.keep_sharp=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',
                              export_normals=True, export_texcoords=True, export_materials='EXPORT')
    print(name,'faces',len(obj.data.polygons),labels)

import sys
requested=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for fixture in (bench,board,display,cctv,speaker,security,escape,cleaner,bin):
    if not requested or fixture.__name__ in requested:
        export(fixture)
