"""Original carriage modules in metres. Blender 4.5, no external assets needed."""
import bpy, bmesh
from math import cos, sin, pi, sqrt, radians
from mathutils import Vector
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'train'
out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
def init():
    global bm,keys
    bm=bmesh.new()
    keys=[]
def v(x,y,z):
    return bm.verts.new((x,-z,y))
def f(mat,verts):
    q=bm.faces.new(verts)
    if mat not in keys: keys.append(mat)
    q.material_index=keys.index(mat)
    return q
def link(m,a,b):
    for i in range(len(a)): f(m,[a[i-1],b[i-1],b[i],a[i]])
def box(m,x,y,z,w,h,d,r=0,tilt=0):
    p=[v(x+a*cos(tilt)-b*sin(tilt),y+a*sin(tilt)+b*cos(tilt),z+c) for a in (-w/2,w/2) for b in (-h/2,h/2) for c in (-d/2,d/2)]
    for I in ((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)):
        f(m,[p[i] for i in I])
    if r: bmesh.ops.bevel(bm,geom=list({e for x in p for e in x.link_edges}),offset=r,segments=3,affect='EDGES',material=keys.index(m),clamp_overlap=True)
def tube(m,ps,r,n=12,loop=False):
    pts=list(map(Vector,ps))
    up=Vector((0,0,1))
    rings=[]
    for i,p in enumerate(pts):
        a=pts[(i+1)%len(pts)] if i+1<len(pts) or loop else p
        b=pts[i-1] if i or loop else p
        norm=(a-b).normalized()
        if abs(up.dot(norm))>.985: up=Vector((1,0,0))
        cross=norm.cross(up).normalized()
        up=cross.cross(norm).normalized()
        rings.append([v(*(p+r*(up*cos(k*2*pi/n)+cross*sin(k*2*pi/n)))) for k in range(n)])
        if i: link(m,rings[-2],rings[-1])
    if loop:link(m,rings[-1],rings[0])
    else:f(m,rings[0][::-1]);f(m,rings[-1])
def rail(m,a,b,r,n=12):tube(m,[a,b],r,n)
def fillet(x,y,z,w,h,r,n=6):
    return [v(x,y+b*(h/2-r)+r*sin(t),z+a*(w/2-r)+r*cos(t)) for j,(a,b) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))) for i in range(n+1) for t in [(j+i/n)*pi/2]]
def rim(m,x1,x2,y,z,w,h,r,t=0):
    p=fillet(x1,y,z,w,h,r)
    q=fillet(x2,y,z,w,h,r)
    link(m,p,q)
    if t:
        a=fillet(x1,y,z,w-2*t,h-2*t,r-t)
        b=fillet(x2,y,z,w-2*t,h-2*t,r-t)
        link(m,a,p);link(m,b,q);link(m,a,b)
    else: f(m,p);f(m,q[::-1])
def profile(m,ps,z,d):
    a=[v(x,y,z-d/2) for x,y in ps]
    b=[v(x,y,z+d/2) for x,y in ps]
    link(m,a,b);f(m,a);f(m,b[::-1])
def save(name):
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    for q in bm.faces: q.smooth=True
    for e in bm.edges:e.smooth=e.is_manifold and e.calc_face_angle(2)<.93
    mesh=bpy.data.meshes.new(name)
    for k in keys: mesh.materials.append(bpy.data.materials.get(k) or bpy.data.materials.new(k))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    print('Module',name,len(mesh.loop_triangles),keys)
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,export_format='GLB',export_animations=False,export_texcoords=False)
def shell(z,w,b,t):
    box('ivory',1.48,(b+t)*.5,z,.12,t-b,w)
    box('alloy',1.55,(b+t)*.5,z,.02,t-b,w)
    for low,high in ((.74,.91),(2.112,2.202)):
        a,c=max(low,b),min(high,t)
        if c>a:box('band',1.561,(a+c)/2,z,.004,c-a,w)
    if b==0:
        box('skirt',1.412,.06,z,.018,.12,w)
        box('trim',1.397,.028,z,.029,.025,w,.004)
        for j in range(4):box('alloy',1.562,.18+.112*j,z,.01,.038,w,.004)
def glass(z,w):
    h=.864
    y=1.364
    shell(z,w,0,y-h/2)
    shell(z,w,y+h/2,2.29)
    for s in (-1,1):shell(z+s*(w/2-.061),.122,y-h/2,y+h/2)
    rim('ivory',1.411,1.53,y,z,w-.025,h+.118,.108,.081)
    rim('rubber',1.417,1.568,y,z,w-.163,h-.039,.09,.041)
    rim('trim',1.396,1.431,y,z,w-.064,h+.056,.119,.048)
    rim('alloy',1.393,1.412,y,z,w-.104,h+.016,.099,.012)
    rim('glass',1.501,1.506,y,z,w-.22,h-.10,.05)
    rim('rubber',1.551,1.565,y,z,w-.081,h+.048,.115,.068)
def seat(n):
    w=3.59 if n==7 else 1.625
    glass(0,w)
    span=.456 if n==7 else .443
    d=n*span
    box('dark',1.241,.333,0,.373,.178,d+.05,.038)
    box('trim',1.165,.363,0,.522,.076,d+.048,.022)
    box('alloy',1.375,.588,0,.071,.66,d+.02,.028,-.135)
    cloth='ocean' if n==7 else 'leather'
    # Superelliptic upholstery with a rounded welt. Each cushion keeps its own border.
    def power(t,k): return (1 if t>0 else -1)*abs(t)**k
    def pad(x,y,z,w,h,d,tilt,base):
        rings=[]
        for t in [-.998,-.981,-.941,-.84,-.65,-.34,0,.34,.65,.84,.941,.981,.998]:
            scale=(1-abs(t)**6)**(1/6)
            ring=[]
            for j in range(32):
                a=j*pi/16
                xx=w*.5*scale*power(cos(a),.5)
                yy=h*.5*scale*power(sin(a),.5)
                if base and yy>0:yy-=.009*cos(t*pi*.5)**2*max(0,1-abs(xx)*5)
                if not base and xx<0:xx+=.014*cos(t*pi*.5)**2*max(0,1-abs(yy)*4)
                ring.append(v(x+xx*cos(tilt)-yy*sin(tilt),y+xx*sin(tilt)+yy*cos(tilt),z+t*d*.5))
            if rings:link(cloth,rings[-1],ring)
            rings.append(ring)
        f(cloth,rings[0]);f(cloth,rings[-1][::-1])
    box(cloth,1.281,.673,0,.082,.398,d-.045,.024,-.139)
    for i in range(n):
        z=(i-(n-1)*.5)*span
        pad(1.117,.44,z,.479,.123,span-.002,-.062,True)
        pad(1.245,.691,z,.151,.478,span-.002,-.148,False)
        box('shadow',1.279,.229,z,.224,.067,.05,.014)
    for s in (-1,1):
        z=s*(d*.5+.032)
        for x in [.956,1.24]:
            rail('trim',(x,.325,z),(x,.751,z),.022)
        box('ivory',1.16,.573,z,.381,.338,.049,.022)
        tube('chrome',[(1.395,.769,z),(1.032,.769,z),(.973,.755,z),(.928,.711,z),(.911,.648,z),(.911,.442,z),(.932,.397,z),(.987,.376,z),(1.32,.376,z)],.018)
        tube('chrome',[(1.332,.298,z),(1.19,.298,z),(1.115,.243,z),(1.054,.175,z),(1.047,.104,z),(1.047,.012,z)],.021)
        rail('trim',(1.047,0,z),(1.047,.032,z),.048)
        tube('chrome',[(.946,.69,z),(.933,.873,z),(.841,1.213,z),(.779,1.478,z),(.766,1.64,z),(.77,1.932,z),(.77,2.035,z),(.792,2.09,z),(.919,2.289,z)],.019)
        for y in (1.865,1.95): rail('trim',(.77,y,z),(.77,y+.044,z),.027)
    # Cantilever luggage rack with tubular polished slats.
    for j in range(8):
        x=.895+j*.068
        rail('chrome',(x,1.789,-d/2),(x,1.789,d/2),.011,10)
    for j in range(4 if n==7 else 2):
        z=(j/(3 if n==7 else 1)-.5)*d
        box('trim',1.389,1.997,z,.09,.102,.073,.017)
        rail('chrome',(1.345,1.741,z),(1.345,2.021,z),.013)
        tube('trim',[(1.412,1.76,z),(.919,1.76,z),(.879,1.792,z),(.88,1.851,z),(1.425,2.028,z)],.018,12)
    rail('trim',(.878,1.809,-d/2),(.878,1.809,d/2),.027)
def doorway(opened):
    shell(0,1.36,2.018,2.29)
    for s in (-1,1):
        z=s*.672
        box('trim',1.481,1.005,z,.165,2.01,.043,.008)
        box('rubber',1.474,1.004,z,.129,2.008,.051,.007)
        box('amber',1.405,1.01,z,.017,1.999,.026,.004)
        box('trim',1.411,1.01,z+s*.042,.025,2.025,.044,.008)
        if opened:
            box('rubber',1.49,1.,s*.63,.065,1.994,.053,.01)
            box('door',1.49,1.,s*.655,.075,1.994,.035,.006)
            continue
        z=s*.322
        box('rubber',1.49,1.009,s*.009,.055,2.006,.017,.003)
        for y,h in ((.466,.912),(1.88,.256)):
            box('door',1.484,y,z,.065,h,.618,.009)
        for k in [-1,1]:
            box('door',1.484,1.337,z+.268*k,.065,.838,.083)
        rim('door',1.451,1.517,1.337,z,.562,.906,.091,.070)
        rim('rubber',1.443,1.526,1.337,z,.494,.829,.077,.029)
        rim('alloy',1.44,1.528,1.337,z,.461,.796,.059,.01)
        rim('glass',1.474,1.479,1.337,z,.448,.79,.056)
        box('trim',1.457,.076,z,.014,.098,.593,.007)
        box('amber',1.445,1.,s*.035,.016,1.984,.032)
    box('rubber',1.49,2.02,0,.148,.041,1.335,.005)
    box('ivory',1.355,2.114,0,.14,.223,1.53,.024)
    box('trim',1.275,2.112,0,.026,.19,1.433,.011)
    box('trim',1.478,.006,0,.189,.012,1.34)
    for i in range(6):box('dark',1.41+.023*i,.013,0,.007,.003,1.319)
    box('amber',1.339,.003,0,.09,.006,1.28,.0015)
    box('black',1.565,2.059,0,.019,.054,.162,.008)
    box('signal',1.578,2.059,0,.009,.033,.116,.004)
def roof():
    # 4.95m long module. Two curved coves, vents, light diffusers and roof shell.
    for s in [-1,1]:
        ps=[(s*(1.24+.32*cos(pi*i/32)),2.29+.32*sin(pi*i/32)) for i in range(17)]
        profile('alloy',ps+[(s*1.22,2.255),(s*1.56,2.255)],0,4.95)
        profile('ivory',[(s*1.42,2.036),(s*1.4,2.10),(s*1.22,2.212),(s*1.05,2.251),(s*.89,2.253),(s*.89,2.39),(s*1.42,2.39)],0,4.95)
        for z in [-1.85625,-.61875,.61875,1.85625]:
            box('trim',s*.772,2.298,z,.241,.117,1.236,.014)
            box('diffuser',s*.772,2.227,z,.196,.071,1.222,.024)
            for i in [-1,1]:box('milk',s*(.772+i*.056),2.192,z,.037,.002,1.21)
            box('skirt',s*.485,2.309,z,.245,.024,1.208)
            for k in range(8):box('ivory',s*(.382+k*.0293),2.292,z,.017,.035,1.187)
            for j in range(5):box('trim',s*.485,2.275,z+(j-2)*.246,.238,.011,.012)
            for x in [.638,.338,.874,1.04]:
                box('alloy',s*x,2.261,z,.016,.143,1.236,.004)
        rail('chrome',(.77*s,1.926,-2.475),(.77*s,1.926,2.475),.018)
        for z in [-1.32,1.32]:rail('chrome',(.77*s,1.926,z),(.77*s,2.065,z),.018)
        for z in [-1.32,1.32]:tube('chrome',[(.77*s,2.061,z),(.794*s,2.122,z),(.951*s,2.282,z)],.018)
        for z in [-2.215,-1.74,-1.265,-.79,-.315,.315,.79,1.265,1.74,2.215]:
            y=1.677+(.047 if abs(z)>1.7 else 0)
            rail('bronze',(.737*s,1.926,z),(.803*s,1.926,z),.028)
            for k in [-1,1]:
                box('guard' if abs(z)<1.7 else 'strap',s*.77,(1.93+y)/2,z+k*.008,.033,1.93-y,.006)
            box('bronze',s*.77,y+.008,z,.05,.056,.027,.008)
            rail('chrome',(.77*s,y+.008,z-.017),(.77*s,y+.008,z+.017),.005,8)
            tube('guard' if abs(z)<1.7 else 'strap',[(s*(.77+.064*cos(k*pi/12)),y-.068+.071*sin(k*pi/12),z) for k in range(24)],.0115,8,True)
    box('alloy',0,2.52,0,2.48,.18,4.95)
    box('ivory',0,2.38,0,2.11,.141,4.95)
    for j in range(4):
        z=(j-1.5)*1.2375
        box('ivory',0,2.308,z,.616,.059,1.229,.012)
        box('trim',0,2.296,z+.614,.622,.042,.007)
        if j==0:
            rail('trim',(0,2.262,z),(0,2.28,z),.145,40)
            for k in range(6):rail('shadow',(0,2.26-k*.001,z),(0,2.262-k*.001,z),.124-.015*k,28)
for name,make in [('saloon',lambda:seat(7)),('end_bay',lambda:seat(3)),('shut',lambda:doorway(False)),('board',lambda:doorway(True)),('arch',roof)]:
    init();make();save(name)
