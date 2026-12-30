"""Blender 4.5 city kit. Prepare tools/city_print.py first.
Reuse the metre-space bevel and atlas exporter in tools/hall.py.
"""
from pathlib import Path
import sys,json
from random import Random
from math import pi,cos,sin,radians
from mathutils import Vector
root=Path(__file__).resolve().parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(root))
import hall as kit
from hall import pin,block,ring,local
kit.atlas=json.loads((root/'city_uv.json').read_text())
kit.out=root.parent/'city'
kit.out.mkdir(exist_ok=True)

def face(k,x,y,z,w,h):
    kit.face(k,x,y,z,w,h,k.startswith('shop') or k=='roofname')
    if k.startswith(('windowshop','vertical')):
        if 'insert' not in kit.labels: kit.labels.append('insert')
        kit.prints[-1]=(kit.labels.index('insert'),*kit.prints[-1][1:])

def tower():
    # Two projecting, glazed living room bays flank a recessed stair stack.
    rng=Random(841)
    block('render',(0,29,0),(24.90,58,13.44),.05)
    block('plinth',(0,.431,0),(24.94,.862,13.484))
    for side in (0,pi):
        with local(yaw=side):
            for s in (-1,1):
                block('render',(s*8.98,29.0,7.07),(5.96,58,.744))
                block('mortar',(s*5.94,29,7.058),(.167,58,.76))
                block('render',(s*5.805,29,7.047),(.104,58,.79))
                block('facade',(s*1.917,29,6.781),(.46,58,.148))
                for y in (1.41,28.07,55.29,57.88):
                    block('mortar',(s*8.98,y,7.41),(6.02,.128,.10))
            block('facade',(0,29,6.736),(3.30,58,.100))
            block('render',(0,57.92,6.790),(24.923,.177,.244))
            for i in range(20):
                y=1.62+2.89*i
                for s in (-1,1):
                    for x,z,w in [(8.95,7.444,5.367),(4.046,6.723,2.983)]:
                        face('win'+str(rng.randrange(4)),s*x,y,z+.025,w,1.996)
                        block('mortar',(s*x,y-1.012,z+.018),(w+.160,.097,.074))
                    if i not in (1,16):
                        block('render',(s*2.373,y-.623,6.865),(.604,.561,.289))
                        face('ac0',s*2.373,y-.623,7.013,.514,.513)
                face('win'+str(rng.randrange(4)),0,y,6.814,1.813,1.711)
        with local(yaw=side+pi/2):
            block('render',(0,29,12.461),(1.127,58,.057))
            block('facade',(-3.46,29,12.465),(2.95,58,.076))
            for i in range(20):
                for x in (-3.46,2.72):
                    face('win'+str(rng.randrange(4)),x,1.62+2.89*i,12.532,1.861,1.915)
    for s in (-1,1):
        block('render',(s*6.54,58.92,1.72),(8.04,1.873,7.80),.053)
        block('mortar',(s*6.54,59.94,1.72),(8.15,.214,7.90))
        block('facade',(s*6.54,59.06,5.64),(7.451,.672,.077))
    block('render',(0,59.581,-2.231),(4.713,3.211,5.080),.044)
    block('mortar',(0,61.189,-2.231),(4.833,.188,5.224))

def market():
    # Shop windows have dimensional depth. Upper floors use bevelled projecting fascias.
    rng=Random(198)
    block('limestone',(0,11.21,-.485),(20.81,22.398,11.902),.034)
    block('plinth',(0,.215,-.483),(20.92,.432,11.942))
    block('limestone',(0,12.691,5.868),(20.827,18.87,1.148))
    block('rooftrim',(0,22.292,0),(20.990,.246,12.975),.036)
    block('plinth',(0,22.75,-1.04),(16.50,.843,8.231),.053)
    block('panel',(-7.34,23.47,-2.151),(4.717,1.436,5.343),.022)
    for c in range(5):
        x=(c-2)*4.14
        block('dark',(x,1.652,5.535),(4.11,3.276,.124),.012)
        # Recessed, illustrated interiors. Keep the entrance clear of stock.
        face('windowshop'+str(c),x+.495,1.441,5.672,2.96,2.327)
        for j in range(4):
            u=(j-1.5)*.993
            if c in [0,2]:
                if j>0:
                    block('canopy',(x+u,.845,5.948),(.673,.043,.469),.009)
                    pin('iron',(x+u,.061,5.930),(x+u,.839,5.930),.035,n=8)
            else:
                block('plinth',(x+u,.52,5.938),(.963,.712,.270),.008)
                face('stock'+str((c+j)%6),x+u,.524,6.083,.912,.662)
            block('warm',(x+u,2.822,5.822),(.813,.064,.095))
        block('plinth',(x,.141,6.244),(4.112,.271,.48),.021)
        block('rooftrim',(x,2.953,6.194),(4.119,.102,.596))
        block('shopglass',(x,1.609,6.351),(4.026,2.66,.026))
        for j in range(5):
            block('rooftrim',(x+(j-2)*1.00,1.524,6.379),(.047,2.892,.091))
        block('rooftrim',(x,2.456,6.381),(4.054,.055,.107))
        block('steel',(x-1.217,1.235,6.485),(.023,.571,.031),.011)
        for y in (.991,1.454): pin('steel',(x-1.217,y,6.354),(x-1.217,y,6.482),.011,n=9)
        for j in range(4):
            block('aluminium',(x+(j-1.5),1.171,6.372),(.942,.032,.013))
        if c in [1,2,3]:
            with local((x-1.84,3.987,6.993)):
                block('rooftrim',(0,0,0),(.149,1.787,.739),.027)
                for y in (-.583,.583):
                    block('iron',(0,y,-.465),(.053,.058,.351))
                for d in [-1,1]:
                    with local(yaw=d*pi/2): face('vertical'+str({1:0,2:2,3:1}[c]),0,0,.084,.708,1.711)

        block('navy',(x,3.409,6.361),(4.119,.879,.290),.012)
        face('shop'+str(c),x,3.409,6.512,4.065,.83)
        if c%2==0:
            with local((x,2.849,6.663),tilt=.171):
                block('canopy',(0,0,0),(4.101,.078,.782),.019)
                block('canopy',(0,-.088,.339),(4.097,.179,.066),.012)
    for j in range(6):
        block('limestone',((j-2.5)*4.14,1.86,5.961),(.268,3.735,.902),.008)
    for side,w,count,plane in [(0,20.817,5,6.445),(pi,20.806,5,6.44),(pi/2,11.976,3,10.424),(-pi/2,11.976,3,10.424)]:
        with local(yaw=side):
            for i in range(6):
                h=2.362+i*3.573
                if i or side!=0:
                    block('rooftrim',(0,h-1.372,plane+.019),(w+.039,.129,.089))
                    for j in range(count):
                        x=(j-(count-1)*.5)*w/count
                        face('win'+str(4+rng.randrange(4)),x,h-.114,plane+.047,w/count-.19,2.409)
                        block('facade',(x-w/count*.5+.057,h,plane+.061),(.08,3.54,.073))
                if side==0 and i>=1:
                    # Different tenants take different numbers of bays on each floor.
                    layouts=[[(0,2),(3,1)],[(1,1),(2,2)],[(0,1),(3,2)],[(0,2),(2,1)],[(1,2),(4,1)]]
                    block('mortar',(0,h+1.465,plane+.025),(20.821,.811,.057))
                    for j,(start,span) in enumerate(layouts[i-1]):
                        x=(start+(span-1)*.5-2)*4.144
                        sign_width=span*4.144-.104
                        block('plinth',(x,h+1.465,plane+.100),(sign_width+.039,.813,.100),.006)
                        face('shop'+str(5+j+2*(i-1)),x,h+1.465,plane+.17,sign_width,.774)
                if side not in (0,pi) and i>0:
                    for j in range(count):
                        x=(j-1)*3.946
                        if j==0:
                            block('mortar',(x,h+1.41,plane+.046),(3.682,.787,.113))
                            face('shop'+str(5+(i*3)%10),x,h+1.41,plane+.106,3.647,.751)
                        elif j==1:
                            block('panel',(x,h+1.44,plane+.166),(.765,.633,.327))
                            face('ac0',x,h+1.44,plane+.335,.606,.582)
            for j in range(-2,3):
                if side==pi:
                    block('rooftrim',(j*3.992,11.182,plane+.056),(.103,22.095,.143))
    block('rooftrim',(5.441,22.622,6.174),(9.451,1.225,.243),.026)
    face('roofname',5.441,22.622,6.299,8.62,1.105)

def tube(mat,points,r,n=10):
    # Mitered tubing with continuous circular sections along an arbitrary path.
    import bmesh
    b=bmesh.new()
    points=list(map(Vector,points))
    u=(points[1]-points[0]).orthogonal().normalized()
    prev=None
    for i,p in enumerate(points):
        tangent=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
        u=(u-u.dot(tangent)*tangent).normalized()
        v=tangent.cross(u)
        row=[b.verts.new(p+r*(u*cos(j*pi*2/n)+v*sin(j*pi*2/n))) for j in range(n)]
        if prev:
            for j in range(n): b.faces.new((prev[j-1],prev[j],row[j],row[j-1]))
        prev=row
    kit.part(b,mat,kit.I,0,0)

def hoop(mat,x,y,z,r,breadth,n=44,rad=8):
    tube(mat,[(x,y+cos(t*pi*2/n)*r,z+sin(t*pi*2/n)*r) for t in range(n+1)],breadth,rad)

def bike():
    for d in (-1,1):
        z=.526*d
        hoop('rubber',0,.345,z,.319,.026)
        hoop('aluminium',0,.345,z,.297,.009,40,6)
        for j in range(22):
            a=j*pi/11
            pin('wire',(.025*(-1)**j,.345,z),(0,.345+.296*cos(a),z+.296*sin(a)),.0018,n=4)
        pin('steel',(-.082,.345,z),(.082,.345,z),.024,n=10)
        pin('rubber',(-.092,.345,z),(-.082,.345,z),.013,n=6)
        pin('rubber',(.082,.345,z),(.092,.345,z),.013,n=6)
        for y in (.326,.683):
            pin('frame',(d*.065,.345,-.526),(d*.017,y,-.14 if y>.5 else -.03),.009,n=8)
        tube('frame',[(d*.068,.345,.526),(d*.064,.419,.491),(d*.035,.6,.403),(d*.018,.672,.395)],.014,8)
    pin('frame',(0,.291,-.03),(0,.744,-.17),.025,n=12)
    pin('frame',(0,.293,-.035),(0,.682,.397),.029,n=12)
    pin('frame',(0,.690,-.155),(0,.763,.378),.021,n=12)
    pin('frame',(0,.65,.401),(0,.823,.365),.029,n=10)
    pin('steel',(0,.752,-.17),(0,.932,-.22),.015,n=12)
    block('rubber',(0,.938,-.245),(.153,.055,.163),.025,3)
    block('rubber',(0,.940,-.158),(.067,.041,.143),.018,3)
    pin('steel',(0,.812,.37),(0,.965,.347),.017,n=12)
    pin('frame',(0,.965,.347),(0,.985,.455),.018,n=8)
    tube('steel',[(-.307,1.000,.311),(-.19,1.000,.375),(-.088,.985,.45),(.088,.985,.45),(.19,1.000,.375),(.307,1.000,.311)],.013)
    for d in (-1,1):
        pin('rubber',(.193*d,1.0,.369),(.307*d,1.0,.309),.019,n=10)
        pin('wire',(.165*d,.994,.392),(.253*d,.963,.374),.005,n=6)
        pin('steel',(.066*d,.319,-.03),(.066*d,.319-.141*d,-.067),.012,n=8)
        block('rubber',(.107*d,.319-.141*d,-.067),(.083,.019,.058),.004,1)
        tube('rubber',[(d*.167,.99,.395),(d*.16,.907,.48),(d*.085,.778,.47),(0,.646,.401)],.004,5)
    pin('dark',(-.064,.318,-.03),(.065,.318,-.03),.037,n=16)
    hoop('dark',.064,.318,-.03,.087,.009,23,5)
    hoop('steel',.064,.345,-.526,.039,.007,17,5)
    for d in (-1,1):
        pin('dark',(.064,.318+d*.086,-.03),(.064,.345+d*.039,-.526),.004,n=6)
    pin('dark',(-.057,.335,-.144),(-.174,.004,-.285),.008,n=6)
    block('red',(0,.834,-.235),(.041,.035,.025),.006)
    block('aluminium',(0,.68,-.525),(.136,.023,.365),.008)
    for s in (-1,1):
        pin('dark',(.070*s,.342,-.526),(.059*s,.672,-.620),.006,n=6)
        pin('dark',(.070*s,.342,-.526),(.053*s,.672,-.425),.006,n=6)

def rack():
    # Dark posts, exposed mechanical feet, translucent turquoise canopy.
    for x in (-2.411,0,2.411):
        block('iron',(x,.028,-.893),(.223,.053,.251),.008)
        block('iron',(x,1.113,-.893),(.096,2.208,.097),.007)
        for s in (-1,1):
            for k in (-1,1): ring('steel',.054,.013,.013,x=x+s*.081,z=-.893+k*.087,n=6)
        pin('iron',(x,1.672,-.894),(x,2.267,-.203),.033,n=8)
        with local((x,2.306,.001),tilt=-.099):
            block('iron',(0,0,0),(.091,.092,2.317),.008)
    with local((0,2.31,.001),tilt=-.099):
        for i in range(9): block('iron',((i-4)*.645,.029,0),(.044,.049,2.312),.005)
        for z in (-1.136,-.435,.335,1.136): block('iron',(0,.021,z),(5.191,.066,.049),.006)
        for j in range(8): block('shade',((j-3.5)*.645,.058,0),(.62,.013,2.254))
    for z in (-.776,-.229): block('steel',(0,.039,z),(5.053,.064,.061),.006)
    for i in range(8):
        for d in (-1,1):
            x=(i-3.5)*.622+d*.048
            tube('steel',[(x,.055,-.779),(x,.314,-.752),(x,.369,-.732),(x,.409,-.688),(x,.426,-.603),
                           (x,.409,-.513),(x,.312,-.411),(x,.045,-.229)],.013,9)

def lamp():
    ring('iron',.002,.044,.268,n=16,bevel=.006)
    for j in range(8):
        a=j*pi/4
        ring('aluminium',.044,.034,.024,x=.210*cos(a),z=.210*sin(a),n=6)
        with local(yaw=a):
            block('iron',(0,.223,.143),(.022,.366,.102),.005)
    ring('iron',.043,.469,.160,.116,bevel=.007)
    ring('iron',.494,6.435,.118,.068,bevel=.005)
    for y,r in [(.516,.119),(1.26,.115),(6.87,.072)]:
        ring('aluminium',y,.040,r+.004,bevel=.004)
    block('dark',(0,.913,.116),(.087,.366,.014),.006)
    block('iron',(0,.913,.125),(.079,.355,.010),.004)
    tube('iron',[(0,6.857,0),(0,7.143,.024),(0,7.382,.123),(0,7.578,.303),(0,7.762,.541),
                 (0,7.907,.888),(0,7.994,1.28),(0,8.056,1.811),(0,8.071,2.324)],.062,16)
    block('iron',(0,8.069,2.364),(.443,.142,.849),.069,4)
    block('aluminium',(0,7.997,2.398),(.402,.047,.738),.022,3)
    block('panel',(0,7.970,2.400),(.325,.032,.67),.014)
    for j in range(7): block('dark',(0,8.141,2.103+j*.052),(.320,.014,.024),.006)

names=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for model in [bike,rack,lamp,tower,market]:
    if not names or model.__name__ in names: kit.export(model)
