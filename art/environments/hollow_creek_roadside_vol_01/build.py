"""Build the original Hollow Creek roadside GLBs and collision scenes with Blender."""
from dataclasses import dataclass, field
import json
import math
from pathlib import Path
import struct
import sys
from tempfile import TemporaryDirectory

import bmesh
import bpy
from mathutils import Vector

SOURCE = Path(__file__).resolve().parent
sys.path.insert(0, str(SOURCE))
from surfaces import GUTTER, TILE, make_atlas

ROOT = SOURCE.parents[2]
OUTPUT = ROOT / "game/assets/environments/hollow_creek_roadside_vol_01"


@dataclass
class Mesh:
    name: str
    origin: tuple = (0, 0, 0)
    vertices: list = field(default_factory=list)
    faces: list = field(default_factory=list)
    finishes: list = field(default_factory=list)

    def shape(self, vertices, faces, finish):
        first = len(self.vertices)
        self.vertices.extend(vertices)
        self.faces.extend(tuple(first + i for i in face) for face in faces)
        self.finishes.extend(finish if isinstance(finish, list) else [finish] * len(faces))

    def rings(self, rings, finish, caps=True, sides=None):
        size = len(rings[0])
        faces = []
        for r in range(len(rings)-1):
            a = r * size
            for i in range(size):
                j = (i + 1) % size
                faces.append((a+i, a+j, a+size+j, a+size+i))
        finishes = list(sides) * (len(rings)-1) if sides else [finish] * len(faces)
        if caps:
            faces += [tuple(reversed(range(size))), tuple(range((len(rings)-1)*size, len(rings)*size))]
            finishes += [finish, finish]
        self.shape([v for row in rings for v in row], faces, finishes)

    def box(self, at, size, finish, bevel=0, front=None):
        x,y,z = at
        w,d,h = (n / 2 for n in size)
        if bevel:
            b = min(bevel, w/2, d/2, h/2)
            def octagon(dx,dy,zz):
                cut = b if dx == w else min(b*.3,dx*.3,dy*.3)
                return [(x+u,y+v,z+zz) for u,v in (
                    (-dx+cut,-dy),(dx-cut,-dy),(dx,-dy+cut),(dx,dy-cut),
                    (dx-cut,dy),(-dx+cut,dy),(-dx,dy-cut),(-dx,-dy+cut))]
            rings = [octagon(w-b*.6,d-b*.6,-h),octagon(w,d,-h+b*.6),
                     octagon(w,d,h-b*.6), octagon(w-b*.6,d-b*.6,h)]
        else:
            rings = [[(x+u,y+v,z+k) for u,v in ((-w,-d),(w,-d),(w,d),(-w,d))] for k in (-h,h)]
        self.rings(rings, finish)
        if front:
            # Brand/plate artwork occupies the broad -Y face only.
            index = len(self.finishes) - 2 - (len(rings)-1) * len(rings[0])
            self.finishes[index + (len(rings[0]) if bevel else 0)] = front

    def extrude(self, outline, start, end, finish, axis="y"):
        # Outline is counterclockwise viewed from the positive extrusion axis.
        if axis == "y":
            def pt(u,v,w):
                return (u,w,-v)
        elif axis == "x":
            def pt(u,v,w):
                return (w,u,v)
        else:
            def pt(u,v,w):
                return (u,v,w)
        self.rings([[pt(u,v,w) for u,v in outline] for w in (start,end)], finish)

    def panel(self, outline, front_y, back_y, finish, artwork=None):
        # Outline is counterclockwise as seen by a viewer looking along +Y.
        rings = [[(x,y,z) for x,z in outline] for y in (back_y,front_y)]
        self.rings(rings, finish)
        if artwork:
            self.finishes[-1] = artwork

    def pipe(self, start, end, radius, finish, count=12, tip=None):
        a,b = Vector(start),Vector(end)
        vector = (b-a).normalized()
        u = vector.cross(Vector((0,0,1) if abs(vector.z) < .95 else (0,1,0))).normalized()
        v = vector.cross(u)
        radii = [radius, radius if tip is None else tip]
        rings = [[tuple(p + r*(u*math.cos(i*math.tau/count) + v*math.sin(i*math.tau/count)))
                  for i in range(count)] for p,r in zip((a,b),radii)]
        self.rings(rings, finish)

    def tube(self, start, end, outer, inner, finish, count=16, bore="darksteel"):
        a,b = Vector(start),Vector(end)
        vector = (b-a).normalized()
        u = vector.cross(Vector((0,0,1) if abs(vector.z)<.95 else (0,1,0))).normalized()
        v = vector.cross(u)
        rings = [[tuple(p + r*(u*math.cos(i*math.tau/count)+v*math.sin(i*math.tau/count)))
                  for i in range(count)] for p,r in ((a,outer),(b,outer),(b,inner),(a,inner))]
        self.rings(rings + rings[:1], finish, caps=False)
        self.finishes[-2*count:-count] = [bore]*count

    def bar(self, start, end, width, depth, finish):
        a,b=Vector(start),Vector(end)
        v=(b-a).normalized()
        u=v.cross(Vector((0,0,1) if abs(v.z)<.95 else (0,1,0))).normalized()*width*.5
        w=v.cross(u.normalized())*depth*.5
        self.rings([[tuple(p+s*u+t*w) for s,t in ((-1,-1),(1,-1),(1,1),(-1,1))] for p in (a,b)], finish)

    def bolt(self, at, radius=.012, facing=(0,-1,0), finish="steel"):
        self.pipe(at, tuple(Vector(at) + Vector(facing)*radius*.51), radius, finish, count=6)

    def make_blender_mesh(self, material, tiles, atlas_size):
        mesh = bpy.data.meshes.new(self.name)
        origin = Vector(self.origin)
        mesh.from_pydata([Vector(p)-origin for p in self.vertices], [], self.faces)
        mesh.update()
        if mesh.validate(verbose=False):
            raise ValueError(f"Invalid generated topology for {self.name}")
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.location = origin
        mesh.materials.append(material)
        uv = mesh.uv_layers.new(name="Surface Atlas")
        for face, finish in zip(mesh.polygons, self.finishes):
            nx,ny,nz = face.normal
            axis = max(range(3), key=lambda i: abs(face.normal[i]))
            if axis == 0:
                u,v = (1,0,0) if nx > 0 else (-1,0,0), 2
                project = lambda p: (p[1]*u[0], p[v])
            elif axis == 1:
                project = lambda p: (p[0] * (1 if ny < 0 else -1), p[2])
            else:
                project = lambda p: (p[0], p[1]*(1 if nz > 0 else -1))
            points = [project(mesh.vertices[i].co) for i in face.vertices]
            lo = [min(p[i] for p in points) for i in (0,1)]
            hi = [max(p[i] for p in points) for i in (0,1)]
            # Artwork covers the face. On small fasteners use a tighter cropped
            # part of the tile, preserving believable scale for the surface grain.
            full = finish in {"park_sign","dock_sign","timing_sign","display","utility","drawer","drained",
                              "salvage","culvert","hazard","timing_control"} or finish.startswith("lot_")
            tile_x,tile_y = tiles[finish]
            for loop, point in zip(face.loop_indices, points):
                unit = []
                for i in range(2):
                    span = hi[i]-lo[i]
                    extent = 1. if full else min(1., max(.21, span/.41))
                    unit.append(.5 if span < 1e-8 else (1-extent)/2 + extent*(point[i]-lo[i])/span)
                u = (tile_x+GUTTER+.5 + unit[0]*(TILE-2*GUTTER-1))/atlas_size[0]
                v = 1 - (tile_y+GUTTER+.5 + (1-unit[1])*(TILE-2*GUTTER-1))/atlas_size[1]
                uv.data[loop].uv = (u,v)
        triangulated = bmesh.new()
        triangulated.from_mesh(mesh)
        bmesh.ops.triangulate(triangulated, faces=list(triangulated.faces),
                              quad_method="BEAUTY", ngon_method="BEAUTY")
        triangulated.to_mesh(mesh)
        triangulated.free()
        mesh.update()
        return obj


@dataclass
class Asset:
    key: str
    label: str
    group: str
    notes: str
    opening: str = ""
    meshes: list = field(default_factory=list)
    colliders: list = field(default_factory=list)
    sockets: dict = field(default_factory=dict)

    def mesh(self, name, origin=(0,0,0)):
        mesh = Mesh(name, origin)
        self.meshes.append(mesh)
        return mesh

    def collision(self, name, at, size):
        self.colliders.append((name, at, size))


def mailbox():
    a = Asset("mailbox_cluster", "Weathered mailbox cluster", "Hollow Creek Trailer Park",
              "Ground origin under the rack. Face +Z toward the mail route. The 01–04 doors are baked and fixed.")
    m = a.mesh("Four Rural Mailboxes")
    for x in (-.69,.69):
        m.box((x,.04,.43),(.125,.12,.86),"woodgray",.012)
        m.box((x,.04,.08),(.13,.126,.153),"wood",.004)
        for y in (-.032,.103):
            m.bolt((x,y,.76),.016, (0,-1 if y < 0 else 1,0), "galv")
        m.bar((x,.048,.48),(x*.52,.048,.789),.06,.075,"wood")
        a.collision("RackPost"+("L" if x<0 else "R"),(x,.04,.41),(.135,.135,.82))
    m.box((0,.045,.812),(1.79,.17,.103),"woodgray",.01)
    m.box((0,.01,.882),(1.94,.47,.072),"wood",.012)
    for i,(x,theme) in enumerate(zip((-.71,-.237,.233,.705),("cream","sage","teal","cream")),1):
        y=(i%2)*.021
        z=.918
        contour=[(x-.166,z),(x+.166,z),(x+.166,z+.164),(x+.129,z+.239),
                 (x+.063,z+.274),(x-.070,z+.273),(x-.133,z+.230),(x-.166,z+.157)]
        m.panel(contour, y-.255,y+.255,theme)
        rim=[(x+(px-x)*1.03,z+(pz-z)*1.035) for px,pz in contour]
        m.panel(rim,y-.266,y-.248,"darksteel")
        door=[(x+(px-x)*.96,z+.008+(pz-z)*.96) for px,pz in contour]
        m.panel(door,y-.274,y-.265,theme,f"lot_{i}")
        m.box((x,y-.280,z+.219),(.075,.022,.015),"steel",.003)
        m.pipe((x-.085,y-.281,z+.021),(x+.085,y-.281,z+.021),.012,"darksteel",8)
        for t in (-.112,.112):
            m.bolt((x+t,y-.275,z+.027),.009)
        raise_flag=i==3
        zz=z+(.215 if raise_flag else .133)
        m.bar((x+.169,y+.071,z+.099),(x+.169,y+(.071 if raise_flag else -.10),zz),.022,.012,"red")
        m.box((x+.177,y+(.049 if raise_flag else -.114),zz),(.018,.067,.042),"red",.004)
    a.collision("MailboxRack",(0,0,1.012),(1.78,.52,.365))
    return a


def utility():
    a=Asset("utility_pedestal","Utility service pedestal","Hollow Creek Trailer Park",
            "Ground origin at the concrete pad. Face +Z out from the lot. Closed 120/240 V service enclosure.")
    m=a.mesh("Weathered Service Pedestal")
    m.box((0,0,.045),(.52,.44,.09),"concrete",.027)
    m.box((0,.015,.431),(.23,.158,.73),"sage",.018)
    m.box((0,0,.13),(.26,.20,.068),"grime",.006)
    m.box((0,-.016,.722),(.311,.208,.40),"black",.021)
    m.box((0,-.034,.726),(.297,.232,.371),"sage",.018)
    m.box((0,-.158,.728),(.260,.021,.326),"sage",.007,"utility")
    m.box((0,-.02,.932),(.341,.26,.041),"cream",.012)
    m.box((0,-.146,.547),(.155,.022,.014),"rust",.003)
    for z in (.65,.795):
        m.pipe((-.140,-.162,z-.032),(-.140,-.162,z+.032),.015,"darksteel",8)
    m.bolt((.101,-.173,.687),.014,finish="darksteel")
    for y in (-.15,.16):
        for x in (-.19,.19):
            m.bolt((x,y,.087),.016,(0,0,1),"galv")
    for x in (-.070,.070):
        m.pipe((x,.107,.092),(x,.107,.51),.019,"galv",10)
        m.pipe((x,.107,.143),(x,.107,.195),.027,"darksteel",10)
    a.collision("Pedestal",(0,0,.469),(.33,.29,.938))
    return a


def porch():
    a=Asset("concrete_porch","Concrete porch and steps","Hollow Creek Trailer Park",
            "Ground origin at the midpoint of the rear edge. Front projects 2.28 m in +Z. Landing surface is 0.68 m above grade.",
            "Stairs 1.04 m wide. Landing 1.84 m wide × 1.14 m deep. Four 0.17 m rises.")
    m=a.mesh("Cast Steps and Galvanized Handrails")
    land_outline=[(-.92,.0),(.92,.0),(.92,.61),(.87,.68),(-.87,.68),(-.92,.61)]
    m.panel(land_outline,-1.14,0,"concrete")
    m.box((0,-.57,.039),(1.854,1.146,.077),"grime",.008)
    stair_section=[(-2.265,0),(-1.139,0),(-1.139,.51),(-1.515,.51),
                   (-1.515,.34),(-1.890,.34),(-1.890,.17),(-2.265,.17)]
    m.extrude(stair_section,-.52,.52,"concrete",axis="x")
    for i in range(3):
        height=.17*(3-i)
        front=-1.515-.375*i
        m.box((0,front+.016,height-.015),(1.055,.059,.031),"concrete",.007)
        m.box((0,front-.001,height-.046),(1.006,.005,.009),"grime",.001)
        a.collision(f"Step{i+1}",(0,front+.1875,height/2),(1.04,.375,height))
    m.box((0,-1.104,.642),(1.75,.072,.024),"grime",.004)
    a.collision("Landing",(0,-.57,.34),(1.84,1.14,.68))
    for x in (-.497,.497):
        stations=[(-2.13,.17),(-1.36,.51),(-.91,.68),(-.21,.68)]
        for y,z in stations:
            m.box((x,y,z+.012),(.078,.082,.024),"darksteel",.004)
            m.pipe((x,y,z+.024),(x,y,z+.871),.022,"darksteel",8)
            for s in (-1,1):
                m.bolt((x,y+s*.031,z+.024),.008,(0,0,1),"galv")
        for lift,r in ((.88,.023),(.53,.014)):
            path=[(x,y,z+lift) for y,z in stations]
            for p,q in zip(path,path[1:]):
                m.pipe(p,q,r,"galv" if lift==.88 else "darksteel",10)
                m.pipe((q[0],q[1],q[2]-.006),(q[0],q[1],q[2]+.006),r,"galv",10)
            for p in (path[0],path[-1]):
                m.pipe(p,(p[0],p[1],p[2]-.086),r,"galv",10)
        valid="Left" if x<0 else "Right"
        # Segment proxies leave the stair and landing approach unobstructed.
        for i,(y,z) in enumerate(stations):
            a.collision(f"{valid}Post{i}",(x,y,z+.435),(.06,.06,.87))
        for i,((y1,z1),(y2,z2)) in enumerate(zip(stations,stations[1:])):
            at = (x,(y1+y2)/2,(z1+z2)/2+.88)
            size = (.055,math.hypot(y2-y1,z2-z1),.055)
            a.colliders.append((f"{valid}Rail{i}",at,size,math.atan2(z2-z1,y2-y1)))
    return a


def park_sign():
    a=Asset("park_entrance_sign","Hollow Creek entrance sign","Hollow Creek Trailer Park",
            "Ground origin centered between posts. Face +Z toward arriving traffic. Set on the verge beside the 11.5 m Hollow Creek Lane.",
            "Freestanding roadside sign. 2.48 m between post centers. No road-spanning opening.")
    m=a.mesh("Timber Posts and Painted Entrance Board")
    for x in (-1.24,1.24):
        m.box((x,.04,.083),(.28,.27,.166),"concrete",.022)
        m.box((x,.04,1.142),(.186,.177,2.116),"woodgray",.014)
        m.box((x,.04,2.206),(.225,.220,.046),"darksteel",.012)
        m.box((x,.04,.178),(.20,.195,.115),"wood",.006)
        m.bar((x,.087,.82),(x*.53,.087,1.27),.074,.074,"wood")
        for z in (1.333,1.914):
            m.bolt((x,-.119,z),.023,finish="rust")
        a.collision("Post"+("L" if x<0 else "R"),(x,.04,1.11),(.22,.21,2.22))
    outline=[(-1.43,1.17),(1.43,1.17),(1.51,1.25),(1.51,1.97),(1.39,2.10),
             (.85,2.17),(-.85,2.17),(-1.39,2.10),(-1.51,1.97),(-1.51,1.25)]
    m.panel(outline,-.119,.016,"wood")
    inner=[(x*.973,1.675+(z-1.675)*.93) for x,z in outline]
    m.panel(inner,-.131,-.115,"sage","park_sign")
    for x in (-1.24,1.24):
        for z in (1.336,1.916):
            m.bolt((x,-.132,z),.017,finish="galv")
    a.collision("Signboard",(0,-.065,1.674),(3.0,.147,.98))
    return a


def culvert():
    a=Asset("culvert_headwall","Culvert headwall","Country Roads",
            "Ground origin at the headwall face. Inlet points +Z, ditch lies forward, pipe extends behind into the bank.",
            "1.11 m clear corrugated bore. 1.66 m headwall width between wing roots. Face height 1.47 m.")
    m=a.mesh("Precast Headwall and Corrugated Bore")
    radius, center, count = .609, .669, 24
    spokes = [(math.cos(i*math.tau/count),math.sin(i*math.tau/count)) for i in range(count)]
    rim = [(x*radius,center+z*radius) for x,z in spokes]
    # Cast jamb courses connect the actual circular opening to a rectangular perimeter.
    outer = []
    for x,z in spokes:
        reach = min(.83 / max(abs(x), 1e-8), ((1.39-center) if z>0 else center) / max(abs(z),1e-8))
        outer.append((x*reach,center+z*reach))
    contours = [outer,rim,rim,outer]
    rings = [[(x,y,z) for x,z in contour] for y,contour in zip((-.013,-.013,.39,.39),contours)]
    m.rings(rings + rings[:1],"concrete",caps=False)
    m.box((0,.187,1.426),(1.80,.47,.09),"concrete",.018)
    m.box((0,-.171,.046),(1.72,.346,.092),"concrete",.019)
    m.box((0,-.346,.026),(1.87,.13,.052),"grime",.01)
    m.tube((0,-.041,center),(0,1.31,center),.607,.56,"galv",24,"darksteel")
    m.tube((0,-.055,center),(0,-.015,center),.625,.56,"steel",24)
    for i in range(14):
        y=.045+i*.087
        m.tube((0,y,center),(0,y+.026,center),.568,.554,"darksteel",24,"steel")
    for sign in (-1,1):
        e=sign
        # Tapered return wings widen toward the ditch, leaving the apron open.
        m.shape([(e*x,y,z) for x,y,z in
                 ((.81,.168,0),(.81,.168,1.25),(.93,.23,1.25),(.93,.23,0),
                  (1.39,-.59,0),(1.39,-.59,.32),(1.51,-.57,.32),(1.51,-.57,0))],
                [(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0),(0,1,2,3),(4,7,6,5)] if e>0
                else [(1,5,4,0),(2,6,5,1),(3,7,6,2),(0,4,7,3),(3,2,1,0),(5,6,7,4)],"concrete")
        m.box((e*.735,-.022,.39),(.09,.014,.45),"grime",.006)
        m.bolt((e*.722,-.017,.854),.015,finish="rust")
        a.collision("Jamb"+("L" if e<0 else "R"),(e*.72,.174,.675),(.23,.39,1.35))
    m.box((0,-.015,1.323),(.33,.01,.113),"concrete",0,"culvert")
    a.collision("Lintel",(0,.18,1.373),(1.65,.37,.186))
    a.collision("Apron",(0,-.16,.041),(1.72,.36,.082))
    for e in (-1,1):
        for i in range(3):
            y=.095-i*.245
            height=1.04-i*.29
            a.collision(f"Wing{'L' if e<0 else 'R'}_{i}",(e*(.9+i*.185), y,height*.5),(.32,.265,height))
    return a


W_PROFILE = [(-.066,.51),(-.040,.535),(-.032,.558),(-.070,.592),(-.090,.621),
             (-.087,.643),(-.063,.666),(-.035,.693),(-.061,.721),(-.087,.754),
             (-.089,.779),(-.066,.815),(-.071,.840)]


def guardrail_wire(m, stations):
    # Plate side, hem, and reverse side share the same section on both modules.
    profile = W_PROFILE + [(y+.014,z) for y,z in reversed(W_PROFILE)]
    area = sum(y1*z2-y2*z1 for (y1,z1),(y2,z2) in zip(profile,profile[1:]+profile[:1]))
    if area < 0:
        profile.reverse()
    m.rings([[(x,y+shift,z) for y,z in profile] for x,shift in stations], "galv", caps=False,
            sides=["darksteel" if i in (0,12,13,25) else "galv" for i in range(len(profile))])


def guard_post(m, x, y, z=.805):
    m.box((x,y,z/2),(.114,.125,z),"darksteel",.005)
    for dx in (-.052,.052):
        m.box((x+dx,y,z/2),(.024,.17,z),"galv",.005)
    m.box((x,y-.083,.66),(.23,.11,.253),"woodgray",.009)
    for dz in (-.108,.089):
        m.bolt((x,y-.236,.681+dz),.021,finish="galv")
    m.box((x,y-.010,.816),(.13,.188,.022),"galv",.005)


def guard_end():
    a=Asset("guardrail_terminal","Rural guardrail terminal","Country Roads",
            "Bolt/join origin at the rail seam. Terminal extends toward −X. The repeatable section starts at this same origin and continues toward +X. Traffic side +Z.",
            "Verge hardware for a 7.5 m example two-lane road bed. Place face at least 0.6 m back from the paved edge. Seam at X=0, Y=0, Z=0.")
    m=a.mesh("Flared W-Beam and Energy Absorbing Terminal")
    guardrail_wire(m,[(-2.52,.27),(-1.98,.20),(-.88,.072),(0,0)])
    for x,y in ((-2.20,.427),(-.65,.195)):
        guard_post(m,x,y)
    m.box((-2.54,.245,.665),(.31,.403,.325),"darksteel",.065)
    m.box((-2.70,.235,.666),(.099,.446,.358),"darksteel",.040)
    m.box((-2.73,.026,.667),(.169,.035,.300),"gold",.012,"hazard")
    for z in (.554,.770):
        m.bolt((-2.705,.016,z),.016,finish="darksteel")
    m.box((-2.74,.226,.665),(.05,.292,.207),"rubber",.017)
    m.box((-2.769,.226,.665),(.018,.27,.173),"gold",.008)
    for y in (.126,.326):
        m.bolt((-2.783,y,.665),.016,(-1,0,0),"steel")
    m.box((-2.695,.001,.671),(.088,.022,.057),"white",.004)
    guard_collisions(a,[(-2.79,.27),(-1.98,.2),(-.88,.072),(0,0)],((-2.20,.427),(-.65,.195)))
    a.sockets["rail_seam"]=(0,0,0)
    return a


def guard_section():
    a=Asset("guardrail_section","Repeatable W-beam guardrail","Country Roads",
            "Ground origin at the start seam. Copy in +X at 3.81 m intervals. Traffic side +Z. Rotate whole runs on curves, adjusting joins to match.",
            "3.81 m module length. W-beam face spans 0.51–0.84 m above installed grade. Near-side offset follows the terminal.")
    m=a.mesh("W-Beam Guardrail and Offset Blocks")
    guardrail_wire(m,[(0,0),(3.81,0)])
    posts=((.9525,.145),(2.8575,.145))
    for x,y in posts:
        guard_post(m,x,y)
        m.box((x,-.091,.812),(.115,.022,.052),"amber",.004)
    for x in (.080,.139,3.673,3.730):
        for z in (.571,.773):
            m.bolt((x,-.080 if z>.70 else -.054,z),.015,finish="darksteel")
    guard_collisions(a,[(0,0),(3.81,0)],posts)
    a.sockets.update(start=(0,0,0),end=(3.81,0,0))
    return a


def guard_collisions(asset, stations, posts):
    for i,((x1,y1),(x2,y2)) in enumerate(zip(stations,stations[1:])):
        at=((x1+x2)/2,(y1+y2)/2-.043,.669)
        size=(math.hypot(x2-x1,y2-y1),.15,.345)
        asset.colliders.append((f"Beam{i}",at,size,0,math.atan2(y2-y1,x2-x1)))
    for i,(x,y) in enumerate(posts):
        asset.collision(f"Post{i}",(x,y,.41),(.17,.19,.82))


def markers():
    a=Asset("driveway_marker_pair","Gravel driveway marker pair","Country Roads",
            "Center pivot on the driveway centerline at grade. Reflectors face approaching traffic (+Z) and departures. Marker nodes can be repositioned individually.",
            "3.60 m clear between post faces. Centers ±1.836 m from the driveway centerline.")
    for side in (-1,1):
        x=side*1.836
        m=a.mesh("Left Marker" if side<0 else "Right Marker",(x,0,0))
        m.box((x,0,.463),(.072,.064,.926),"woodgray",.008)
        m.box((x,0,.068),(.074,.067,.136),"grime",.003)
        m.box((x,0,.908),(.095,.083,.058),"darksteel",.007)
        for y,direction in ((-.036,-1),(.036,1)):
            m.box((x,y,.766),(.065,.019,.185),"darksteel",.008)
            m.box((x,y+direction*.012,.766),(.050,.008,.154),"amber" if side<0 else "white",.004)
            for z in (.679,.855):
                m.bolt((x,y+direction*.012,z),.006,(0,direction,0),"galv")
        a.collision("LeftMarker" if side<0 else "RightMarker",(x,0,.467),(.088,.078,.934))
    return a


def pallet():
    a=Asset("salvage_parts_pallet","Salvage parts pallet","Starter Salvage Garage",
            "Centered ground pivot. Long fork openings face +Z and −Z. Fits a 1.22 × 1.03 m staging footprint.")
    m=a.mesh("Fork Pallet and Strapped Return Cores")
    for x in (-.474,0,.474):
        m.box((x,0,.0425),(.118,1.03,.085),"wood",.007)
        for y in (-.411,0,.411):
            m.box((x,y,.119),(.134,.200,.16),"woodgray",.009)
    for i,y in enumerate((-.441,-.261,-.083,.095,.270,.440)):
        m.box((0,y,.212),(1.22,.136+(i%2)*.023,.043),"woodgray" if i%3==0 else "wood",.007)
        for x in (-.469,0,.469):
            for dy in (-.043,.041):
                m.bolt((x,y+dy,.233),.004,(0,0,1),"darksteel")
    m.box((-.21,-.065,.303),(.56,.59,.144),"wood",.014)
    for x in (-.434,.014):
        m.box((x,-.071,.436),(.085,.54,.243),"woodgray",.009)
    for z in (.391,.522):
        m.box((-.210,-.340,z),(.555,.077,.111),"wood",.009)
        m.box((-.210,.202,z),(.555,.075,.111),"wood",.009)
    m.box((-.21,-.384,.467),(.284,.015,.088),"woodgray",.004,"salvage")
    m.box((-.21,-.07,.508),(.34,.36,.148),"darksteel",.034)
    m.tube((-.21,-.08,.533),(-.21,-.08,.667),.153,.089,"steel",12)
    m.tube((-.21,-.08,.649),(-.21,-.08,.673),.176,.084,"darksteel",12)
    for i in range(6):
        angle=i*math.tau/6
        m.bolt((-.21+.127*math.cos(angle),-.08+.127*math.sin(angle),.673),.014,(0,0,1),"galv")
    m.box((.332,.064,.276),(.365,.620,.085),"woodgray",.013)
    m.pipe((.32,-.178,.421),(.32,.295,.421),.128,"teal",14)
    for y in (-.199,-.167,.218,.268):
        m.tube((.32,y,.421),(.32,y+.039,.421),.143,.083,"darksteel",12)
    m.tube((.32,-.225,.421),(.32,-.197,.421),.123,.058,"steel",12)
    m.pipe((.32,-.228,.421),(.32,-.239,.421),.032,"rust",8)
    for y in (-.122,.170):
        m.bar((.165,y,.307),(.231,y,.53),.033,.011,"gold")
        m.bar((.231,y,.53),(.41,y,.53),.033,.011,"gold")
        m.bar((.41,y,.53),(.486,y,.307),.033,.011,"gold")
        m.box((.39,y,.535),(.040,.048,.014),"darksteel",.004)
    a.collision("Deck",(0,0,.115),(1.22,1.03,.23))
    a.collision("CoreCrate",(-.212,-.08,.451),(.56,.61,.443))
    a.collision("Regulator",(.327,.038,.395),(.37,.64,.318))
    return a


def tool_chest():
    a=Asset("rolling_tool_chest","Rolling tool chest","Starter Salvage Garage",
            "Ground pivot between caster pairs. Drawers and push handle face +Z and +X respectively. Use as a closed prop.")
    m=a.mesh("Worn Mechanics Chest with Castors")
    for x in (-.417,.417):
        for y in (-.193,.193):
            m.box((x,y,.168),(.12,.121,.031),"darksteel",.006)
            m.pipe((x,y,.095),(x,y,.161),.035,"galv",10)
            for j in (-1,1):
                m.box((x+j*.030,y-.009,.106),(.011,.055,.076),"darksteel",.006)
            m.pipe((x-.023,y-.024,.055),(x+.023,y-.024,.055),.055,"rubber",16)
            m.pipe((x-.034,y-.024,.055),(x+.034,y-.024,.055),.024,"steel",10)
    m.box((0,0,.191),(1.065,.54,.067),"darksteel",.017)
    m.box((0,.007,.559),(1.025,.51,.751),"red",.023)
    m.box((0,-.25,.553),(.965,.035,.714),"black",.006)
    for index,(z,h) in enumerate(((.298,.151),(.470,.164),(.606,.094),(.713,.099),(.822,.099))):
        m.box((0,-.276,z),(.925,.045,h),"red",.012,"drawer" if index==4 else None)
        m.box((0,-.302,z+h*.31),(.88,.034,.024),"steel",.005)
        m.box((0,-.327,z+h*.31),(.61,.021,.013),"darksteel",.004)
    for x in (-.475,.475):
        m.box((x,-.265,.566),(.041,.03,.711),"red",.007)
        for z in (.227,.902):
            m.bolt((x,-.284,z),.012,finish="galv")
    for y in (-.149,.149):
        m.box((.522,y,.811),(.024,.067,.083),"steel",.009)
        m.pipe((.527,y,.825),(.664,y,.825),.017,"steel",10)
    m.pipe((.661,-.149,.825),(.661,.149,.825),.020,"darksteel",12)
    m.pipe((.662,-.12,.825),(.662,.12,.825),.022,"rubber",12)
    m.box((0,0,.936),(1.072,.554,.033),"steel",.010)
    m.box((0,0,.960),(1.029,.513,.021),"rubber",.008)
    for y in (-.247,.247):
        m.box((0,y,.969),(1.015,.018,.020),"darksteel",.003)
    m.bolt((.405,-.304,.846),.014,finish="darksteel")
    a.collision("Cabinet",(0,0,.553),(1.07,.61,.853))
    a.collision("CastorBase",(0,0,.088),(.977,.52,.176))
    return a


def cradle():
    a=Asset("hover_lift_module_cradle","Drained lift-module cradle","Starter Salvage Garage",
            "Ground pivot centered under the service stand. Supports one removed FORGE 07 lift unit. Remove the LiftModule node to dress an empty cradle.",
            "Cradle clear seating span approx. 1.23 × 0.76 m. This is a bench stand for a removed module.")
    m=a.mesh("Cradle Frame")
    for x in (-.775,.775):
        m.box((x,0,.067),(.127,1.201,.116),"darksteel",.008)
        for y in (-.489,.489):
            m.box((x,y,.025),(.208,.163,.05),"rubber",.007)
            for dx in (-.077,.077):
                m.bolt((x+dx,y,.05),.013,(0,0,1),"darksteel")
        for y in (-.39,.39):
            m.bar((x,y,.113),(x*.796,y,.443),.08,.092,"gold")
            m.box((x*.796,y,.457),(.185,.246,.07),"darksteel",.012)
            m.box((x*.796,y,.501),(.177,.224,.046),"rubber",.012)
        m.box((x,.0,.154),(.087,.98,.061),"gold",.009)
    for y in (-.463,.463):
        m.box((0,y,.109),(1.49,.109,.106),"gold",.008,"hazard" if y<0 else None)
        m.box((0,y,.220),(1.27,.062,.084),"darksteel",.008)
    m.box((0,0,.266),(1.524,.849,.043),"steel",.016)
    m.box((0,0,.29),(1.424,.762,.009),"grime",.004)
    for x in (-.73,.73):
        m.box((x,0,.31),(.064,.812,.067),"rust",.008)
    for y in (-.398,.398):
        m.box((0,y,.31),(1.452,.057,.067),"darksteel",.008)
    m.box((-.45,-.534,.217),(.280,.033,.137),"gold",.008,"drained")
    for x in (-.55,-.345):
        m.bolt((x,-.554,.215),.009,finish="darksteel")
    m.bar((.63,-.47,.374),(.81,-.555,.466),.038,.034,"darksteel")
    m.box((.831,-.556,.484),(.141,.103,.064),"darksteel",.008)
    module=a.mesh("LiftModule",(0,0,.52))
    profile=[(-.648,.49),(.648,.49),(.699,.54),(.636,.77),(.498,.845),
             (-.498,.845),(-.636,.77),(-.699,.54)]
    module.panel(profile,-.349,.349,"cream")
    module.box((0,-.019,.499),(1.178,.578,.098),"darksteel",.035)
    for x in (-.415,.415):
        module.box((x,0,.867),(.305,.506,.069),"darksteel",.017)
        for z in (.587,.704):
            module.box((x,-.353,z),(.253,.021,.032),"rubber",.005)
        for xx in (x-.10,x+.1):
            module.bolt((xx,-.353,.742),.017,finish="steel")
        for y in (-.192,.192):
            module.bolt((x,y,.904),.023,(0,0,1),"steel")
    module.tube((0,-.367,.654),(0,-.46,.654),.131,.080,"steel",16)
    module.tube((0,-.451,.654),(0,-.479,.654),.113,.075,"darksteel",16)
    module.pipe((0,-.409,.654),(0,-.458,.654),.051,"rust",10)
    module.tube((0,.017,.813),(0,.017,.948),.178,.103,"galv",16)
    module.tube((0,.017,.935),(0,.017,.96),.163,.103,"darksteel",16)
    for i in range(8):
        t=math.tau*i/8
        module.bolt((.134*math.cos(t),.017+.134*math.sin(t),.961),.014,(0,0,1),"steel")
    for side in (-1,1):
        x=side*.575
        module.tube((x,.106,.815),(x,.106,.904),.070,.047,"darksteel",12)
        module.pipe((x,.106,.89),(side*.649,.166,.952),.036,"rust",10)
        module.pipe((side*.649,.166,.952),(side*.739,.241,.917),.033,"darksteel",10)
        module.tube((side*.721,.224,.925),(side*.761,.260,.903),.043,.028,"steel",10)
    for i in range(4):
        module.box((-.285+.19*i,.348,.674),(.09,.025,.131),"black",.007)
    a.collision("Frame",(0,0,.196),(1.70,1.2,.39))
    a.collision("Module",(0,0,.669),(1.43,.78,.58))
    return a


def dock():
    a=Asset("forge_loading_dock_shelter","FORGE loading-dock shelter","FORGE Factory and Proving Grounds",
            "Ground origin at the center of the rear mounting line. Set the rear frame against the warehouse face. Trucks approach from +Z.",
            "3.13 m minimum clear at dock bumpers × 3.72 m below the curtain. Lowest under-canopy light at 4.09 m.")
    m=a.mesh("Dock Canopy, Curtain and Steel Portal")
    for x in (-1.96,1.96):
        m.box((x,-.087,.112),(.51,.414,.224),"concrete",.026)
        m.box((x,-.083,.235),(.393,.32,.059),"darksteel",.008)
        m.box((x,-.082,2.245),(.245,.224,4.059),"teal",.017)
        m.box((x,-.095,3.974),(.32,.359,.34),"darksteel",.012)
        m.box((x,-.17,2.552),(.32,.053,.31),"steel",.01)
        m.box((x,-.193,.927),(.305,.043,.521),"gold",.006,"hazard")
        for dx in (-.128,.128):
            for y in (-.175,.05):
                m.bolt((x+dx,y,.267),.018,(0,0,1),"galv")
        for z in (1.265,2.746,4.03):
            m.bolt((x,-.198,z),.026,finish="galv")
        m.bar((x,-.11,3.11),(x,-1.49,4.13),.102,.159,"darksteel")
        m.bar((x,-.065,4.445),(x,-1.705,4.213),.15,.204,"teal")
        # C-track and compression pads have actual depth and side seams.
        px=math.copysign(1.727,x)
        m.box((px,-.312,1.993),(.319,.239,3.644),"darksteel",.029)
        m.box((px,-.462,2.065),(.254,.129,3.39),"rubber",.021)
        for z in (.534,1.082,1.633,2.183,2.731,3.278,3.719):
            m.box((px,-.531,z),(.228,.012,.028),"darksteel",.005)
        m.box((px,-.51,.326),(.315,.246,.318),"black",.027)
        for z in (.234,.423):
            m.bolt((px,-.632,z),.019,finish="steel")
        a.collision("Portal"+("L" if x<0 else "R"),(x,-.10,2.087),(.46,.40,4.174))
        a.collision("Curtain"+("L" if x<0 else "R"),(px,-.407,1.99),(.32,.28,3.62))
    m.box((0,-.304,3.922),(3.74,.383,.42),"darksteel",.019)
    m.box((0,-.494,3.9),(3.70,.204,.36),"rubber",.021)
    for x in (-1.46,-.912,-.365,.183,.731,1.279):
        m.box((x,-.599,3.892),(.029,.019,.31),"darksteel",.005)
    m.box((0,-1.67,4.249),(4.59,.219,.25),"darksteel",.014)
    m.box((0,-.036,4.422),(4.51,.124,.198),"darksteel",.008)
    for i in range(20):
        x=(i-9.5)*.232
        # Corrugations are shallow angular folds in an old galvanized canopy skin.
        profile=[(x-.116,0),(x-.078,.015),(x-.051,.047),(x+.051,.047),
                 (x+.078,.015),(x+.116,0)]
        m.shape([(u,y,z+off) for y,z in ((-.046,4.529),(-1.81,4.354)) for u,off in profile],
                [(i,i+6,i+7,i+1) for i in range(5)],"galv")
    m.box((0,-1.778,4.317),(4.667,.104,.143),"teal",.012)
    for x in (-1.6,-.8,0,.8,1.6):
        m.bolt((x,-1.832,4.31),.018,finish="steel")
    m.box((0,-1.829,4.378),(1.951,.081,.543),"black",.033,"dock_sign")
    for x in (-.909,.909):
        for z in (4.15,4.595):
            m.bolt((x,-1.872,z),.015,finish="steel")
    for x in (-1.30,1.30):
        m.box((x,-1.226,4.152),(.56,.139,.088),"darksteel",.012)
        m.box((x,-1.229,4.104),(.484,.097,.030),"light",.007)
    m.pipe((2.175,-1.736,4.281),(2.175,-.122,4.281),.029,"galv",10)
    m.pipe((2.175,-.122,4.281),(2.175,-.122,.536),.028,"galv",10)
    m.pipe((2.175,-.122,.536),(2.175,-.236,.440),.028,"darksteel",10)
    a.collision("TopCurtain",(0,-.36,3.94),(3.79,.47,.44))
    a.collision("Canopy",(0,-.91,4.401),(4.65,1.85,.22))
    a.sockets["wall"]=(0,0,0)
    return a


def gantry():
    a=Asset("forge_timing_gantry","FORGE two-lane timing gantry","FORGE Factory and Proving Grounds",
            "Origin on road centerline directly under the truss. Drivers approach from +Z. The span and each pier are separate meshes with their own assembly pivots.",
            "7.50 m two-lane road (2 × 3.75 m); 9.00 m minimum clear between footing edges; 5.25 m minimum under suspended lane equipment.")
    for side in (-1,1):
        x=side*4.90
        m=a.mesh("LeftPier" if side<0 else "RightPier",(x,0,0))
        m.box((x,0,.142),(.800,1.14,.284),"concrete",.041)
        m.box((x,0,.31),(.692,.90,.067),"darksteel",.009)
        for dx in (-.263,.263):
            for y in (-.347,.347):
                m.bolt((x+dx,y,.346),.039,(0,0,1),"rust")
        for y in (-.304,.304):
            m.box((x,y,2.977),(.250,.239,5.27),"teal",.014)
            m.box((x,y,.830),(.256,.245,.831),"gold",.012,"hazard" if y<0 else None)
            for yy in (-.075,.075):
                m.bar((x+side*.273,y+yy,.35),(x+side*.108,y+yy,.715),.045,.072,"darksteel")
        for z in (1.585,3.206,4.708,5.565):
            m.box((x,0,z),(.25,.676,.108),"teal",.008)
        for i,(low,high) in enumerate(((1.625,3.162),(3.25,4.66),(4.75,5.53))):
            m.bar((x,-.291*(-1)**i,low),(x,.291*(-1)**i,high),.069,.082,"darksteel")
        m.box((x,0,5.59),(.56,1.01,.086),"steel",.009)
        for dx in (-.228,.228):
            for y in (-.387,.387):
                m.bolt((x+dx,y,5.636),.029,(0,0,1),"galv")
        out=x+side*.168
        m.box((out,-.266,1.48),(.225,.324,.434),"darksteel",.015)
        m.box((out,-.436,1.48),(.209,.028,.408),"sage",.011,"timing_control")
        m.bolt((out+side*.07,-.452,1.506),.013,finish="darksteel")
        m.pipe((out,-.244,.349),(out,-.244,1.292),.025,"galv",10)
        for z in (.89,2.57,4.06):
            m.box((out,.153,z),(.049,.058,.042),"galv",.006)
        m.pipe((out,.149,1.686),(out,.149,5.523),.022,"darksteel",10)
        a.collision("Footing"+("L" if side<0 else "R"),(x,0,.142),(.80,1.14,.284))
        a.collision("Pier"+("L" if side<0 else "R"),(x,0,2.927),(.31,.855,5.287))
    m=a.mesh("TimingSpan",(0,0,5.633))
    for y in (-.392,.392):
        for z in (5.69,6.57):
            m.box((0,y,z),(10.40,.16,.116),"darksteel",.009)
        stations=(-5.06,-3.794,-2.529,-1.264,0,1.264,2.529,3.794,5.06)
        for x in stations:
            m.box((x,y,6.124),(.105,.112,.83),"teal",.006)
        for i,(x,xx) in enumerate(zip(stations,stations[1:])):
            low,high=(5.74,6.51) if i%2==0 else (6.51,5.74)
            m.bar((x,y,low),(xx,y,high),.073,.080,"steel")
        for x in (-4.90,4.90):
            for z in (5.74,6.45):
                m.box((x,y+math.copysign(.085,y),z),(.39,.022,.176),"steel",.004)
                for dx in (-.132,.132):
                    m.bolt((x+dx,y+math.copysign(.098,y),z),.018,(0,math.copysign(1,y),0),"darksteel")
    for x in stations:
        for z in (5.715,6.54):
            m.box((x,0,z),(.101,.784,.091),"teal",.006)
    for x1,x2 in zip(stations[::2],stations[2::2]):
        m.bar((x1,-.38,6.542),(x2,.379,6.542),.058,.058,"darksteel")
    m.box((0,-.478,6.147),(2.95,.113,.663),"darksteel",.027,"timing_sign")
    for x in (-1.397,1.397):
        for z in (5.883,6.412):
            m.bolt((x,-.537,z),.020,finish="steel")
    for x in (-1.875,1.875):
        m.box((x,-.086,5.585),(.753,.275,.161),"teal",.012)
        m.box((x,-.27,5.462),(1.136,.381,.302),"black",.025,"display")
        m.box((x,-.067,5.358),(.282,.175,.204),"darksteel",.022)
        m.tube((x,-.154,5.352),(x,-.197,5.352),.066,.048,"darksteel",12)
        m.pipe((x,-.151,5.352),(x,-.177,5.352),.047,"optic",12)
        for dx in (-.431,.431):
            m.box((x+dx,-.085,5.524),(.077,.055,.152),"steel",.005)
        a.collision("TimingPod"+("L" if x<0 else "R"),(x,-.240,5.44),(1.13,.45,.36))
    for x in (-4.9,4.9):
        m.box((x,-.491,5.962),(.299,.142,.166),"darksteel",.011)
        m.box((x,-.577,5.962),(.214,.038,.091),"amber",.008)
    a.collision("Truss",(0,0,6.124),(10.4,.937,.99))
    a.sockets.update(left_pier=( -4.9,0,0),right_pier=(4.9,0,0),span=(0,0,5.633),road_center=(0,0,0))
    return a


def make_material(paths):
    mat=bpy.data.materials.new("NFR Roadside • Weathered PBR Atlas")
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    links=mat.node_tree.links
    bsdf=nodes.get("Principled BSDF")
    images=[]
    for path in paths:
        node=nodes.new("ShaderNodeTexImage")
        node.image=bpy.data.images.load(str(path))
        images.append(node)
    base,normal,orm=images
    normal.image.colorspace_settings.name="Non-Color"
    orm.image.colorspace_settings.name="Non-Color"
    links.new(base.outputs["Color"],bsdf.inputs["Base Color"])
    normals=nodes.new("ShaderNodeNormalMap")
    normals.inputs["Strength"].default_value=.74
    links.new(normal.outputs["Color"],normals.inputs["Color"])
    links.new(normals.outputs["Normal"],bsdf.inputs["Normal"])
    channels=nodes.new("ShaderNodeSeparateColor")
    links.new(orm.outputs["Color"],channels.inputs["Color"])
    links.new(channels.outputs["Green"],bsdf.inputs["Roughness"])
    links.new(channels.outputs["Blue"],bsdf.inputs["Metallic"])
    settings=bpy.data.node_groups.new("glTF Material Output","ShaderNodeTree")
    settings.interface.new_socket(name="Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
    extra=nodes.new("ShaderNodeGroup")
    extra.node_tree=settings
    links.new(channels.outputs["Red"],extra.inputs["Occlusion"])
    return mat


def gltf_coords(point):
    x,y,z=point
    return (x,z,-y)


def numbers(values):
    return ", ".join(f"{round(value,6):g}" for value in values)


def placement_scene(asset, filepath, colliders):
    sections=[f'[gd_scene load_steps={2+len(colliders)} format=3]',
              f'[ext_resource type="PackedScene" path="./{asset.key}.glb" id="1_visual"]']
    for name,_,size,*_ in colliders:
        sections.append(f'[sub_resource type="BoxShape3D" id="Box_{name}"]\nsize = Vector3({numbers((size[0],size[2],size[1]))})')
    root=asset.key
    sections += [f'[node name="{root}" type="Node3D"]',
                 '[node name="Visual" parent="." instance=ExtResource("1_visual")]',
                 '[node name="Collision" type="StaticBody3D" parent="."]']
    for name,at,_,*angles in colliders:
        rotation=tuple(angles)+(0,)*(3-len(angles)) if angles else ()
        lines=[f'[node name="{name}" type="CollisionShape3D" parent="Collision"]',
               f'position = Vector3({numbers(gltf_coords(at))})']
        if rotation:
            lines.append(f'rotation = Vector3({numbers(rotation)})')
        lines.append(f'shape = SubResource("Box_{name}")')
        sections.append("\n".join(lines))
    if asset.sockets:
        sections.append('[node name="PlacementPoints" type="Node3D" parent="."]')
    for name,at in asset.sockets.items():
        sections.append(f'[node name="{name}" type="Marker3D" parent="PlacementPoints"]\nposition = Vector3({numbers(gltf_coords(at))})')
    filepath.write_text("\n\n".join(sections)+"\n",encoding="utf-8")


def measure(filepath, asset, atlas_size):
    with filepath.open("rb") as fp:
        magic,version,_=struct.unpack("<4sII",fp.read(12))
        assert (magic,version)==(b"glTF",2)
        json_size,_=struct.unpack("<II",fp.read(8))
        gltf=json.loads(fp.read(json_size))
    low=[math.inf]*3
    high=[-math.inf]*3
    triangle_count=0
    names=[]
    for node in gltf["nodes"]:
        offset=node.get("translation",(0,0,0))
        assert "rotation" not in node and "scale" not in node
        for primitive in gltf["meshes"][node["mesh"]]["primitives"]:
            assert primitive.get("mode",4)==4
            assert {"POSITION","NORMAL","TEXCOORD_0","TANGENT"} <= set(primitive["attributes"])
            triangle_count += gltf["accessors"][primitive["indices"]]["count"]//3
            pos=gltf["accessors"][primitive["attributes"]["POSITION"]]
            low=[min(a,b+c) for a,b,c in zip(low,pos["min"],offset)]
            high=[max(a,b+c) for a,b,c in zip(high,pos["max"],offset)]
        names.append(node["name"])
    assert abs(low[1]) < .00001, (asset.key,low)
    assert len(gltf["materials"]) == 1 and len(gltf["images"]) == 3
    material=gltf["materials"][0]
    assert material.get("alphaMode","OPAQUE")=="OPAQUE"
    assert "normalTexture" in material and "occlusionTexture" in material
    assert "metallicRoughnessTexture" in material["pbrMetallicRoughness"]
    assert all("bufferView" in img and "uri" not in img for img in gltf["images"])
    dimensions=[round(b-a,4) for a,b in zip(low,high)]
    return {
        "filename":filepath.name, "scene":filepath.with_suffix(".tscn").name, "label":asset.label,
        "group":asset.group, "dimensions_m_x_y_z":dimensions,
        "bounds_min_m":[round(p,5) for p in low],"bounds_max_m":[round(p,5) for p in high],
        "triangles":triangle_count, "material_slots":len(gltf["materials"]),
        "atlas_px":list(atlas_size), "meshes":names, "collision_shapes":len(asset.colliders),
        "surface_finishes":sorted({name for mesh in asset.meshes for name in mesh.finishes}),
        "placement":asset.notes,"road_width_or_opening":asset.opening or None,
        "placement_points_m":{key:gltf_coords(p) for key,p in asset.sockets.items()},
        "license":"CC0-1.0",
    }


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    entries=[]
    for build in (mailbox,utility,porch,park_sign,culvert,guard_end,guard_section,markers,pallet,tool_chest,cradle,dock,gantry):
        asset=build()
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.unit_settings.system="METRIC"
        keys={f for mesh in asset.meshes for f in mesh.finishes}
        with TemporaryDirectory(prefix="nfr_atlas_") as scratch:
            coords, size, paths=make_atlas(keys,Path(scratch))
            material=make_material(paths)
            for mesh in asset.meshes:
                mesh.make_blender_mesh(material,coords,size)
            dest=OUTPUT / (asset.key+".glb")
            bpy.ops.export_scene.gltf(filepath=str(dest),export_format="GLB",export_image_format="AUTO",
                                      export_tangents=True,export_animations=False,export_yup=True)
            entries.append(measure(dest,asset,size))
            placement_scene(asset,dest.with_suffix(".tscn"),asset.colliders)
    # The terminal and straight are two compatible components of one family.
    document={"title":"Hollow Creek Roadside Vol. 01","version":"1.0","families":12,"glbs":len(entries),
              "axes":"Godot/glTF: +Y up, +Z front, +X across. Dimensions are X width, Y height, Z depth.",
              "materials":"One opaque PBR atlas per GLB. Shared procedural finish library; embedded base color, normal and packed occlusion/roughness/metallic.",
              "license":"CC0-1.0", "blender_version":bpy.app.version_string,"assets":entries}
    (OUTPUT/"manifest.json").write_text(json.dumps(document,indent=2)+"\n",encoding="utf-8")


if __name__=="__main__":
    main()
