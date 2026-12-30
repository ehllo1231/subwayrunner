"""Original first person running kit. Blender 4.5 --background --python tools/runner.py.
Y up, -Z forward, all joints in metres. The positive-X side is mirrored at runtime.
The mesh pieces share local pivots with the two-bone solver in runner_body.gd.
"""
from pathlib import Path
from math import cos, sin, pi, sqrt, copysign, exp, radians
import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = Path(__file__).resolve().parent.parent/'runner'
OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
V, F, M, library = [], [], [], {}
TAU = pi*2


def face(key, ids):
    F.append(tuple(ids))
    M.append(key)


def skin(key, rows, closed=False, caps=True):
    base = len(V)
    n = len(rows[0])
    for row in rows:
        V.extend(row)
    for k in range(len(rows)-1+int(closed)):
        a = base+k*n
        b = base+((k+1)%len(rows))*n
        for i in range(n):
            j=(i+1)%n
            face(key(i,k) if callable(key) else key, [a+i,a+j,b+j,b+i])
    if not closed and caps:
        face(key(0,0) if callable(key) else key, range(base+n-1,base-1,-1))
        face(key(0,len(rows)-2) if callable(key) else key, range(len(V)-n,len(V)))


def power(x, p):
    return copysign(abs(x)**p, x)


def profile(key, rings, n=32, shape=1., cloth=0., axis=1, smooth=False):
    """Cross-sections (axis position, x radius, depth radius, dx, dz).
    Uneven lateral folds vary across the circumference instead of forming rings.
    """
    sections=[]
    for k, (y,w,d,*offset) in enumerate(rings):
        ox,oz=(offset or [0,0])
        row=[]
        for i in range(n):
            a=TAU*i/n
            ripple=cloth*(.58*sin(5*a+y*67)+.32*cos(8*a-y*27)+.6*sin(k*2+a*2.))
            rise=cloth*(.45*cos(3*a+k*2.84)+.55*sin(2*a+k*.96))
            x=ox+(w+ripple)*power(cos(a),shape)
            z=oz+(d+ripple)*power(sin(a),shape)
            row.append((x,y+rise,z) if axis==1 else (x,z,y+rise))
        sections.append(row)
    if smooth:
        # A single cubic subdivision of cloth contours keeps the asymmetry
        # of the folds, with soft tips instead of sharp triangles.
        detailed=[]
        for k in range(len(sections)-1):
            a,b,c,d=[sections[min(max(i,0),len(sections)-1)] for i in (k-1,k,k+1,k+2)]
            detailed.append(b)
            detailed.append([tuple((9*(x+y)-s-t)/16 for s,x,y,t in zip(*ring))
                             for ring in zip(a,b,c,d)])
        detailed.append(sections[-1])
        skin((lambda i,k:key(i,k//2)) if callable(key) else key,detailed)
    else:
        skin(key,sections)


def curve(points, detail=4):
    pts=list(map(Vector,points))
    result=[pts[0]]
    for i in range(1,len(pts)-1):
        a=pts[i-1].lerp(pts[i],.52)
        b=pts[i].lerp(pts[i+1],.48)
        for j in range(detail):
            t=j/(detail-1)
            result.append(a*(1-t)**2 + pts[i]*2*t*(1-t) + b*t*t)
    return result+[pts[-1]]


def tube(key, points, radius, n=8, smooth=False, oval=1.):
    if smooth and type(radius) in (list,tuple):
        radius=[p.x for p in curve([(r,0,0) for r in radius])]
    p=curve(points) if smooth else list(map(Vector,points))
    rings=[]
    u=None
    for j,q in enumerate(p):
        axis=(p[min(j+1,len(p)-1)]-p[max(j-1,0)]).normalized()
        if u is None:
            u=Vector((1,0,0)) if abs(axis.x)<.81 else Vector((0,0,1))
        u=(u-axis*axis.dot(u)).normalized()
        v=axis.cross(u)
        r=radius[j] if type(radius) in [list,tuple] else radius
        rings.append([q+r*(u*cos(TAU*i/n)+v*oval*sin(TAU*i/n)) for i in range(n)])
    skin(key, rings)


def ring(key, center, radii, r, n=28, shape=1.):
    x,y,z=center
    rx,rz=radii
    rows=[]
    for j in range(n):
        a=j*TAU/n
        rows.append([(x+(rx+r*cos(k*TAU/8))*power(cos(a),shape), y+r*sin(k*TAU/8),
                      z+(rz+r*cos(k*TAU/8))*power(sin(a),shape)) for k in range(8)])
    skin(key,rows,True,False)


def export(name, target=None, detail=None):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([(x,-z,y) for x,y,z in V],[],F)
    keys=list(dict.fromkeys(M))
    for key in keys:
        if key not in library:
            library[key]=bpy.data.materials.new(key)
        mesh.materials.append(library[key])
    for poly,key in zip(mesh.polygons,M):
        poly.material_index=keys.index(key)
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.normal_update()
    uv=bm.loops.layers.uv.new("Fabric")
    for f in bm.faces:
        f.smooth=True
        a=max(range(3),key=lambda j: abs(f.normal[j]))
        for loop in f.loops:
            x,y,z=loop.vert.co
            loop[uv].uv=((-y,z),(x,z),(-y,x))[a]
    for e in bm.edges:
        e.smooth=e.is_manifold and (target is not None or e.calc_face_angle(2)<1.25)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    # Short-range occlusion for the fine seams, laces and knuckles.
    tree=BVHTree.FromPolygons([v.co for v in mesh.vertices],[p.vertices[:] for p in mesh.polygons])
    ao=mesh.color_attributes.new(name='Ambient',type='FLOAT_COLOR',domain='POINT')
    rays=32 if target is not None else 20
    hemisphere=[Vector((sqrt((i+.5)/rays)*cos(2.39996*i),sqrt((i+.5)/rays)*sin(2.39996*i),
                        sqrt(1-(i+.5)/rays))) for i in range(rays)]
    for v in mesh.vertices:
        q=v.normal.to_track_quat('Z','Y')
        cover=0
        for ray in hemisphere:
            hit=tree.ray_cast(v.co+.00013*v.normal,q@ray,.048)[3]
            if hit is not None:
                cover+=1-hit/.048
        shade=max(.21,1-.95*cover/rays)
        if detail is not None:
            blush,edge=detail[v.index]
            ao.data[v.index].color=(shade,blush,edge,1)
        else:
            ao.data[v.index].color=(shade,shade,shade,1)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    if target is not None:
        assert len(mesh.vertices)==len(target)
        obj.shape_key_add(name="Basis")
        curl=obj.shape_key_add(name="Curl")
        for i,(x,y,z) in enumerate(target):
            curl.data[i].co=(x,-z,y)
        curl.value=0
    print(name,len(mesh.loop_triangles))
    V.clear()
    F.clear()
    M.clear()


def cotton(rings,folds,n=56,rib=lambda k:False,material="shell",joint=None):
    """Fitted cotton through shoulder, elbow and wrist. Folds are local arcs,
    each with its own bias and pinch. Coordinates in metres, angle in radians.
    """
    rows=[]
    for k in range(len(rings)-1):
        a,b,c,d=[rings[max(0,min(j,len(rings)-1))] for j in (k-1,k,k+1,k+2)]
        steps=max(2,int(abs(c[0]-b[0])/.008))
        for j in range(steps):
            t=j/steps
            y,w,r=[q+.5*t*((s-p)+t*(2*p-5*q+4*s-u+t*(-p+3*q-3*s+u))) for p,q,s,u in zip(a,b,c,d)]
            y=b[0]*(1.-t)+c[0]*t
            # Both rigid halves ease into the same rounded elbow. Their
            # radii differ by a fraction of a millimetre to prevent flicker.
            if joint:
                anchor,direction,rad=joint
                dist=(y-anchor)*direction
                if dist>=0.:
                    w=r=sqrt(max(.002**2,rad*rad-dist*dist))
            row=[]
            for i in range(n):
                z=TAU*i/n
                stretch=.27 if rib(k) else 1.
                if joint:
                    stretch*=min(1.,max(0.,-dist/.057))**1.35
                bulge=.0019*sin(5*z+11*y)+.00125*cos(9*z-8*y)+.00055*cos(16*z+19*y)
                for mid,angle,tilt,depth,spread in folds:
                    h=(y-mid-tilt*sin(z-angle)+.004*cos(3*z+.5))/spread
                    bulge+=depth*(exp(-h*h)-.68*exp(-1.7*(h-.97)**2))*exp(1.21*(cos(z-angle)-1))
                rise=stretch*(.0016*cos(z*3+23*y)+.00098*cos(2*z+y*9))
                curve=1.-.03*stretch
                row.append(((w+stretch*bulge)*power(cos(z),curve),y+rise,
                            (r+stretch*bulge)*power(sin(z),curve)))
            rows.append((rib(k),row))
    rows.append((rib(len(rings)-2),[(x,rings[-1][0],z) for x,y,z in rows[-1][1]]))
    skin(lambda i,k:'rib' if rows[k][0] else material,[p[1] for p in rows])


def shirt():
    cotton([(-.078,.174,.115),(-.072,.18,.119),(-.037,.18,.118),
            (-.034,.179,.117),(-.028,.185,.121),(-.013,.195,.13),
            (.021,.191,.126),(.087,.184,.121),(.154,.18,.118),(.24,.179,.119),
            (.298,.191,.131),(.355,.201,.143),(.419,.207,.14),(.46,.197,.126),
            (.487,.176,.112),(.509,.139,.095),(.523,.116,.083),
            (.525,.109,.08),(.53,.105,.078),(.54,.099,.075),(.544,.091,.069)],
           [(-.006,-1.3,.036,.008,.017),(.026,2.7,-.024,.006,.021),
            (.054,-2.1,.043,.006,.019),(.14,-.55,-.082,.005,.031),
            (.235,3.14,.088,.007,.042),(.39,-1.9,.058,.004,.028),
            (.412,-.47,-.062,.007,.026),(.422,-2.77,.037,.005,.025),
            (.473,-1.6,-.029,.003,.016)],72,lambda k:k<=2 or k>=17)
    export('Shirt')


def trousers():
    profile('pants',[(-.116,.103,.05),(-.094,.148,.092),(-.053,.16,.108),
                     (.012,.169,.109),(.076,.167,.113),(.105,.151,.103)],32,.93,.003)
    export('Hip')
    rings=[(.080,.043,.052),(.046,.074,.091),(.0,.080,.103),(-.056,.083,.107),
           (-.118,.086,.102),(-.188,.08,.094),(-.236,.077,.091),
           (-.281,.073,.089),(-.309,.072,.084),(-.331,.069,.082),
           (-.344,.07,.085),(-.373,.068,.082),(-.398,.065,.079),
           (-.423,.063,.075),(-.452,.055,.066),(-.481,.028,.036)]
    cotton(rings,[(-.155,-1.57,-.066,.003,.024),(-.316,-.6,-.035,.003,.014),
                  (-.344,-2.41,.035,.005,.014),(-.412,.6,-.023,.004,.013)],32,material="pants")
    export('Thigh')
    rings=[(.057,.034,.045),(.026,.059,.069),(0,.063,.078),
           (-.043,.061,.077),(-.062,.064,.078),(-.091,.063,.074),
           (-.151,.066,.077),(-.189,.065,.078),(-.23,.062,.073),
           (-.276,.059,.066),(-.307,.057,.064),(-.322,.056,.062),
           (-.34,.055,.060),(-.355,.052,.058),(-.372,.05,.055),
           (-.387,.048,.054),(-.39,.047,.053)]
    cotton(rings,[(-.063,-2.6,.046,.005,.013),(-.088,-1.3,-.032,.004,.017),
                  (-.308,-.2,-.041,.005,.014),(-.347,-1.4,.027,.005,.013)],32,material="pants")
    profile('sock',[(-.358,.039,.048),(-.416,.036,.041),(-.453,.033,.044)])
    export('Shin')


def arms():
    cotton([(.07,.034,.04),(.053,.059,.065),(.02,.076,.081),
            (-.031,.082,.083),(-.10,.077,.076),(-.151,.073,.075),
            (-.198,.071,.074),(-.232,.07,.071),(-.261,.066,.069),
            (-.297,.064,.065),(-.316,.064,.064),(-.345,.057,.057),(-.367,.039,.039),
            (-.376,.022,.022),(-.379,.011,.011),(-.380,.005,.005)],
           [(-.065,-.7,.068,.004,.026),(-.12,-2.66,-.052,.007,.02),
            (-.18,-.81,-.047,.005,.016),(-.242,-2.89,-.046,.006,.019),
            (-.257,-1.51,.022,.007,.015),(-.286,-1.1,-.017,.006,.015)],48,joint=(-.316,-1.,.06425))
    export('Upper')
    cotton([(.0637,.004,.004),(.063,.01,.01),(.06,.022,.022),(.05,.039,.039),
            (.042,.048,.048),(.015,.062,.062),(0.,.06385,.06385),
            (-.037,.063,.065),(-.058,.062,.064),(-.099,.063,.065),
            (-.136,.059,.061),(-.157,.057,.061),(-.177,.056,.060),
            (-.191,.056,.059),(-.198,.052,.055),(-.205,.043,.046),
            (-.207,.042,.045),(-.213,.039,.042),(-.233,.035,.039),
            (-.247,.033,.037),(-.251,.033,.037),(-.253,.031,.035)],
           [(-.021,-.74,.03,.005,.016),(-.045,-1.75,-.045,.005,.013),
            (-.026,-2.91,.016,.005,.017),(-.131,-1.12,.058,.004,.013),
            (-.137,-1.86,-.036,.006,.018),(-.155,-1.2,.028,.004,.011),
            (-.17,-2.65,-.024,.005,.011),(-.18,-1.36,.014,.004,.01),
            (-.162,1.06,.039,.006,.019)],56,lambda k:k>=15,joint=(0.,1.,.06385))
    export('Sleeve')


# The hand is one connected, all-quad surface from the wrist to the nails.
# The two poses use the very same topology. Construction coordinates are mm.
def anatomy(curl):
    pts,polys,mats,channels=[],[],[],[]
    def v(p,warm=.21,edge=0.):
        pts.append(Vector(p))
        channels.append((min(warm,1.),edge))
        return len(pts)-1
    def quad(indices,key='skin'):
        polys.append(indices)
        mats.append(key)
    def join(a,b,key=lambda i:'skin'):
        assert len(a)==len(b)
        for i in range(len(a)):
            j=(i+1)%len(a)
            quad((a[i],a[j],b[j],b[i]),key(i))
    def gauss(t):
        return exp(-t*t)
    def unit(x):
        return Vector(x).normalized()

    # Distal knuckles, from index to little finger. The middle knuckle
    # projects both towards the back of the hand and towards the fingertips.
    span=[-41,-19.4,1.4,21,39]
    bases=[83.,88.,84.,75.]
    depth=[2.2,2.8,1.3,-1.8]
    # axial position, wrist half width on thumb / little side, dorsal height,
    # palm thickness, metacarpal arch weight
    specs=[(-35,15,16,10,11,0.),(-24,21.4,22.2,15.3,14.8,0.),
           (-12,26,27,18.6,17.7,0.),(-3,28,28,18.25,17.4,0.),
           (0,28,28,18,16.5,0.),(2.5,28,28,18,17.5,.01),
           (5.5,28.9,29,17.8,16.8,.02),(9,30,30,17.5,17,.06),
           (14,31.4,32.1,17.5,16.9,.08),(27,34,35,17,16,.12),
           (42,37,37.8,16,14.1,.23),(54,39.7,39.5,15.6,12.9,.28),
           (63,41.7,40.9,15.8,13.5,.36),(70,43,41.6,16.6,14.3,.6),
           (75,43.8,42.4,17.3,14.2,.82),(80,43.8,42.3,16.7,13.7,1.)]
    rings=[]
    for k,(y,r0,r1,back,palm,arch) in enumerate(specs):
        loop=[None]*40
        for j in range(17):
            u=j/8.-1.
            f=min(3,j//4)
            local=(j%4)*.25 if j<16 else 1.
            z=(r0 if u<0 else r1)*u*.942
            z=z*(1-arch)+(span[f]*(1-local)+span[f+1]*local)*arch
            lobes=.5-.5*cos(j*pi/2)
            facet=(1.-(.936*abs(u))**3)**.42
            t=min(3.,max(0.,(j-2)/4.))
            a=min(2,int(t))
            blend=t-a
            yj=y+arch*(bases[a]*(1-blend)+bases[a+1]*blend-80.)
            dx=arch*(depth[a]*(1-blend)+depth[a+1]*blend)
            # Dorsal tendons and knuckles, opposed thenar and hypothenar pads.
            sinew=gauss((y-55)/25)*(.63*cos((j-2)*pi/2+.6*(55-y)/35))
            knuckle=gauss((y-76)/10)*1.8*(lobes-.45)
            dome=back*facet+dx*.76+sinew+knuckle
            thenar=gauss((y-33)/24)*gauss((u+.55)/.38)
            hypothenar=gauss((y-36)/28)*gauss((u-.66)/.48)
            bowl=-palm*facet-8.5*thenar-3.6*hypothenar+dx*.35
            bowl+=2.35*gauss((y-46)/22)*gauss((u-.03)/.49)
            # Hand flexion creases are modelled depressions, not dark lines.
            life=gauss((u+.08+.00035*(y-27)**2)/.067)*gauss((y-34)/24)
            palm_fold=gauss((y-55-6*u)/3.6)+gauss((y-66+7*u)/3.)*.7
            bowl+=.78*life+.56*palm_fold
            wrist=.45*gauss(y/3.1)
            blush=.11+.37*gauss((y-78)/11)*lobes+.07*arch
            # Skip vertices in the thumb socket. Its boundary has 20 edges.
            loop[j]=v((dome,-yj,z),blush)
            q=36-j
            loop[q]=v((bowl,-yj,z),.22+.22*(thenar+hypothenar)+.24*life+.13*palm_fold+wrist)
        for j in [16,36]:
            p=pts[loop[j]]
            q=pts[loop[(j+4)%40]]
            for n in range(1,4):
                a=n/4
                mid=p.lerp(q,a)
                mid.z+=(1 if j==16 else -1)*sin(a*pi)*(2.7+.38*arch)
                loop[j+n]=v(mid,.24+.1*arch)
        if rings:
            for j in range(40):
                if 8<k<=12 and 32<=j<38:
                    continue
                m=(j+1)%40
                quad((rings[-1][j],rings[-1][m],loop[m],loop[j]))
        rings.append(loop)
    # Close the end hidden inside the sweatshirt cuff.
    centre=v((0,35,0))
    for j in range(0,40,2):
        quad((rings[0][j],rings[0][j+1],rings[0][(j+2)%40],centre))
    socket=rings[8][32:38]+[rings[k][38] for k in range(8,12)]+list(reversed(rings[12][33:39]))+[rings[k][32] for k in (12,11,10,9)]
    rim=rings[-1]
    webs=[]
    for j in range(5):
        if j==0: webs.append([0,39,38,37,36])
        elif j==4: webs.append([16,17,18,19,20])
        else:
            start,end=rim[4*j],rim[36-4*j]
            bridge=[start]
            for i in [1,2,3]:
                pt=pts[start].lerp(pts[end],i/4)
                pt.y-=sin(i*pi/4)*4.7
                bridge.append(v(pt,.62))
            webs.append(bridge+[end])
    webs[0]=[rim[i] for i in webs[0]]
    webs[4]=[rim[i] for i in webs[4]]

    def path(loop,centre,dorsal,wide,radius,heat=.28,flat=.0,nail=0.,tip=0.,crease=0.,shift=0):
        count=len(loop)
        dest=[]
        for j in range(count):
            # Four corners of the initial finger loop sit at +/-45 degrees.
            ang=TAU*(j-shift)/count
            c,s=cos(ang),sin(ang)
            height=power(c,.90)*radius
            lateral=power(s,.94)*radius*.97
            if c>0.:
                height-=flat*radius*c*c
                if nail:
                    height+=nail*.44*max(0.,(c-.38)/.62)
                if tip:
                    height+=tip*.19*c
            else:
                height*=1.+.052*abs(c)
                height+=crease*.68*c*c
            tone=heat+.33*crease*max(-c,0.)+.094*max(-c,0.)
            edge=tip*max(0.,(c-.2)/.8)
            dest.append(v(centre+dorsal*height+wide*lateral,tone,edge))
        def key(i):
            a=TAU*(i-shift+.5)/count
            return 'nail' if cos(a)>.66 and nail>=.75 else 'skin'
        join(loop,dest,key)
        return dest
    def close_tip(loop,p):
        centre=v(p,.58)
        for j in range(0,len(loop),2):
            quad((loop[j],loop[j+1],loop[(j+2)%len(loop)],centre))
    def basis(tangent,direction):
        d=unit(direction-tangent*direction.dot(tangent))
        return d,unit(tangent.cross(d))
    def bend(loop,centre,before,after,h,radius,aim,shift):
        pre=centre-before*h
        post=centre+after*h
        for t in [0.,.14,.31,.41,.47,.515,.57,.67,.82,1.]:
            pos=pre*(1-t)**2+centre*2*(1-t)*t+post*t*t
            tangent=unit(before*(1-t)+after*t)
            d,w=basis(tangent,aim(tangent))
            crease=gauss((t-.51)/.067)
            diameter=radius*(.975+.047*gauss((t-.51)/.36)-.014*crease)
            loop=path(loop,pos,d,w,diameter,.28+.31*sin(t*pi)**2,.026,crease=crease,shift=shift)
        return loop
    def tip(loop,start,tangent,length,rad,axis,shift,h):
        d,w=basis(tangent,axis)
        # Pulp, cuticle and nail bed roll together around each fingertip.
        # The outer rim is a pale free edge. It shares vertices with the nail.
        for dist,scale,flat,nail,edge in [
            (.41,1.,.06,0.,0.),(.465,.995,.09,.25,0.),
            (.49,.984,.09,.56,0.),(.52,.995,.087,.92,0.),
            (.59,1.01,.089,1.,0.),(.68,.998,.084,1.,0.),
            (.765,.957,.058,1.,0.),(.818,.906,.042,1.,.08),
            (.846,.85,.041,1.,.75),(.866,.809,.034,1.,.98),
            (.884,.772,.03,.15,.26),(.914,.705,.042,0.,0.),
            (.956,.548,.06,0.,0.),(.986,.335,.056,0.,0.)]:
            if dist*length<h+.12: continue
            offset=-rad*.104*gauss((dist-.88)/.23)
            loop=path(loop,start+tangent*dist*length+d*offset,d,w,scale*rad,
                      .36+.27*dist,flat,nail,edge,shift=shift)
        close_tip(loop,start+tangent*length-d*.066*rad)

    for i in range(4):
        lo=4*i
        # Neighbouring digits share the whole web. They separate downstream.
        branch=(rim[lo:lo+4]+webs[i+1][:-1]+[rim[32-lo+n] for n in range(4)]+webs[i][4:0:-1])
        length1,length2,length3=[(39,22.5,18.6),(42,25.4,20.1),(39,24.1,18.9),(32,18.4,16.5)][i]
        a,b,c=[(12,25,11),(15,28,14),(19,34,17),(22,41,20)][i]
        u,v1,w=[(61,78,39),(67,83,45),(70,86,48),(72,87,51)][i]
        a,b,c=[radians(x+curl*(y-x)) for x,y in zip((a,b,c),(u,v1,w))]
        splay=([-3.4,-.7,1.3,3.35][i]*(1-curl)+[1.25,-.55,-3.8,-7.6][i]*curl)/(length1+length2+length3)
        d1,d2,d3=[unit((-sin(t),-cos(t),splay)) for t in (a,a+b,a+b+c)]
        def aim(tangent):
            return unit((-tangent.y,tangent.x,0))
        p0=Vector((depth[i]+2.*curl,-bases[i]-9.*curl,(span[i]+span[i+1])*.5))
        p1=p0+d1*length1
        p2=p1+d2*length2
        r=[9.76,9.86,9.24,8.16][i]
        d,w=basis(d1,aim(d1))
        for dist,scale in [(10.6,1.035),(15,1.021),(19,.984)]:
            branch=path(branch,p0+d1*dist,d,w,r*scale,.31,.02,shift=2)
        h1=min(12.3,.543*length2)
        h2=min(.374*length2,.375*length3)
        branch=bend(branch,p1,d1,d2,h1,r*.969,aim,2)
        d,w=basis(d2,aim(d2))
        branch=path(branch,p1+d2*((h1+length2-h2)*.5),d,w,r*.873,.27,.035,shift=2)
        branch=bend(branch,p2,d2,d3,h2,r*.824,aim,2)
        tip(branch,p2,d3,length3,r*.812,aim(d3),2,h2)

    # Opposable thumb. The broad socket merges into a sculpted thenar pad
    # before narrowing down through the two phalanges and rotating the nail.
    start=Vector((-13.,-32.,-24.))
    mcp=Vector((-23.-5*curl,-56.,-43.-2*curl))
    ip=Vector((-34.-14*curl,-78.+5*curl,-47.-3*curl))
    end=Vector((-43.-19*curl,-97.+11*curl,-37.-4*curl))
    a,b,c=unit(mcp-start),unit(ip-mcp),unit(end-ip)
    def thumb(tangent):
        return unit((-.69,.1,-.78))
    d,w=basis(a,thumb(a))
    # Fit all 20 edges of the socket to the anatomical reference frame.
    def align(order):
        return sum((pts[p]-start-16*(d*cos(i*TAU/20)+w*sin(i*TAU/20))).length_squared for i,p in enumerate(order))
    if not curl:
        candidates=[(q,j) for q in [1,-1] for j in range(20)]
        anatomy.fit=min(candidates,key=lambda par:align([socket[(i*par[0]+par[1])%20] for i in range(20)]))
    q,j=anatomy.fit
    branch=[socket[(i*q+j)%20] for i in range(20)]
    for dist,size in [(9.,15.8),(15.8,14.1),(21.,13.4)]:
        branch=path(branch,start+a*dist,d,w,size,.42)
    branch=bend(branch,mcp,a,b,9.2,11.95,thumb,0)
    d,w=basis(b,thumb(b))
    branch=path(branch,mcp+b*12.6,d,w,10.9,.39,.035)
    branch=bend(branch,ip,b,c,8.15,10.15,thumb,0)
    tip(branch,ip,c,(end-ip).length,9.7,thumb(c),0,8.15)
    keep=sorted(set(i for f in polys for i in f))
    reverse=dict((j,i) for i,j in enumerate(keep))
    return [pts[i] for i in keep],[tuple(reverse[j] for j in f) for f in polys],mats,[channels[i] for i in keep]


def hand():
    import numpy as np
    rest,faces,slots,detail=anatomy(0.)
    curled,other,second,_=anatomy(1.)
    assert faces==other and slots==second
    # One common Catmull-Clark subdivision. Sharing the weights for both
    # poses prevents changes of index or tiny seams around the finger webs.
    data=np.hstack([np.array(rest),np.array(curled),np.array(detail)])
    corners=[[] for _ in rest]
    near=[[] for _ in rest]
    edges={}
    for j,poly in enumerate(faces):
        for a,b in zip(poly,poly[1:]+poly[:1]):
            e=tuple(sorted((a,b)))
            edges.setdefault(e,[]).append(j)
            corners[a].append(j)
    index={}
    for edge,adj in edges.items():
        assert len(adj)==2, (edge,adj)
        a,b=edge
        near[a].append(b)
        near[b].append(a)
        index[edge]=len(data)+len(index)
    # Redistribute the socket and finger web junctions to avoid stretching a
    # single crease where the circumferential loops turn into side branches.
    for repeat in range(5):
        temp=data.copy()
        for i,d in enumerate(data):
            x,y,z=d[:3]
            weight=0.
            if -69.<y<-12. and z<-9. and x<1.:
                weight=.58
            elif -100.<y<-70. and x<-3.:
                weight=.44
            if weight:
                temp[i,:6]=(1.-weight)*d[:6]+weight*data[near[i],:6].mean(axis=0)
        data=temp
    face_pts=data[faces,:].mean(axis=1)
    mid=[(data[a]+data[b]+face_pts[adj[0]]+face_pts[adj[1]])*.25 for (a,b),adj in edges.items()]
    smooth=[]
    for i,d in enumerate(data):
        n=len(corners[i])
        smooth.append((face_pts[corners[i]].mean(axis=0)+data[near[i]].mean(axis=0)+d*(n-2))/n)
    base=len(data)+len(mid)
    coords=np.vstack([smooth,mid,face_pts])
    for j,poly in enumerate(faces):
        for k,i in enumerate(poly):
            a=index[tuple(sorted((i,poly[(k+1)%4])))]
            b=index[tuple(sorted((i,poly[k-1])))]
            face(slots[j],(i,a,base+j,b))
    V.extend(coords[:,:3]*.001)
    export('Hand',coords[:,3:6]*.001,coords[:,6:])


def shoes():
    # A curved runner last, toe spring, segmented tread and two-density foam.
    # z, width, lateral offset, sole base height, upper height.
    stations=[(-.204,.012,-.014,-.062,-.026),(-.198,.035,-.011,-.070,-.015),
              (-.18,.049,-.006,-.082,-.003),(-.156,.055,-.002,-.089,.005),
              (-.121,.058,.002,-.092,.012),(-.094,.056,.005,-.092,.021),
              (-.066,.051,.005,-.091,.035),(-.039,.047,.004,-.087,.048),
              (-.014,.045,.003,-.085,.046),(.014,.046,.002,-.09,.034),
              (.047,.046,0,-.092,.03),(.066,.043,0,-.085,.032),
              (.079,.033,0,-.077,.029),(.085,.014,0,-.066,.012)]
    def layer(key,b,t,lateral,shape):
        sec=[]
        for z,w,dx,base,h in stations:
            low=base+b
            high=h if t is None else base+t
            sec.append((z,w*lateral,(high-low)*.5,dx,(low+high)*.5))
        profile(key,sec,24,shape,axis=2)
    layer('outsole',0,.014,1.02,.34)
    layer('foam',.008,.036,1.027,.37)
    layer('sole',.021,.039,1.013,.42)
    layer(lambda i,k:'suede' if k>=10 else ('weld' if k<2 or i>10 else 'mesh'),.028,None,.966,.70)
    for j in (2,3,4,5,6,8,9,10,11):
        z,w,x,h,_=stations[j]
        for s in [-1,1]:
            tube('outsole',[(x+s*.004,h,z),(x+s*w*.86,h+.002,z+.006)],.006,7,oval=.80)
    profile('mesh',[(-.087,.032,.009,.003,.011),(-.049,.034,.013,.003,.034),
                    (-.026,.033,.013,.002,.045),(-.014,.034,.012,.002,.049),
                    (-.008,.026,.007,.002,.049)],20,.61,axis=2)
    ring('suede',(0,.024,.016),(.041,.052),.007,32)
    for s in [-1,1]:
        def patch(key,arr,r):
            tube(key,[(x*s,y,z) for x,y,z in arr],r,9,True)
        patch('weld',[(.038,-.033,-.188),(.056,-.027,-.15),
                      (.058,-.032,-.107),(.053,-.027,-.062),
                      (.046,-.021,-.022),(.046,-.023,.05),(.034,-.017,.075)],.0048)
        patch('suede',[(.026,.015,-.112),(.033,.023,-.076),
                      (.032,.039,-.043),(.029,.044,-.026)],.0066)
    for i in range(5):
        za=-.113+.0185*i
        ya=.016+.0083*i
        for s in [-1,1]:
            ring('binding',(.026*s,ya,za),(.0044,.0044),.0016,12)
            tube('offwhite',[(s*.027,ya+.002,za),(s*.012,ya+.007,za+.003),
                             (-s*.009,ya+.010,za+.012),(-s*.026,ya+.008,za+.019)],.0026,7,True)
    for s in [-1,1]:
        tube('offwhite',[(0,.058,-.027),(.02*s,.06,-.025),(.037*s,.059,-.043),
                          (.038*s,.062,-.061),(0,.062,-.032)],.0023,7,True)
        tube('offwhite',[(0,.059,-.031),(.021*s,.062,-.049),(.031*s,.021,-.091)],.002,7,True)
    export('Foot')


shirt()
trousers()
arms()
hand()
shoes()
bpy.ops.export_scene.gltf(filepath=str(OUT/'kit.glb'),export_format='GLB',export_normals=True,
    export_texcoords=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True,
    export_morph=True,export_morph_normal=True,export_animations=False)

