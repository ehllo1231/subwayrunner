"""Build the original 351x34 cab, suspension and underframe meshes in Blender.
Run with blender -b --factory-startup --python tools/train_cab.py.
Coordinates are in metres in Godot's Y-up, +Z-nose convention.
"""
import bpy, bmesh
from pathlib import Path
from math import sin, cos, sqrt, pi, radians
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT=Path(__file__).resolve().parents[1]/'train'
OUT.mkdir(exist_ok=True)
TAU=2*pi
V,F,M,U=[],[],[],[]
X,Y,Z=map(Vector,((1,0,0),(0,1,0),(0,0,1)))
def face(key,idx):
    M.append(key)
    F.append(tuple(idx))

def layer(key,rows,closed=True,caps=True,uv=None):
    base=len(V)
    n=len(rows[0])
    for k,row in enumerate(rows):
        for j,p in enumerate(row):
            V.append(tuple(p))
            U.append(uv(j/(n-1),k/(len(rows)-1)) if uv else (0,0))
    for i in range(len(rows)-1):
        a=base+i*n
        for j in range(n if closed else n-1):
            b=a+(j+1)%n
            face(key(i,j) if callable(key) else key,(a+j,b,b+n,a+j+n))
    if caps:
        face(key,range(base+n-1,base-1,-1))
        face(key,range(len(V)-n,len(V)))

def box(key,p,d):
    x,y,z=p
    w,h,l=[k*.5 for k in d]
    layer(key,[[(x-w,y-h,z+t),(x+w,y-h,z+t),(x+w,y+h,z+t),(x-w,y+h,z+t)] for t in [-l,l]])
def rim(w,h,r,n=5):
    return [((w/2-r)*sx+r*cos(pi/2*(k+j/n)),(h/2-r)*sy+r*sin(pi/2*(k+j/n)))
            for k,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]) for j in range(n+1)]
def panel(key,p,w,h,depth,r=.024,axis=Z,normal=1):
    origin=Vector(p)
    u,v=(X,Y) if axis==Z else ((Z,Y) if axis==X else (X,Z))
    bevel=min(depth*.28,r*.55,.004)
    layer(key,[[origin+x*u+y*v+t*axis*normal for x,y in rim(w-2*b,h-2*b,r-b,4)]
               for b,t in [(0.,-depth/2),(0.,depth/2-bevel),(bevel,depth/2)]])

def lathe(key,p,axis,profile,n=24):
    axis=Vector(axis).normalized()
    u=axis.orthogonal().normalized()
    v=axis.cross(u)
    layer(key,[[Vector(p)+axis*t+r*(cos(TAU*j/n)*u+sin(TAU*j/n)*v) for j in range(n)] for t,r in profile])
def cyl(key,p,axis,r,h,n=16):
    lathe(key,p,axis,[(-h*.5,r),(h*.5,r)],n)
def pipe(key,pts,r,n=8):
    pts=list(map(Vector,pts))
    rings=[]
    for j,p in enumerate(pts):
        t=(pts[min(j+1,len(pts)-1)]-pts[max(0,j-1)]).normalized()
        u=t.orthogonal().normalized() if j==0 else (u-t*t.dot(u)).normalized()
        v=t.cross(u)
        rings.append([p+r*(cos(TAU*i/n)*u+sin(TAU*i/n)*v) for i in range(n)])
    layer(key,rings)
def smooth(pts,n=5):
    pts=list(map(Vector,pts))
    v=[pts[0]]
    for i in range(1,len(pts)-1):
        a=pts[i].lerp(pts[i-1],.49)
        b=pts[i].lerp(pts[i+1],.49)
        for j in range(n):
            t=j/(n-1)
            v.append(a*(1-t)**2+pts[i]*2*t*(1-t)+b*t*t)
    return v+[pts[-1]]
def patch(key,fn,nu,nv,rect=None):
    def uv(u,v):
        x,y,w,h=rect
        return ((x+u*w)/2048,1-(y+(1-v)*h)/1024)
    layer(key,[[fn(i/nu,k/nv) for i in range(nu+1)] for k in range(nv+1)],False,False,
          uv if rect else lambda u,v:(u,v))
def print_sign(p,w,h,rect,axis=Z,side=1):
    p=Vector(p)
    right=X*side if axis==Z else -Z*side
    patch('plaque',lambda u,v:p+right*w*(u-.5)+Y*h*(v-.5),1,1,rect)

def export(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([(x,-z,y) for x,y,z in V],[],F)
    keys=list(dict.fromkeys(M))
    for key in keys:
        mesh.materials.append(bpy.data.materials.new(key))
    for f,k in zip(mesh.polygons,M):
        f.material_index=keys.index(k)
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.normal_update()
    uv=bm.loops.layers.uv.new('Print')
    for f in bm.faces:
        f.smooth=True
        for loop in f.loops: loop[uv].uv=U[loop.vert.index]
    for e in bm.edges:
        e.smooth=e.is_manifold and e.calc_face_angle(1.6)<.76
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    # Small-scale contact darkening stays with the car as it enters the tunnel.
    tri=BVHTree.FromPolygons([v.co for v in mesh.vertices],[p.vertices[:] for p in mesh.polygons])
    ao=mesh.color_attributes.new(name='Cavity',type='FLOAT_COLOR',domain='POINT')
    rays=16 if name=='cab' else 8
    samples=[Vector((sqrt((i+.5)/rays)*cos(2.39996*i),sqrt((i+.5)/rays)*sin(2.39996*i),
                      sqrt(1.-(i+.5)/rays))) for i in range(rays)]
    for vert in mesh.vertices:
        q=vert.normal.to_track_quat('Z','Y')
        occlusion=0
        for s in samples:
            hit=tri.ray_cast(vert.co+vert.normal*.0002,q@s,.21)[3]
            if hit is not None and hit>.011: occlusion+=1-hit/.21
        shade=max(.23,1.-.9*occlusion/rays)
        ao.data[vert.index].color=(shade,shade,shade,1.)
    obj=bpy.data.objects.new(name.capitalize(),mesh)
    bpy.context.collection.objects.link(obj)
    print(name,len(mesh.loop_triangles),keys)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_normals=True,
        export_texcoords=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_animations=False)
    for a in [V,F,M,U]: a.clear()

def width(y):
    if y>2.29:
        return 1.24+sqrt(max(0,.32**2-(y-2.29)**2))
    return 1.56 if y>=-.245 else 1.56+.18*(y+.245)-.39*(y+.245)**2
def nose(x,y):
    t=min(1.,abs(x)/width(y))
    rake=max(0.,(y-.4)/2.21)
    return 1.58-.191*t*t-.332*(1.-sqrt(max(0,1.-t**4)))-.186*rake**1.86-.311*rake**10+min(0.,y+.245)*.114
def surf(x,y,d=0.):
    return Vector((x,y,nose(x,y)+d))
def plate(key,x0,x1,bottom,top,d,nu=52,nv=16,rect=None):
    def point(u,v):
        x=x0+(x1-x0)*u
        a=bottom(x) if callable(bottom) else bottom
        b=top(x) if callable(top) else top
        return surf(x,a+(b-a)*v,d)
    patch(key,point,nu,nv,rect)

def outline(key,coords,r=.006,d=.017):
    path=[]
    for (x,y),(xx,yy) in zip(coords,coords[1:]):
        n=max(1,int(Vector((xx-x,yy-y)).length/.072))
        for j in range(n):
            path.append(surf(x+(xx-x)*j/n,y+(yy-y)*j/n,d))
    path.append(surf(*coords[-1],d))
    pipe(key,path,r)
def shell():
    # The central flat roof and both 320 mm eaves meet the passenger body.
    levels=[-.245,-.18,-.08,0.,.28,.54,.72,.74,.841,1.1,1.42,1.7,1.847,1.95,2.112,2.202,2.29]
    levels.extend(2.29+.32*sin(i*pi/36) for i in range(1,19))
    rows=[]
    for y in levels:
        w=width(y)
        row=[(-w,y,0.)]
        row.extend(surf(-w*cos(pi*i/64),y) for i in range(65))
        row.append((w,y,0.))
        rows.append(row)
    layer('body',rows)
    # The aperture has no opaque face beneath it. Side returns of the gasket
    # cover the narrow band between the curved metal skin and laminated glass.
    for k in reversed(range(len(F))):
        pts=[V[j] for j in F[k]]
        if min(p[2] for p in pts)>1.10 and min(abs(p[0]) for p in pts)<1.191 and min(p[1] for p in pts)>=.840 and max(p[1] for p in pts)<=1.848:
            del F[k],M[k]
    for s in (-1,1):
        for y0,y1 in [(.74,.91),(2.112,2.202)]:
            patch('yellow',lambda u,v:Vector((s*1.5614,y0+(y1-y0)*v,(.908 if y0>1. else .874)*u)),1,1)
        pipe('rim',[(s*1.561,2.285,0),(s*1.561,2.285,.923)],.018)
        pipe('seal',[(s*1.562,-.228,0),(s*1.562,2.271,0)],.004)
        cyl('seal',(s*1.13,2.659,.34),Y,.047,.135)
        cyl('rim',(s*1.13,2.622,.34),Y,.063,.025)
    # A stepped horseshoe of yellow and blue beneath a curved wraparound mask.
    base=lambda x:.082+.062*abs(x/1.32)**2+.242*abs(x/1.32)**4+.939*abs(x/1.32)**8
    blue=lambda x:.267+.351*abs(x/1.32)**2+.425*abs(x/1.32)**5+.45*abs(x/1.32)**10
    black=lambda x:.541+.518*abs(x/1.251)**2+.316*abs(x/1.251)**6+.28*abs(x/1.251)**18
    top=lambda x:2.59-.111*(x/1.32)**2-.053*(x/1.32)**10
    lip=lambda x:.877+.083*x*x+.366*abs(x/1.19)**7
    roof=lambda x:1.836-.038*x*x
    plate('yellow',-1.32,1.32,base,lambda x:blue(x)+.026,.005,80,9)
    for key,edge,bottom,d in [('blue',1.32,blue,.010),('graphite',1.251,black,.016)]:
        plate(key,-1.19,1.19,bottom,lip,d,64,7)
        plate(key,-1.19,1.19,roof,top,d,64,20)
        for side in [-1,1]:
            plate(key,side*1.19,side*edge,bottom,top,d,6,23)
    # Wrap-around windscreen. The rebate and both seals follow the actual bend.
    plate('wind',-1.19,1.19,lip,roof,.021,64,13)
    for sign in [-1,1]:
        x=sign*1.19
        a,b=lip(x),roof(x)
        pipe('seal',[surf(x,a+(b-a)*j/8,.019) for j in range(9)],.022)
        pipe('rim',[surf(x+sign*.022,a+(b-a)*j/8,.021) for j in range(9)],.004)
        patch('graphite',lambda u,v:surf(x,a+(b-a)*v,.021-u*.118),1,10)
    for line in [lip,roof]:
        chain=[surf(x,line(x),.024) for x in [1.19*(2*i/64-1) for i in range(65)]]
        pipe('seal',chain,.021,12)
        pipe('steel',[pt+Z*.020 for pt in chain],.004)
        patch('graphite',lambda u,v:surf(2.38*(u-.5),line(2.38*(u-.5)),.017-.14*v),64,1)
    # Slightly recessed tinted upper strip behind the glass.
    plate('shade',-1.176,1.176,lambda x:roof(x)-.102,roof,-.051,56,3)
    # Curved destination box with inset red-orange LED matrix.
    for key,w,h,d in [('seal',.817,2.309,.022),('tint',.791,2.281,.026)]:
        plate(key,-w,w,1.881,lambda x:h-.081*(x/w)**2-.121*(x/w)**8,d,48,10)
    plate('led',-.662,.662,1.939,2.142,.031,36,5)
    plate('plaque',-.339,.339,.308,.474,.019,18,5,(0,1,1465,359))
    plate('plaque',-.252,.252,.14,.224,.012,18,3,(0,384,1443,289))
    # Flush emergency hatch seams and a recessed folding handle.
    outline('seal',[(-1.29,1.81),(-1.283,1.16)],.006,.012)
    outline('seal',[(-1.283,1.16),(-1.283,.079),(-1.268,.019),(-.67,.019),(-.653,.046),(-.653,.146)],.006,.005)
    outline('seal',[(-.653,.146),(-.653,.749)],.006,.013)
    outline('seal',[(-.653,.749),(-.653,1.835)],.013,.022)
    outline('rim',[(-.64,1.822),(-.64,.91)],.003,.036)
    plate('seal',-.795,-.696,.314,.531,.023,6,5)
    plate('steel',-.784,-.707,.324,.521,.026,6,5)
    plate('graphite',-.77,-.718,.342,.501,.029,4,5)
    pipe('rim',[surf(-.742,.363,.031),surf(-.742,.363,.061),surf(-.742,.483,.061),
                surf(-.742,.483,.031)],.011,10)
    for y in [.368,.484]: cyl('steel',surf(-.742,y,.063),Z,.008,.009,6)
    # Emergency hatch, laminated panes, wiper spindles, arms and blades.
    for n,x in enumerate([.065,.148]):
        p=surf(x,.777,.063)
        cyl('seal',p,Z,.037,.083)
        cyl('rim',p+Z*.043,Z,.022,.03,8)
        outline('seal',[(x,.777),(x-.073,.889),(-.425+n*.018,1.263+n*.02),(-.675+n*.014,1.399+n*.014)],.011,.104)
    outline('seal',[(-.906,1.642),(-.686,1.397),(-.421,1.107)],.016,.088)
    outline('rim',[(-.889,1.638),(-.673,1.401),(-.414,1.111)],.003,.107)
    for x,y in [(-.677,1.396),(-.46,1.27)]:
        cyl('steel',surf(x,y,.116),Z,.018,.018,8)

def lamps():
    for s in [-1,1]:
        # Satin metal surrounds over a single teardrop lens enclosure.
        for x,y,r,lit in [(.913,.51,.141,'head'),(1.03,.697,.109,'tail')]:
            x*=s
            nx=(nose(x-.001,y)-nose(x+.001,y))*500.
            axis=Vector((nx,0.,1.)).normalized()
            p=surf(x,y,.027)
            lathe('graphite',p,axis,[(-.025,r*1.22),(.021,r*1.14),(.032,r*.96)],36)
            lathe('rim',p,axis,[(.026,r*.903),(.038,r*.91),(.053,r*.796)],40)
            cyl('seal',p+axis*.054,axis,r*.751,.011,36)
            lathe('chrome',p,axis,[(.058,r*.692),(.073,r*.66),(.077,r*.58)],40)
            lathe(lit,p,axis,[(.075,r*.565),(.085,r*.548),(.093,r*.47),(.099,r*.24)],36)
            u=axis.cross(Y)
            for k in range(4):
                t=k*pi/2+pi/4
                cyl('steel',p+axis*.053+r*.829*(u*cos(t)+Y*sin(t)),axis,.005,.009,6)
            if lit=='head':
                for k in range(9):
                    t=k*TAU/9
                    cyl('filament',p+axis*.094+(u*cos(t)+Y*sin(t))*.046,axis,.0105,.012,10)
                cyl('filament',p+axis*.102,axis,.019,.009)

def cockpit():
    # Opaque, closed compartment behind the transparent windscreen.
    box('shade',(0,1.18,.031),(3.014,2.36,.044))
    box('dark',(0,.021,.55),(2.907,.064,1.04))
    panel('metal',(0,1.036,.062),.829,2.036,.031,.04)
    panel('privacy',(0,1.427,.092),.615,.736,.028,.062)
    for j in range(20):
        box('shade',(0,1.098+j*.035,.112),(.545,.018,.022))
    for s in [-1,1]:
        box('metal',(s*1.433,1.204,.491),(.106,2.32,.864))
        panel('shade',(s*1.36,1.387,.535),.641,1.019,.044,.069,X,-s)
        p=.739*s
        panel('metal',(p,.51,.583),.457,.395,.112,.061,Y)
        panel('dark',(p,.918,.328),.458,.886,.179,.071)
        panel('seal',(p,1.377,.311),.339,.238,.159,.064)
        for a in [-1,1]:
            cyl('steel',(p+a*.095,1.245,.334),Y,.015,.161)
        box('metal',(p,1.768,1.209),(.912,.043,.176))
        box('dark',(p,1.716,1.236),(.899,.104,.065))
    panel('dark',(0,.811,1.159),2.204,.421,.256,.077,Y)
    panel('metal',(0,.943,1.163),2.15,.355,.075,.029,Y)
    for x in [-.798,-.293,.36,.759]:
        panel('shade',(x,1.004,1.097),.387,.184,.089,.031)
        panel('dark',(x,1.028,1.148),.34,.103,.026,.018)
        for i in (-1,1):
            cyl('steel',(x+i*.118,1.011,1.166),Z,.011,.012,10)
    for x in [-1.122,-.056,1.039]:
        pipe('metal',[(x,.966,1.18),(x,1.099,1.166)],.018)
        cyl('seal',(x,1.1,1.166),X,.021,.097)
    for n in range(5):
        cyl('alert' if n==1 else 'steel',(-.353+n*.029,1.008,1.163),Z,.007,.006,8)
    box('metal',(0.,1.001,1.387),(1.951,.044,.09))
    pipe('seal',[(-1.19,1.029,1.263),(-.71,1.046,1.399),(.62,1.046,1.399),
                 (1.124,1.028,1.247)],.016)

def pilot():
    # Swept-back lower skirt. Actual open centre, recessed buffer and drawbar.
    levels=[(-.932,.32),(-.90,.325),(-.85,.335),(-.774,.326),(-.715,.348),(-.673,.422),(-.56,.497),(-.43,.54),(-.31,.557),(-.267,.554),(-.245,.517)]
    for s in (-1,1):
        shell=[]
        for y,x0 in levels:
            w=width(y)
            row=[surf(s*(x0+(w-x0)*sin(j*pi/44)),y) for j in range(23)]
            row+=[(s*w,y,.05+.77*(-y-.245)),(s*(x0+.015),y,.47),(s*x0,y,1.21)]
            shell.append(row)
        layer('body',shell)
        x=.812*s
        p=surf(x,-.244,.025)
        panel('steel',p,.338,.255,.09,.029)
        for i in range(4):
            panel('rim',p+Vector((0,-.088+i*.057,.045)),.315,.037,.048,.014)
        p=surf(s*1.109,-.362,.009)
        panel('seal',p,.148,.186,.042,.059)
        cyl('steel',p+Z*.036,Z,.048,.065)
        p=surf(x,-.441,.064)
        cyl('seal',p-Z*.035,Z,.076,.118)
        cyl('steel',p+Z*.037,Z,.067,.061,10)
        cyl('rim',p+Z*.082,Z,.045,.048,12)
        cyl('steel',p+Z*.113,Z,.036,.049,12)
        outline('steel',[(.341*s,-.912),(.34*s,-.766)],.004,.006)
    box('body',(0,-.836,.991),(.69,.188,.998))
    plate('body',-.342,.342,-.931,-.74,.001,16,3)
    box('seal',(0,-.485,1.21),(1.16,.521,.27))
    box('dark',(0,-.487,1.452),(.735,.25,.229))
    panel('metal',(0,-.546,1.539),.789,.125,.146,.037)
    box('steel',(0,-.526,1.615),(.624,.061,.086))
    # Integral contact head with paired locating horns and lower pin block.
    panel('dark',(0,-.342,1.498),.472,.293,.205,.057)
    panel('steel',(0,-.334,1.616),.413,.289,.094,.043)
    panel('dark',(0,-.333,1.665),.305,.21,.054,.035)
    cyl('seal',(.079,-.316,1.695),Z,.065,.013,20)
    lathe('metal',(-.082,-.327,1.675),Z,[(0,.062),(.059,.057),(.124,.021)],10)
    for x in [-.16,.16]:
        for y in [-.445,-.222]:
            cyl('rim',(x,y,1.67),Z,.014,.026,6)
    for i in range(9):
        cyl('rim',(-.21+.052*i,-.577,1.622),Z,.009,.019,8)
    cyl('rim',(.0,-.445,1.668),Z,.022,.021)
    for x in [-.718,.718]:
        box('steel',(x,-.956,1.337),(.433,.056,.133))
        for t in [-1,1]:
            cyl('rim',(x+.159*t,-.956,1.411),Z,.014,.011,6)
    # Isolation shut-offs and suspended service hoses.
    pipe('seal',smooth([(.812,-.441,1.716),(.806,-.536,1.746),(.66,-.738,1.731),
                        (.474,-.833,1.694),(.201,-.828,1.668),(-.16,-.733,1.622),
                        (-.244,-.643,1.556)]),.031,12)
    pipe('seal',smooth([(-.812,-.441,1.716),(-.881,-.91,1.65),
                        (-1.143,-.874,1.508),(-1.136,-.722,1.486),(-1.109,-.36,1.466)]),.021,10)
    for x in [-.812,.812]:
        cyl('rim',(x,-.503,1.714),Y,.036,.062,8)
        cyl('dark',(x,-.556,1.714),Y,.034,.024,8)
    pipe('steel',[(-.126,-.686,1.627),(-.23,-.642,1.565)],.043)

def service_doors():
    for s in (-1,1):
        # Recessed door surface and bonded slide pane. All fittings remain
        # inside the clearance of the passenger doors and platform edge.
        for x,key,z,y,w,h,r,depth in [
                (1.563,'seal',.484,1.015,.802,2.106,.079,.009),
                (1.568,'rim',.484,1.015,.779,2.086,.072,.011),
                (1.572,'seal',.484,1.015,.755,2.055,.066,.009),
                (1.577,'body',.484,1.015,.734,2.035,.062,.012),
                (1.587,'seal',.484,1.461,.609,.999,.088,.009),
                (1.592,'rim',.484,1.461,.588,.973,.081,.008),
                (1.596,'tint',.484,1.461,.558,.945,.074,.007),
                (1.60,'shade',.484,1.817,.542,.17,.044,.008)]:
            panel(key,(x*s,y,z),w,h,depth,r,X,s)
        box('rim',(s*1.604,1.46,.416),(.009,.92,.026))
        box('seal',(s*1.609,1.46,.429),(.008,.913,.007))
        box('yellow',(s*1.584,.825,.484),(.005,.169,.729))
        for z in [.073,.897]:
            pipe('rim',smooth([(s*1.558,.242,z),(s*1.643,.242,z),(s*1.643,1.632,z),(s*1.558,1.632,z)],3),.014,12)
            for y in [.242,1.632]:
                cyl('steel',(s*1.566,y,z),X,.033,.023,12)
        for y in [.197,1.073,1.847]:
            cyl('steel',(s*1.598,y,.831),Y,.018,.122,10)
            cyl('rim',(s*1.598,y,.831),Y,.020,.007,12)
        panel('steel',(s*1.592,.817,.235),.078,.29,.026,.018,X,s)
        cyl('rim',(s*1.617,.904,.234),X,.027,.05,12)
        pipe('rim',[(s*1.649,.762,.233),(s*1.649,.897,.233),(s*1.627,.906,.233)],.015,10)
        cyl('dark',(s*1.611,.694,.235),X,.014,.021,8)
        print_sign((s*1.591,.813,.525),.345,.069,(8,729,916,202),X,s)
        box('dark',(s*1.571,-.108,.471),(.041,.086,.778))
        for row in range(4):
            box('steel',(s*(1.578+.018*row),-.062,.471),(.012,.017,.729))
        for row in range(2):
            box('metal',(s*1.439,-.351-.23*row,.403),(.24,.034,.583))
            for i in range(14):
                box('steel',(s*1.439,-.329-.23*row,.166+i*.037),(.235,.011,.024))
        for z in (.13,.673):
            box('steel',(s*1.502,-.424,z),(.05,.35,.032))
        print_sign((s*1.591,.345,.475),.321,.064,(963,729,694,178),X,s)

def partition():
    # Passenger-facing side of the locked crew bulkhead.
    box('interior',(0,1.161,.008),(3.045,2.322,.031))
    for x in [-1.43,-.989,-.531,.531,.989,1.43]:
        box('rim',(x,1.12,-.009),(.012,2.218,.007))
    for y in [.052,2.154]:
        box('rim',(0,y,-.015),(2.978,.082,.019))
    for key,w,h,r,z in [('rim',.932,2.12,.041,-.021),('seal',.894,2.085,.03,-.028),
                        ('interior',.87,2.067,.024,-.035)]:
        panel(key,(0,1.054,z),w,h,.012,r,Z,-1)
    for key,w,h,r,z in [('seal',.608,.759,.074,-.043),('rim',.581,.734,.064,-.049),
                        ('privacy',.558,.709,.055,-.054)]:
        panel(key,(0,1.443,z),w,h,.009,r,Z,-1)
    for j in range(20):
        box('shade',(0,1.135+j*.032,-.061),(.521,.005,.004))
    for x in [-.266,.266]:
        box('steel',(x,1.446,-.064),(.008,.621,.008))
    for x in [-.412,.412]:
        for y in (.084,.698,1.349,2.045):
            cyl('steel',(x,y,-.042),Z,.006,.005,8)
    panel('rim',(0,.048,-.044),.846,.078,.009,.011,Z,-1)
    for x in [-.352,.352]: cyl('steel',(x,.048,-.051),Z,.009,.005,8)
    panel('rim',(-.352,.912,-.05),.063,.29,.019,.019,Z,-1)
    pipe('steel',[(-.354,.816,-.049),(-.354,.816,-.073),(-.354,.993,-.073),(-.354,.993,-.049)],.012)
    for y in (.242,1.044,1.817):
        cyl('steel',(.439,y,-.046),Y,.013,.136,10)
    print_sign((0,1.946,-.045),.265,.201,(1481,0,566,426),Z,-1)
    print_sign((0,.861,-.045),.36,.078,(968,731,685,181),Z,-1)
    panel('rim',(.782,1.269,-.025),.224,.474,.03,.017,Z,-1)
    panel('interior',(.782,1.268,-.044),.196,.444,.012,.013,Z,-1)
    print_sign((.782,1.421,-.053),.184,.079,(1482,431,566,243),Z,-1)
    for row in range(6):
        panel('dark',(.782,1.289+row*.011,-.054),.129,.005,.004,.002,Z,-1)
    cyl('steel',(.782,1.154,-.055),Z,.049,.018)
    cyl('alert',(.782,1.154,-.064),Z,.033,.019)
    for x in [.705,.859]:
        for y in (1.078,1.461): cyl('steel',(x,y,-.054),Z,.005,.005,8)
    for x in [-1.202,1.202]:
        panel('rim',(x,.52,-.017),.352,.797,.022,.013,Z,-1)
        panel('interior',(x,.52,-.034),.342,.785,.015,.009,Z,-1)
        for i in range(6): box('steel',(x,.224+i*.029,-.046),(.268,.01,.012))
        cyl('steel',(x,.794,-.048),Z,.021,.012,12)
    print_sign((-.743,1.915,-.019),.17,.153,(1670,694,378,329),Z,-1)

def bogie():
    axle_y=-1.009+.43
    for z in (-1.05,1.05):
        cyl('metal',(0,axle_y,z),X,.091,2.153,16)
        cyl('dark',(0,axle_y,z),X,.114,.58,16)
        for s in (-1,1):
            # 860 mm wheel, 1440 mm rail centres. The flange runs along the
            # inboard face of the rail. Brake rotor is on the inboard cheek.
            centre=Vector((s*.72,axle_y,z))
            lathe('metal',centre,X*s,[(-.069,.195),(-.057,.323),(-.017,.371),(.023,.343),
                                     (.018,.219),(.067,.159),(.08,.123)],36)
            lathe('steel',centre,X*s,[(-.081,.377),(-.078,.454),(-.064,.457),(-.055,.438),
                    (-.041,.431),(.055,.429),(.066,.418),(.066,.379)],36)
            cyl('dark',centre+X*s*.068,X,.352,.017,28)
            cyl('metal',centre+X*s*.078,X,.281,.018,28)
            cyl('steel',centre+X*s*.098,X,.132,.096,18)
            cyl('metal',centre-X*s*.111,X,.294,.049,24)
            cyl('steel',centre-X*s*.141,X,.25,.013,24)
            box('dark',(s*.535,axle_y,z-.193),(.254,.303,.173))
            # Axle bearing, grease cover, radial fasteners and primary rubber pads.
            panel('metal',(s*.943,axle_y,z),.355,.312,.274,.079,X,s)
            cyl('dark',(s*1.093,axle_y,z),X,.148,.057,18)
            cyl('steel',(s*1.129,axle_y,z),X,.109,.039,18)
            cyl('metal',(s*1.156,axle_y,z),X,.078,.024,10)
            for i in range(6):
                a=i*TAU/6
                cyl('steel',(s*1.175,axle_y+.067*cos(a),z+.067*sin(a)),X,.014,.028,6)
            for sign in [-1,1]:
                e=z+sign*.218
                box('metal',(s*.98,-.562,e),(.229,.068,.163))
                cyl('dark',(s*.98,-.447,e),Y,.089,.167,10)
                for h in [-.405,-.456,-.508]:
                    cyl('steel',(s*.98,h,e),Y,.094,.014,10)
    for s in (-1,1):
        panel('dark',(s*.964,-.349,0),3.036,.191,.25,.069,X,s)
        panel('metal',(s*1.018,-.435,0),1.56,.204,.214,.094,X,s)
        box('metal',(s*1.072,-.302,0),(.279,.058,3.06))
        for z in [-1.402,-.709,-.422,.422,.709,1.402]:
            box('steel',(s*1.126,-.371,z),(.031,.147,.049))
        lathe('dark',(s*.954,-.27,0),Y,[(-.129,.231),(-.082,.261),(-.024,.255),
                (.016,.237),(.062,.269),(.106,.25)],20)
        for h in (-.139,-.399):
            cyl('steel',(s*.954,h,0),Y,.271,.035,20)
        # Dampers, torque links and outer brake lines.
        for t in [-1,1]:
            a=Vector((s*1.112,-.536,.328*t))
            b=Vector((s*1.214,-.165,.604*t))
            pipe('steel',[a,b],.026)
            pipe('metal',[a.lerp(b,.283),b],.058)
            for p in [a,b]:
                cyl('dark',p,X,.071,.151,10)
                cyl('steel',p+s*X*.076,X,.029,.049,8)
        pipe('dark',[(s*1.179,-.602,-.913),(s*1.186,-.429,-.658),(s*1.186,-.429,.658),
                       (s*1.179,-.602,.913)],.022)
        for t in [-1,1]:
            box('metal',(s*1.207,-.36,t*.55),(.128,.141,.183))
    for z in [-.556,.556]:
        box('metal',(0,-.424,z),(1.95,.189,.23))
        cyl('metal',(.067,-.491,z),X,.198,1.112,20)
        for x in (-.425,.425):
            cyl('steel',(x,-.491,z),X,.219,.036,16)
    export('bogie')

def underframe():
    for side in [-1,1]:
        box('dark',(side*1.275,-.175,0),(.183,.13,18.82))
        for k in [-1,0,1]:
            cyl('metal',(side*(.393+k*.105),-.29,0.),Z,.038,17.213,8)
        for z in [-4.47,-2.96,-1.5,.06,1.49,2.92,4.358]:
            box('dark',(side*.948,-.266,z),(.754,.142,.087))
        pipe('metal',[(side*1.208,-.334,-4.617),(side*1.162,-.357,-.16),
                       (side*1.229,-.436,2.131),(side*1.229,-.432,4.52)],.036)
    for z in [-8.276,-4.635,-3.049,-1.48,.101,1.632,3.26,4.698,8.27]:
        box('metal',(0.,-.214,z),(2.734,.145,.087))
    for side in [-1,1]:
        for j,(z,length,h) in enumerate([(-3.883,1.226,.535),(-2.364,1.479,.471),
               (-.884,1.209,.561),(.425,1.21,.425),(1.736,1.18,.593),
               (3.331,1.81,.484)]):
            x=side*1.288
            y=-.243-h*.5
            if (side==-1 and j==1) or (side==1 and j==4):
                for rank in [0,1]:
                    centre=Vector((side*(1.065-rank*.449),y,z))
                    l=length*.5
                    lathe('metal',centre,Z,[(-l,.037),(-l+.04,.142),(-l+.098,.185),
                            (l-.098,.185),(l-.04,.142),(l,.037)],16)
                    for off in [-1,1]:
                        cyl('steel',centre+Z*off*l*.54,Z,.194,.045,16)
                    cyl('dark',centre,Z,.038,length+.177,10)
                continue
            box('dark',(x-.387*side,y,z),(.809,h,length))
            box('metal',(x+.031*side,y,z),(.049,h-.036,length-.048))
            for end in [-1,1]:
                box('steel',(x+.068*side,y,z+end*(length*.5-.061)),(.028,h-.056,.021))
                box('metal',(x+.074*side,y-.036,z+end*(length*.5-.116)),(.05,.119,.054))
            if j%2:
                for row in range(8):
                    box('dark',(x+.063*side,y+.128-row*.031,z),(.021,.016,length-.41))
            else:
                box('dark',(x+.072*side,y,z),(.028,h-.106,.022))
                for t in [-1,1]:
                    box('steel',(x+.067*side,y+.09,z+t*.228),(.025,.055,.146))
        for z in [-8.666,8.666]:
            box('dark',(side*.536,-.354,z),(.601,.303,.493))
            cyl('metal',(side*.935,-.333,z),Z,.132,.52,12)
    export('under')

shell()
cockpit()
lamps()
pilot()
service_doors()
partition()
export('cab')
bogie()
underframe()
