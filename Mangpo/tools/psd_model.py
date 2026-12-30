"""Blender 4.5, run in background. Measurements are art estimates in metres.
The camera on the platform looks from -X to +X. Doors repeat along +Z.
"""
from pathlib import Path
from math import pi, sin, cos, sqrt
import bpy, bmesh, sys
OPENED = '--open' in sys.argv
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parent.parent / 'psd'
ROOT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bm = bmesh.new()
names = ['paint', 'steel', 'aluminium', 'rubber', 'glass', 'dark', 'red', 'stripe']


def vert(x, y, z):
    return bm.verts.new((x, -z, y))


def face(key, ring):
    f = bm.faces.new(ring)
    f.material_index = names.index(key)
    return f


def box(key, x0, x1, y0, y1, z0, z1, bevel=0.0):
    """Rounded edges reflect the linear light, including the reveal around glass."""
    verts = [vert(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    for loop in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1),
                 (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        face(key, [verts[i] for i in loop])
    if bevel:
        edges = set(e for v in verts for e in v.link_edges)
        bmesh.ops.bevel(bm, geom=list(edges), offset=bevel, segments=2, material=names.index(key),
                        affect='EDGES', profile=0.5, clamp_overlap=True)


def disc(key, x, y, z, r, depth, n=12):
    rings = [[vert(a, y+r*sin(t*2*pi/n), z+r*cos(t*2*pi/n)) for t in range(n)] for a in (x, x+depth)]
    face(key, rings[0])
    face(key, rings[1][::-1])
    for i in range(n):
        face(key, [rings[0][i-1], rings[1][i-1], rings[1][i], rings[0][i]])


def fixing(x, y, z):
    disc('steel', x-.00165, y, z, .00625, .002, 10)
    disc('dark', x-.00178, y, z, .0028, .0002, 6)


def pull(z):
    # Brushed surround, inset, lever, key barrel, end fastener.
    box('steel', -.009, .002, 1.056, 1.258, z-.024, z+.024, .005)
    box('dark', -.010, -.008, 1.111, 1.242, z-.017, z+.017, .001)
    box('aluminium', -.016, -.009, 1.118, 1.239, z-.011, z+.011, .003)
    disc('aluminium', -.013, 1.086, z, .012, .005)
    box('dark', -.014, -.012, 1.079, 1.093, z-.0015, z+.0015)
    fixing(-.016, 1.225, z)


def leaf(x, bottom, left, right, sliding, split=False):
    top = 2.242
    width = .043 if sliding else .057
    floor = .108 if sliding else .155
    lintel = 2.194 if sliding else 2.176
    l, r = left+width, right-width
    key = 'aluminium' if sliding else 'paint'
    # Four sections and separate black glazing beads with an inset glass surface.
    box(key, x, x+.048, bottom, top, left, l, .0024)
    box(key, x, x+.048, bottom, top, r, right, .0024)
    box(key, x, x+.048, bottom, floor, l, r, .002)
    box(key, x, x+.048, lintel, top, l, r, .002)
    x += .006
    for a, b in ((l, l+.023), (r-.023, r)):
        box('rubber', x, x+.033, floor, lintel, a, b, .002)
    for a, b in ((floor, floor+.024), (lintel-.024, lintel)):
        box('rubber', x, x+.033, a, b, l+.023, r-.023, .002)
    face('glass', [vert(x+.013, y, z) for y, z in
                   ((floor+.023, l+.022), (floor+.023, r-.022),
                    (lintel-.023, r-.022), (lintel-.023, l+.022))])
    if not sliding:
        if split:
            box('rubber', .002, .034, 1.244, 1.333, l, r, .001)
            box('paint', -.001, .006, 1.257, 1.320, l-.001, r+.001, .002)
        for z in (l+.03, r-.03):
            fixing(x-.006, .108, z)
        # Rear panic bar and anchor ends are seen through the glass.
        box('red', .081, .104, .943, .998, l, r, .004)
        for z in (l-.02, r+.02):
            box('aluminium', .047, .114, .937, 1.001, z-.028, z+.028, .003)


def build():
    pitch = 2.475
    # Recessed sliding leaves between two projecting escape doors.
    for side in (-1, 1):
        def pair(a, b):
            return (a, b) if side == 1 else (-b, -a)
        offset = .937 if OPENED else 0.
        leaf(.153 if OPENED else .072, .019, *pair(.010+offset, 1.016+offset), True)
        # Current reference V60 shows one pair of narrow framed emergency doors
        # beside the slider and an uninterrupted pane on the opposite side.
        if side == -1:
            leaf(0, .013, -2.473, -1.763, False, True)
            leaf(0, .013, -1.759, -1.049, False, True)
            pull(-1.791)
            pull(-1.731)
            box('rubber', .014, .052, .010, 2.246, -1.763, -1.759)
        else:
            leaf(0, .013, 1.049, 2.473, False)
            pull(2.443)
        box('rubber', .157 if OPENED else .076, .198 if OPENED else .117, .018, 2.243, *pair(.0004+offset, .010+offset))
        box('rubber', .012, .058, .013, 2.244, *pair(1.043, 1.049))
        box('steel', .003, .144, .008, 2.245, *pair(1.016, 1.043), .002)
        box('rubber', .007, .133, .015, 2.246, *pair(pitch-.002, pitch))
        for h in (.22, 1.02, 2.04):
            box('steel', -.004, .01, h-.029, h+.029, *pair(1.038, 1.059), .002)
    # Stainless threshold with a recessed runner and anti-slip extrusion.
    box('dark', -.159, .212, .0002, .005, -1.016, 1.016)
    box('aluminium', -.159, .053, .005, .008, -1.015, 1.015, .001)
    for i in range(10):
        x = -.149+i*.019
        box('steel', x, x+.014, .008, .0095, -1.014, 1.014)
    box('steel', .139, .212, .005, .009, -1.014, 1.014)
    box('rubber', .009, .151, .001, .013, -pitch, -1.016)
    box('rubber', .009, .151, .001, .013, 1.016, pitch)
    # Enamel access panels, reveal, shallow directional lens and continuous line.
    box('dark', .021, .185, 2.244, 3.18, -pitch, pitch)
    box('aluminium', -.015, .032, 2.25, 2.296, -pitch, pitch, .0015)
    for y in (2.261, 2.269, 2.277):
        box('steel', -.016, -.015, y, y+.003, -pitch, pitch)
    for a, b in ((-pitch, -1.24), (-1.24, 1.24), (1.24, pitch)):
        for y, h in ((2.298, 2.722), (2.725, 3.18)):
            box('paint', -.016, .03, y, h, a+.0015, b-.0015, .002)
        box('stripe', -.0168, -.0161, 2.299, 2.333, a+.0015, b-.0015)
    box('dark', -.023, -.016, 2.342, 2.375, -.093, .093, .003)
    box('red', -.032, -.022, 2.345, 2.372, -.089, .089, .004)


def export():
    bm.normal_update()
    bm.verts.index_update()
    # Each surface is a planar projection in metres, V pointing down on the front.
    uv = bm.loops.layers.uv.new('PanelUV')
    for f in bm.faces:
        a = max(range(3), key=lambda i: abs(f.normal[i]))
        for loop in f.loops:
            x, y, z = loop.vert.co
            loop[uv].uv = ((-y, z), (x, z), (-y, x))[a]
        f.smooth = True
    for e in bm.edges:
        e.smooth = e.is_manifold and e.calc_face_angle(2.0) < .98
    mesh = bpy.data.meshes.new('MangpoPSD')
    for key in names:
        mesh.materials.append(bpy.data.materials.new(key))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    # Short-radius ambient occlusion excludes all glazing.
    bvh = BVHTree.FromPolygons([v.co for v in mesh.vertices],
                               [f.vertices[:] for f in mesh.polygons if names[f.material_index] != 'glass'])
    colors = mesh.color_attributes.new(name='Occlusion', type='FLOAT_COLOR', domain='POINT')
    n = 32
    samples = []
    for i in range(n):
        z = sqrt(1-(i+.5)/n)
        r = sqrt(1-z*z)
        samples.append(Vector((r*cos(i*2.39996), r*sin(i*2.39996), z)))
    for v in mesh.vertices:
        rot = v.normal.to_track_quat('Z', 'Y')
        hit = 0
        for direction in samples:
            d = bvh.ray_cast(v.co+v.normal*.0004, rot@direction, .085)[3]
            if d is not None:
                hit += 1-d/.085
        shade = 1-.56*hit/n
        colors.data[v.index].color = (shade, shade, shade, 1)
    obj = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    print('PSD:', len(mesh.loop_triangles), 'triangles')
    bpy.ops.export_scene.gltf(filepath=str(ROOT/('opened.glb' if OPENED else 'panel.glb')), export_format='GLB',
        export_texcoords=True, export_normals=True, export_vertex_color='ACTIVE',
        export_all_vertex_colors=True, export_animations=False)


build()
export()
