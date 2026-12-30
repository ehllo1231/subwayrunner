"""Blender 4.5 station concourse modules, Y up, facing positive Z.
Use tools/hall_print.py first. Optionally pass -- gate booth ... to rebuild a subset.
"""
from math import pi, sin, cos, radians
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix

out = Path(__file__).resolve().parents[1] / 'hall'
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

def block(mat,p,d,r=0,seg=2):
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


import sys,json
from contextlib import contextmanager
atlas=json.loads((Path(__file__).parent/'hall_uv.json').read_text())

@contextmanager
def local(p=(0,0,0),yaw=0,tilt=0,roll=0):
    global pivot
    old=pivot
    pivot=old @ move(p) @ Matrix.Rotation(yaw,4,'Y') @ Matrix.Rotation(tilt,4,'X') @ Matrix.Rotation(roll,4,'Z')
    yield
    pivot=old

def face(k,x,y,z,w,h,light=False):
    label='serial' if k=='serial' else ('glow' if light else 'ink')
    if k=='arrow': label='go_front' if pivot[2][2]>0 else 'go_back'
    if label not in labels: labels.append(label)
    tex=(0,0,1,1) if k=='serial' else tuple(atlas[k])
    p=tuple(XZ @ pivot @ Vector((x+a*w,y+b*h,z)) for a,b in ((-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)))
    prints.append((labels.index(label),tex,p))

def screw(x,y,z,r=.006):
    pin('steel',(x,y,z-.001),(x,y,z+.002),r,n=12)
    pin('dark',(x,y,z+.002),(x,y,z+.0026),r*.44,n=6)

def front(name,x,y,z,w,h,depth=.042,mat='dark',light=False):
    block(mat,(x,y,z),(w+.018,h+.018,depth),.004)
    face(name,x,y,z+depth/2+.0008,w,h,light)

def cap():
    # A crowned top shell. The middle is higher than the ends under the readers.
    b=bmesh.new()
    prev=None
    for z in [-.859,-.855,-.846,-.834,-.816,-.798,-.782,-.55,-.30,0,.30,.55,.782,.798,.816,.834,.846,.855,.859]:
        h=1.091-.046*z*z
        r=.060+(.057**2-max(0.,abs(z)-.802)**2)**.5 if abs(z)<.859 else .060
        ring=[b.verts.new((x,y,z)) for x,y in [(-r,1.002),(r,1.002),(r,h),(-r,h)]]
        if prev:
            for i in range(4): b.faces.new((prev[i-1],prev[i],ring[i],ring[i-1]))
        else:b.faces.new(ring[::-1])
        prev=ring
    b.faces.new(prev)
    b.normal_update()
    part(b,'cobalt',I,.012,5)

def grip():
    # Rectangular U-profile, rolled edges, swept bends and outward-raked uprights.
    b=bmesh.new()
    path=[(.501,1.063),(.478,1.200)]
    path.extend((.445+.033*cos(k*pi/16),1.199+.033*sin(k*pi/16)) for k in range(1,9))
    path += [(-z,y) for z,y in reversed(path)]
    prev=None
    for i,(z,y) in enumerate(path):
        a,bp=path[max(0,i-1)],path[min(len(path)-1,i+1)]
        side=Vector((0,a[0]-bp[0],bp[1]-a[1])).normalized()
        ring=[b.verts.new(Vector((x,y,z))+side*h) for x,h in
              [(-.034,-.021),(.034,-.021),(.034,.021),(-.034,.021)]]
        if prev:
            for j in range(4): b.faces.new((prev[j-1],prev[j],ring[j],ring[j-1]))
        else:b.faces.new(ring[::-1])
        prev=ring
    b.faces.new(prev)
    bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
    b.normal_update()
    part(b,'cobalt',I,.007,4)
    block('navy',(0,1.232,0),(.0685,.0424,.746),.006,3)
    for z in (-.502,.502):
        block('cobalt',(0,1.082,z),(.089,.017,.077),.006,3)

def gate():
    block('rubber',(0,.025,0),(.201,.049,1.67),.009)
    block('steel',(0,.519,0),(.226,.960,1.728),.036,6)
    block('steel',(0,.968,0),(.222,.086,1.711),.011,3)
    block('dark',(0,.811,0),(.227,.003,1.64),.001)
    cap()
    grip()
    for end in (0,pi):
        suffix='front' if end==0 else 'back'
        with local(yaw=end):
            block('black',(0,.570,.865),(.147,.174,.004),.0016)
            face('arrow',0,.570,.868,.144,.165,True)
            block('rubber',(0,.743,.865),(.147,.041,.004),.002)
            face('serial',0,.905,.8655,.113,.058)
            # The central deck pitches down 3.6 degrees over the validator.
            with local((0,1.073,.668),tilt=.063):
                block('rubber',(0,0,0),(.162,.011,.249),.004,3)
                with local((0,.006,0),tilt=-pi/2):
                    face('reader',0,0,0,.155,.241)
                block('led_'+suffix,(0,.002,.143),(.065,.007,.018),.003)
                for s in (-1,1):
                    pin('steel',(s*.061,-.004,.142),(s*.061,.002,.142),.006,n=10)
            block('dark',(-.113,.568,.525),(.008,.385,.455),.003)
            block('aluminium',(-.118,.568,.525),(.009,.354,.428),.003)
            block('black',(-.124,.568,.525),(.009,.323,.396),.004)
            block('rubber',(-.133,.567,.493),(.023,.304,.325),.011,4)
            pin('dark',(-.128,.397,.332),(-.128,.741,.332),.014,n=16)
            block('dark',(-.114,.856,.128),(.003,.284,.004))
            for z in (-.70,-.47,-.22,.20,.41,.68):
                pin('dark',(-.113,.869,z),(-.115,.869,z),.007,n=12)
                pin('black',(-.115,.869,z),(-.116,.869,z),.004,n=10)
            for z in (-.677,-.1,.296,.743):
                pin('aluminium',(-.113,.138,z),(-.117,.138,z),.008,n=12)
                pin('dark',(-.117,.138,z),(-.118,.138,z),.003,n=6)
            block('dark',(-.113,.543,-.502),(.003,.385,.006))
            block('steel',(-.116,.569,-.327),(.006,.108,.045),.003)
            pin('dark',(-.119,.583,-.327),(-.121,.583,-.327),.009,n=16)

def library():
    # Separate book-return and borrower terminal to the left of four drawer stacks.
    for x,w,h,c in [(-1.451,.506,1.56,'navy'),(-.978,.424,1.811,'paint'),(.480,2.44,2.12,'paint')]:
        block('rubber',(x,.050,0),(w-.049,.1,.570),.005)
        block(c,(x,.078+h/2,0),(w,h,.632),.013,3)
    front('parcel',-1.451,1.22,.320,.400,.146,.012,'navy')
    block('rubber',(-1.451,.963,.317),(.384,.096,.036),.009)
    block('aluminium',(-1.451,.980,.337),(.351,.034,.006),.002)
    block('navy',(-1.451,.498,.319),(.399,.630,.011),.004)
    face('manual',-1.451,.576,.326,.304,.334)
    face('manual',.48,.627,.347,.341,.371)
    face('return',.48,1.913,.347,.319,.121)
    for x in (-.978,-1.451):
        pin('steel',(x+.142,.867,.317),(x+.142,.867,.331),.017,n=18)
        block('black',(x+.142,.867,.332),(.005,.019,.003))
        for j in range(5): block('slate',(x,.183+.017*j,.319),(.229,.007,.004))
    front('return',-.978,1.325,.319,.359,.163,.012,'paint')
    block('dark',(-.978,1.646,.319),(.339,.353,.037),.016)
    block('black',(-.978,1.678,.337),(.297,.149,.012),.005)
    block('steel',(-.978,1.625,.341),(.285,.026,.018),.005)
    block('dark',(.480,1.143,.317),(2.37,1.976,.015),.004)
    for col in range(4):
        x=.48+(col-1.5)*.456+(-.242 if col<2 else .242)
        for row in range(16):
            y=.236+row*.12
            block('cell',(x,y,.326),(.445,.114,.016),.003,1)
            block('dark',(x,y+.001,.334),(.290,.046,.005),.002,1)
            block('aluminium',(x,y+.016,.337),(.273,.012,.005),.002,1)
            pin('green_led' if (row+col)%5==0 else 'steel',(x+.189,y,.334),(x+.189,y,.337),.005,n=8)
            face('n'+str(1+row+16*col),x-.183,y,.335,.062,.041)
    block('paint',(.48,1.14,.332),(.452,1.949,.026),.008)
    front('libraryui',.48,1.499,.350,.402,.302,.026,'dark',True)
    block('black',(.48,1.128,.344),(.409,.218,.038),.008)
    block('navy',(.48,1.145,.367),(.305,.117,.022),.005)
    block('rubber',(.48,1.145,.381),(.270,.049,.012),.005)
    block('green_led',(.48,1.068,.365),(.104,.009,.005),.001)
    for z in (-.29,.27):
        for x in (-1.25,1.25): block('dark',(x,2.7,z),(.034,.068,.082),.002)
    for x in (-1.25,1.25):
        block('dark',(x,2.7,-.010),(.038,.046,.638),.004)
    for x in (-1.15,1.15):
        ring('steel',2.868,.530,.014,x=x,z=.274,n=16)
        ring('steel',2.862,.034,.022,x=x,z=.274,n=20)
        ring('steel',3.373,.025,.048,x=x,z=.274,n=20,bevel=.002)
        for k in (-1,1): ring('dark',3.372,.005,.004,x=x+k*.031,z=.274,n=10)
    front('library',0,2.696,.275,3.248,.347,.086,'dark')
    for x in (-1.599,1.599):
        for h in (2.538,2.847): screw(x,h,.32,.008)

def ticket():
    block('rubber',(0,.061,-.035),(.833,.122,.722),.011)
    block('steel',(0,.994,-.035),(.894,1.824,.745),.017)
    for s in (-1,1):
        block('aluminium',(.434*s,.995,.336),(.026,1.80,.076),.009)
        for y in (.164,.744,1.655,1.855): screw(.434*s,y,.374,.006)
    front('tickets',0,1.771,.349,.823,.182,.057,'navy',True)
    block('aluminium',(0,1.301,.339),(.835,.697,.036),.007)
    front('ticketui',-.094,1.329,.371,.582,.435,.039,'black',True)
    block('navy',(.302,1.32,.372),(.176,.531,.058),.014)
    front('coin',.302,1.505,.403,.143,.074,.017,'navy')
    block('black',(.302,1.388,.403),(.127,.089,.012),.004)
    block('steel',(.302,1.389,.411),(.080,.058,.007),.003)
    block('rubber',(.302,1.389,.415),(.009,.051,.004),.001)
    for ix in range(6):
        for j in range(4): pin('dark',(.263+ix*.016,1.173+j*.013,.400),(.263+ix*.016,1.173+j*.013,.403),.004,n=8)
    front('cash',-.244,1.007,.362,.195,.061,.016,'aluminium')
    block('dark',(-.245,.923,.367),(.257,.075,.078),.011)
    block('black',(-.245,.923,.407),(.232,.034,.007),.003)
    block('green_led',(-.245,.948,.407),(.193,.006,.003),.001)
    block('navy',(.242,.916,.382),(.275,.148,.081),.014)
    face('tap',.242,.916,.424,.249,.113)
    front('collect',0,.759,.341,.424,.083,.017,'steel')
    block('rubber',(0,.580,.342),(.673,.222,.044),.016)
    block('dark',(0,.572,.364),(.626,.161,.016),.006)
    block('aluminium',(0,.655,.387),(.636,.035,.071),.007)
    block('steel',(0,.491,.387),(.638,.026,.069),.008)
    for i in range(8):
        block('dark',(0,.186+i*.023,.338),(.442,.008,.003))

def lockers():
    block('rubber',(0,.036,0),(2.903,.071,.627),.012)
    block('aluminium',(0,1.154,0),(2.956,2.18,.594),.012)
    block('dark',(0,1.028,.3),(2.912,1.873,.01))
    for c in range(6):
        x=(c-2.5)*.414+(-.204 if c<3 else .204)
        for r in range(4):
            y=.334+r*.462
            block('paint' if r%2==0 else 'panel',(x,y,.313),(.406,.454,.021),.005)
            face('n'+str(1+r*6+c),x-.133,y+.168,.324,.101,.070)
            block('steel',(x+.139,y,.327),(.06,.167,.014),.004)
            block('dark',(x+.14,y,.334),(.035,.098,.008),.002)
            for i in range(3): block('slate',(x,y-.169+.017*i,.324),(.111,.006,.002))
    block('navy',(0,1.029,.315),(.393,1.846,.036),.010)
    front('lockerui',0,1.367,.339,.336,.252,.023,'black',True)
    block('black',(0,1.052,.337),(.258,.234,.012),.005)
    face('reader',0,1.052,.344,.138,.212)
    front('locker',0,2.099,.304,1.214,.23,.024,'navy')
    for s in (-1,1): block('navy',(s*1.04,2.099,.303),(.855,.248,.023),.004)

def fire():
    # Flush cabinet, hose and extinguisher door seam, bell and indicator.
    block('steel',(0,1.239,-.027),(.848,1.929,.084),.010)
    block('dark',(0,1.23,.014),(.824,1.884,.006),.002)
    front('hose',0,1.823,.020,.798,.681,.015,'red')
    block('steel',(0,1.333,.022),(.812,.260,.018),.003)
    pin('red',(-.199,1.338,.031),(-.199,1.338,.068),.079,.065,n=42,bevel=.004)
    for i in range(12):
        a=i*pi/6
        pin('dark',(-.199+.048*cos(a),1.338+.048*sin(a),.067),(-.199+.048*cos(a),1.338+.048*sin(a),.069),.005,n=8)
    pin('rubber',(.078,1.36,.030),(.078,1.36,.052),.036,bevel=.003)
    pin('ruby',(.078,1.36,.051),(.078,1.36,.066),.031,.023,n=22)
    face('alarm',.08,1.272,.032,.184,.092)
    for x,w in ((-.136,.537),(.271,.264)):
        block('steel',(x,.75,.025),(w,.885,.016),.004)
        sx=x+w*.5-.067
        block('aluminium',(sx,.89,.035),(.052,.151,.008),.002)
        block('rubber',(sx,.89,.039),(.031,.108,.006),.002)
        block('steel',(sx,.899,.049),(.017,.121,.020),.004)
        for y in (.425,1.077):
            pin('aluminium',(x-w*.5,y-.044,.031),(x-w*.5,y+.044,.031),.007,n=12)
    for s in (-1,1):
        for h in (1.22,1.445): screw(.385*s,h,.032,.006)
    front('hose',0,2.356,-.045,.132,.114,.044,'red')

def ad():
    ring('paint',2.490,.910,.637,n=64)
    ring('dark',2.625,.005,.639,n=64)
    block('dark',(0,.124,0),(1.636,.246,1.636),.017)
    block('rubber',(0,1.311,0),(1.619,2.265,1.619),.008)
    block('dark',(0,2.478,0),(1.639,.091,1.639),.012)
    for side in range(4):
        with local(yaw=side*pi/2):
            block('aluminium',(0,1.338,.808),(1.535,2.214,.014),.003)
            face('print',0,1.339,.817,1.511,2.19,True)
            block('dark',(.792,1.336,.792),(.054,2.23,.054),.005)
            for x in (-.777,.777):
                for y in (.3,2.366): screw(x,y,.819,.006)
def booth():
    # Fully glazed counter envelope. Rear cabinetry and workstation sit behind the glass.
    block('rubber',(0,.061,-.085),(3.55,.121,1.985),.01)
    block('blue',(0,.511,-.085),(3.58,.819,2.0),.015)
    block('steel',(0,.930,-.080),(3.590,.052,2.005),.008)
    block('paint',(0,1.672,-1.05),(3.58,1.531,.092),.012)
    for x in (-1.766,-.758,.758,1.766):
        block('steel',(x,1.70,.883),(.052,1.526,.062),.006)
        block('steel',(x,.525,.918),(.026,.84,.022),.003)
    for s in (-1,1):
        block('pane',(s*1.766,1.694,-.071),(.009,1.518,1.866))
        block('pane',(s*1.262,1.70,.883),(.964,1.506,.009))
    block('pane',(0,1.782,.883),(1.477,1.359,.009))
    block('steel',(0,1.103,.884),(1.489,.026,.035),.004)
    block('dark',(0,.970,.867),(1.871,.056,.465),.008)
    block('steel',(0,.994,.84),(.534,.012,.357),.004)
    face('counter',0,.655,.922,.762,.226)
    face('help',1.256,1.409,.889,.772,.274)
    for q in (-1,1):
        pin('steel',(.599*q,1.284,.883),(.599*q,1.284,.908),.081,bevel=.002)
        for row in range(4):
            for j in range(5):
                x=.599*q+(j-2)*.019
                pin('dark',(x,1.256+row*.019,.906),(x,1.256+row*.019,.909),.005,n=8)
    for s in (-1,1):
        block('panel',(1.1*s,1.256,-.775),(1.297,.579,.436),.005)
        for j in range(12):
            x=1.1*s+(j-5.5)*.083
            block(['navy','dark','paint','cobalt'][j%4],(x,1.733,-.796),(.074,.369,.255),.004)
            block('paint',(x,1.764,-.665),(.048,.124,.005))
            pin('black',(x,1.652,-.669),(x,1.652,-.659),.012,n=12)
        block('dark',(1.05*s,.978,.431),(.301,.031,.207),.007)
        pin('dark',(1.05*s,.992,.431),(1.05*s,1.338,.431),.033)
        block('dark',(1.05*s,1.287,.396),(.54,.347,.062),.015)
        for j in range(5): block('black',(1.05*s,1.369+.012*j,.427),(.291,.005,.003))
        block('black',(.681*s,.994,.444),(.392,.034,.129),.007)
    block('navy',(0,2.637,-.074),(3.599,.415,2.046),.011)
    block('paint',(0,3.113,-.074),(3.576,.544,2.028),.010)
    block('aluminium',(0,2.866,-.074),(3.597,.036,2.043),.007)
    face('booth',0,2.636,.951,2.256,.388,True)
    for x in (-.945,.945): block('warm',(x,2.425,.192),(.84,.025,.216),.003)

def wrapper(key,radius,y,h,lo=-1.16,hi=1.16,steps=7):
    if 'ink' not in labels: labels.append('ink')
    a,b,w,v=atlas[key]
    for j in range(steps):
        t1=lo+(hi-lo)*j/steps
        t2=t1+(hi-lo)/steps
        cuts=(t1,t2,t2,t1)
        pts=tuple(XZ @ pivot @ Vector((radius*sin(t),y+(h if i>=2 else 0),radius*cos(t))) for i,t in enumerate(cuts))
        prints.append((labels.index('ink'),(a+w*j/steps,b,w/steps,v),pts))

def package(index,x,h,z,tall):
    # Cold drinks and snacks are grouped by shelf. Repeat distinct cylindrical,
    # crimped and folded profiles in each branded family.
    with local((x,h,z)):
        key='pkg'+str(index)
        if index in (2,3,4,6,7):
            r=.051 if tall else .045
            can=index in (3,7)
            top=(.223 if tall else .156) if not can else (.176 if tall else .142)
            mat='aluminium' if can else ('blue' if index==4 else 'paint')
            ring(mat,0,top,r,n=12)
            wrapper(key,r+.001,.013,top-.021)
            if can:
                ring('aluminium',top,.007,r*1.02,n=12)
                ring('steel',top+.007,.002,r*.89,n=12)
            else:
                ring(mat,top,.028,r,.019,n=12)
                ring('navy' if index==4 else 'paint',top+.028,.023,.020,n=10)
        elif index==1:
            # Heat-sealed bag with a narrow top edge and outward bulge.
            block('navy',(0,.103,0),(.099,.203,.062),.014,2)
            strip(key,[(.006,.028),(.031,.049),(.135,.055),(.204,.021),(.218,.020)],.113,.218)
        elif index==0:
            block('paint',(0,.088,0),(.113,.176,.105),.004,1)
            face(key,0,.088,.053,.111,.17)
            strip(key,[(.175,.052),(.211,.005),(.231,.005)],.113,.056)
        else:
            block('navy',(0,.064,0),(.115,.128,.096),.004,1)
            face(key,0,.064,.049,.113,.123)

def strip(key,points,width,h):
    if 'ink' not in labels: labels.append('ink')
    a,b,w,v=atlas[key]
    for i,((bottom,rear),(top,front)) in enumerate(zip(points[:-1],points[1:])):
        pts=tuple(XZ @ pivot @ Vector(p) for p in ((-width/2,bottom,rear),(width/2,bottom,rear),
                     (width/2,top,front),(-width/2,top,front)))
        prints.append((labels.index('ink'),(a,b+v*(bottom-points[0][0])/h,w,v*(top-bottom)/h),pts))

def shop():
    # Grouped stock, refrigerator doors, display windows and a closed pair of sliding doors.
    block('panel',(0,1.691,-1.004),(5.399,3.382,.085),.009)
    for s in (-1,1):
        block('paint',(2.652*s,1.695,0),(.094,3.39,2.084),.007)
    block('navy',(0,2.746,0),(5.397,.616,2.066),.015)
    block('paint',(0,3.218,0),(5.389,.337,2.053),.006)
    face('store',0,2.75,1.036,5.311,.583,True)
    for side in (-1,1):
        block('warm',(1.36*side,2.410,-.165),(2.044,.065,.328),.011)
        block('cell',(1.338*side,1.177,-.767),(2.447,2.341,.381),.008)
        front('cafe' if side<0 else 'ice',1.335*side,2.138,-.581,.866,.279,.019,'dark',True)
        for j in range(5):
            h=.201+j*.348
            block('paint',(1.339*side,h,-.419),(2.39,.037,.389),.006)
            block('cobalt',(1.339*side,h,-.223),(2.39,.047,.014))
            for c in range(16):
                x=1.339*side+(c-7.5)*.141
                index=(c//3+j*3+(1 if side>0 else 0))%8
                package(index,x,h+.019,-.365,True)
                if c%3==1: face('price'+str(c%4),x,h,-.215,.088,.040)
        for j in range(4):
            x=1.337*side+(j-1.5)*.592
            block('pane',(x,1.02,-.178),(.579,1.878,.007))
            block('steel',(x+.294,1.022,-.174),(.021,1.893,.031),.003)
            block('dark',(x+.248,1.175,-.151),(.019,.334,.038),.005)
        # Lit upper display with seasonal posters behind the shopfront.
        block('panel',(side*1.83,.105,.596),(1.464,.204,.376),.006)
        block('aluminium',(side*1.83,1.264,.580),(1.494,.041,.426),.004)
        for u in (-.729,.729):
            block('steel',(side*1.831+u,.697,.781),(.027,1.146,.025),.004)
        for j in range(4):
            h=.216+j*.285
            block('aluminium',(side*1.831,h,.786),(1.48,.049,.018),.003)
            block('pane',(side*1.831,h+.069,.784),(1.47,.092,.006))
        front('promo0' if side>0 else 'promo1',side*2.258,1.932,.838,.524,.798,.012,'paint')
        with local((side*2.701,1.748,0),yaw=side*pi/2):
            front('promo1' if side>0 else 'promo0',0,0,.003,.851,1.303,.011,'steel')
        for u in (-.252,.252):
            pin('steel',(side*2.258+u,2.329,.837),(side*2.258+u,2.491,.837),.004,n=8)
        # Mid-depth shelves make the contents show parallax from the outside.
        block('paint',(side*1.831,.617,.435),(1.465,1.181,.323),.007)
        for j in range(4):
            h=.216+j*.285
            block('steel',(side*1.831,h,.618),(1.486,.030,.328),.003)
            for c in range(11):
                x=side*1.831+(c-5)*.132
                package((j*2+c//2+side+3)%8,x,h+.016,.671,False)
                if c%2==0: face('price'+str((j+c)%4),x,h,.796,.081,.033)
        block('aluminium',(side*1.79,.143,.897),(1.725,.274,.067),.004)
        block('pane',(side*1.79,1.361,.897),(1.731,2.149,.011))
        block('steel',(side*1.79,1.36,.905),(1.732,.057,.031),.003)
        block('pane',(side*.433,1.226,.93),(.795,2.339,.009))
        for x in (.029,.845):
            block('steel',(x*side,1.224,.945),(.049,2.404,.058),.005)
        for y in (.070,2.379): block('steel',(side*.432,y,.945),(.824,.074,.062),.006)
        for x in (2.63,.896):
            block('steel',(side*x,1.224,.9),(.044,2.423,.071),.004)
        for y in (.85,1.445):
            pin('steel',(.123*side,y,.932),(.123*side,y,1.022),.015,n=14)
        pin('steel',(.123*side,.835,1.022),(.123*side,1.46,1.022),.017,n=18,bevel=.003)
        face('open',side*.438,1.385,.94,.376,.14)

def toilet():
    # The entrance returns conceal the two washrooms. Only the vestibule is represented.
    block('panel',(0,1.696,-.855),(4.794,3.39,.088),.004)
    block('dark',(0,.060,-.807),(4.788,.12,.022))
    for s in (-1,1):
        block('blue',(s*2.317,1.696,0),(.160,3.39,1.772),.008)
        block('dark',(s*2.319,.056,0),(.162,.112,1.786))
        block('panel',(s*1.741,1.282,-.403),(1.078,2.54,.076),.007)
        block('dark',(s*1.741,.058,-.362),(1.078,.116,.031))
        block('aluminium',(s*1.203,1.282,-.402),(.033,2.54,.079),.004)
        block('blue',(s*2.046,1.251,.763),(.501,2.494,.234),.009)
        block('dark',(s*2.045,.061,.771),(.503,.122,.236))
        block('warm',(s*1.226,2.501,-.158),(1.093,.022,.344),.005)
        for i in range(1,4):
            block('gray',(s*1.737,.614*i,-.360),(1.079,.004,.009))
        front('wc0' if s<0 else 'wc1',s*2.04,1.653,.882,.327,.441,.022,'steel')
        pin('steel',(s*1.300,.909,-.276),(s*2.158,.909,-.276),.016,bevel=.002)
        for x in (1.320,2.138):
            pin('steel',(s*x,.909,-.366),(s*x,.909,-.277),.014,bevel=.002)
    block('blue',(0,1.252,.412),(.695,2.503,.942),.013)
    block('dark',(0,.06,.412),(.707,.121,.948))
    front('wc2',0,1.643,.887,.324,.437,.021,'steel')
    block('navy',(0,2.727,0),(4.794,.497,1.78),.008)
    face('toilet',0,2.724,.892,2.080,.445,True)
    block('paint',(0,3.177,0),(4.793,.418,1.763),.006)

def export(fn):
    global labels,model,prints
    bpy.ops.wm.read_factory_settings(use_empty=True)
    labels,prints=[],[]
    model=bmesh.new()
    fn()
    # Artwork is packed into shared materials while each panel has its own UV island.
    uv=model.loops.layers.uv.new('UVMap')
    for f in model.faces:
        axis=max(range(3),key=lambda i:abs(f.normal[i]))
        for loop in f.loops:
            x,y,z=loop.vert.co
            loop[uv].uv=((y,z),(x,z),(x,y))[axis]
    for tag,(a,b,w,h),corners in prints:
        f=model.faces.new([model.verts.new(c) for c in corners])
        f.material_index=tag
        for loop,tex in zip(f.loops,[(a,b),(a+w,b),(a+w,b+h),(a,b+h)]):
            loop[uv].uv=tex
    model.normal_update()
    mesh=bpy.data.meshes.new(fn.__name__)
    for key in labels: mesh.materials.append(bpy.data.materials.new(key))
    model.to_mesh(mesh)
    model.free()
    obj=bpy.data.objects.new(fn.__name__,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    mod=obj.modifiers.new('Weighted flats','WEIGHTED_NORMAL')
    mod.keep_sharp=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.export_scene.gltf(filepath=str(out/(fn.__name__+'.glb')),export_format='GLB',
                              export_normals=True, export_texcoords=True, export_materials='EXPORT')
    print(fn.__name__,len(obj.data.polygons),'faces',labels,flush=True)

if __name__=='__main__':
    names=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for fn in (gate,library,booth,ticket,lockers,fire,ad,shop,toilet):
        if not names or fn.__name__ in names: export(fn)

