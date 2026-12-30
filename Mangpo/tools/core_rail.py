"""Blender rail profiles generated in metres from estimated frame proportions."""
from math import sin, cos, pi, hypot
from pathlib import Path
import bpy
import bmesh

out = Path(__file__).resolve().parent.parent / 'core'
out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bm = bmesh.new()
names = ['rubber', 'steel', 'aluminium', 'core_glass', 'dark', 'paint', 'red', 'black']


def add_vertex(x, y, z):
    return bm.verts.new((x, -z, y))


def face(key, points):
    f = bm.faces.new(points)
    f.material_index = names.index(key)
    return f


def project(point, tangent, dx, dy):
    dz, dh = tangent
    norm = hypot(dz, dh)
    return add_vertex(dx, point[1]+dy*dz/norm, point[0]-dy*dh/norm)


def tangent(path, i):
    a = path[max(i-1, 0)]
    b = path[min(i+1, len(path)-1)]
    return (b[0]-a[0], b[1]-a[1])


def rounded(width, depth, r):
    # Rounded extruded rectangular rail with continuous corner highlights.
    a, b = width/2-r, depth/2-r
    return [(x+r*cos(t*pi/2), y+r*sin(t*pi/2))
            for i, (x, y) in enumerate(((a, b), (-a, b), (-a, -b), (a, -b)))
            for t in [i+j/3 for j in range(4)]]


def sweep(path, key, section, off=0., x0=0.):
    prev = None
    for i, p in enumerate(path):
        row = [project(p, tangent(path, i), x+x0, y+off) for x, y in section]
        if prev:
            for j in range(len(row)):
                face(key, [prev[j-1], prev[j], row[j], row[j-1]])
        else:
            face(key, row[::-1])
        prev = row
    face(key, row)


def bezier(a, b, c):
    return [tuple((1-t)**2*x+2*t*(1-t)*y+t*t*z for x, y, z in zip(a, b, c))
            for t in (k/12 for k in range(13))]


def mirror(path):
    return [(12-z, 7.416-y) for z, y in reversed(path)]


def height(z):
    return min(5.4, max(0, (z-1.32)*5.4/9.36))


def build_rail():
    r = .398
    lower = [(.852-r*sin(t), .61-r*cos(t)) for t in (pi*i/32 for i in range(33))]
    upper = [(11.148+r*sin(t), 6.01+r*cos(t)) for t in (pi*i/32 for i in range(33))]
    bend = bezier((1.,1.008), (1.32,1.008), (1.64,1.008+height(1.64)))
    line = [(z, 1.008+height(z)) for z in (1.76+8.48*k/12 for k in range(13))]
    straight = bend+line+mirror(bend)
    path = lower+straight+upper
    sweep(path, 'rubber', rounded(.084, .047, .013))
    sweep(path, 'steel', rounded(.077, .027, .005), -.033)
    sweep(path, 'aluminium', rounded(.036, .033, .006), -.055)
    sweep(path, 'black', rounded(.018, .015, .004), -.071)

    # Single-sheet tinted glazing, including both curved ends.
    for q, z, h in [(lower,.852,.61),(upper,11.148,6.01)]:
        center = add_vertex(0,h,z)
        cap = [project(p, tangent(q,i), 0, -.064) for i,p in enumerate(q)]
        for a,b in zip(cap, cap[1:]):
            face('core_glass', [a,b,center])
    side = [lower[-1]] + straight + [upper[0]]
    top = [project(p,tangent(side,i),0,-.064) for i,p in enumerate(side)]
    bot = [add_vertex(0, h-.744, z) for z,h in side]
    for a,b,c,d in zip(top,top[1:],bot[1:],bot):
        face('core_glass', [a,b,c,d])
    for i in range(1,len(line)-1,2):
        z,h = line[i]
        sweep([(z,h-.739),(z,h-.070)], 'steel', rounded(.016,.003,.001))
    foot = [(z, h-1.008) for z,h in side]
    sweep(foot, 'dark', rounded(.214,.219,.006), .064)
    sweep(foot, 'steel', rounded(.221,.046,.008), .197)
    sweep(foot, 'aluminium', rounded(.093,.089,.011), .22)
    sweep(foot, 'rubber', rounded(.026,.031,.004), .269)
    for s in (-1,1):
        sweep(foot,'steel',rounded(.007,.012,.002),.079,x0=s*.107)
    for z, h, sign in [(.852,0,1),(11.148,5.4,-1)]:
        nose = [(z-sign*.184, h+.071), (z-sign*.11,h+.126), (z,h+.144)]
        sweep(nose, 'aluminium', rounded(.225,.196,.047))
        sweep(nose, 'dark', rounded(.111,.053,.019), .081)
        for k, length, radius, offset in [('paint',.024,.021,.0),('red',.041,.015,.012)]:
            ring = [(cos(t*pi/10)*radius, sin(t*pi/10)*radius) for t in range(20)]
            sweep([(z-sign*(.171+offset),h+.112), (z-sign*(.171+length),h+.112)], k, ring)


def export(name):
    bm.normal_update()
    bm.verts.index_update()
    mesh = bpy.data.meshes.new(name)
    for key in names:
        mesh.materials.append(bpy.data.materials.new(key))
    opaque = [f for f in bm.faces if names[f.material_index] != 'core_glass']
    bmesh.ops.recalc_face_normals(bm,faces=opaque)
    bm.normal_update()
    uv = bm.loops.layers.uv.new('RailUV')
    for f in bm.faces:
        a = max(range(3), key=lambda i: abs(f.normal[i]))
        for loop in f.loops:
            x,y,z=loop.vert.co
            loop[uv].uv = ((-y,z),(x,z),(-y,x))[a]
        f.smooth = True
    for e in bm.edges:
        e.smooth = e.is_manifold and e.calc_face_angle(2.0)<.97
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    print('RAIL', len(mesh.loop_triangles), 'triangles')
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',
        export_texcoords=True,export_normals=True,export_animations=False)


build_rail()
export('balustrade')
