"""Build the original Foundry / 01 Yardbird starter hover-racer (Blender Python).

Run: blender -b -t 6 -P tools/art/build_yardbird.py -- <output-dir> [--render]
Coordinates in the modeling functions are local Godot X/Y/Z; nose is -Z.
The model is visual-only and built around the original district-drive collider.
"""
import math, sys, pathlib
import bpy, bmesh
from mathutils import Vector

args = sys.argv[sys.argv.index("--")+1:]
out = pathlib.Path(args[0]).resolve()
out.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def linear(x):
    return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
def rgba(hex):
    return tuple(linear(int(hex[i:i+2],16)/255) for i in (0,2,4))+(1,)
def material(name, color, metal=0.0, rough=.38, emit=None, strength=1):
    m=bpy.data.materials.new(name)
    m.diffuse_color=rgba(color)
    m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=m.diffuse_color
    p.inputs["Metallic"].default_value=metal
    p.inputs["Roughness"].default_value=rough
    if emit:
        p.inputs["Emission Color"].default_value=rgba(emit)
        p.inputs["Emission Strength"].default_value=strength
    return m
mats={
  'paint':material("Burnt saffron | ceramic clearcoat","A44C25",.48,.28),
  'cream':material("Ivory | painted identification","EBCF9E",.10,.41),
  'shell':material("Iron graphite | blasted composite","28313A",.35,.46),
  'dark':material("Carbon | shadow and ducts","0F171E",.12,.61),
  'alloy':material("Titanium | machined cooling fins","758B91",.63,.33),
  'glass':material("Petrol | instrument ceramic","133837",.52,.21),
  'seat':material("Oxblood | padded liner","4E3028",.03,.72),
  'cyan':material("Aqua | lift status and instruments","2ADACB",.10,.29,"47FFF0",2.25),
  'red':material("Vermilion | rear marker light","F84727",.06,.26,"FF4228",2.8),
  'warm':material("Amber | projector lamps","F2A849",.12,.26,"FFC671",2.1),
}
mats['paint'].node_tree.nodes.get("Principled BSDF").inputs["Coat Weight"].default_value=.3

def xyz(p): return (p[0],-p[2],p[1])
def mesh(name,v,f,mi,bevel=0):
    data=bpy.data.meshes.new(name); data.from_pydata([xyz(p) for p in v],[],f)
    bm=bmesh.new(); bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.to_mesh(data); bm.free(); data.update()
    obj=bpy.data.objects.new(name,data); bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mats[mi])
    if bevel:
        bpy.context.view_layer.objects.active=obj
        mod=obj.modifiers.new("Manufactured edge radius",'BEVEL')
        mod.width=bevel; mod.segments=2 if bevel >= .009 else 1; mod.limit_method='ANGLE'; mod.angle_limit=.25
        bpy.ops.object.modifier_apply(modifier=mod.name)
        mod=obj.modifiers.new("Area-weighted normals",'WEIGHTED_NORMAL')
        mod.keep_sharp=True
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj

def skin(name,sections,mi,bevel=.008):
    # Eight points per section: flatter upper flanks and sloped lower edge.
    v=[]
    for z,lo,hi,b,t in sections:
        d=hi-lo; h=t-b
        v.extend([(lo+d*.18,b,z),(hi-d*.18,b,z),(hi,b+h*.32,z),(hi-d*.04,b+h*.72,z),
                  (hi-d*.23,t,z),(lo+d*.23,t,z),(lo+d*.04,b+h*.74,z),(lo,b+h*.28,z)])
    f=[tuple(range(7,-1,-1))]
    for i in range(len(sections)-1):
        f.extend([(8*i+x,8*i+(x+1)%8,8*(i+1)+(x+1)%8,8*(i+1)+x) for x in range(8)])
    f.append(tuple(range(len(v)-8,len(v))))
    return mesh(name,v,f,mi,bevel)

def panel(name,points,mi,depth=.013,b=.004):
    n=len(points)
    v=points+[(x,y-depth,z) for x,y,z in points]
    f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]
    f.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    return mesh(name,v,f,mi,b)

def box(name,center,size,mi,b=.005):
    x,y,z=center; a,c,d=(n*.5 for n in size)
    return panel(name,[(x-a,y+c,z-d),(x+a,y+c,z-d),(x+a,y+c,z+d),(x-a,y+c,z+d)],mi,2*c,b)

def tube(name,x,y,rings,mi,n=20,axis="z",scale=1,cap=False):
    v=[]
    for q,r in rings:
        for i in range(n):
            a=i*math.tau/n
            if axis=="z": v.append((x+r*math.cos(a),y+r*scale*math.sin(a),q))
            else: v.append((x+r*math.cos(a),q,y+r*scale*math.sin(a)))
    f=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j)
       for i in range(len(rings)-1) for j in range(n)]
    if cap: f += [tuple(range(n-1,-1,-1)),tuple(range(len(v)-n,len(v)))]
    return mesh(name,v,f,mi)

def plate_text(name,word,at,size,mi,heading=math.pi):
    d=bpy.data.curves.new(name,"FONT"); d.body=word; d.size=size; d.align_x="CENTER"; d.align_y="CENTER"
    o=bpy.data.objects.new(name,d); bpy.context.collection.objects.link(o); o.location=xyz(at)
    # Blender text faces +Z by default; rotate so it is read from the front of the car.
    o.rotation_euler[2]=heading
    o.data.materials.append(mats[mi])
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.convert(target="MESH")

def side_sections(rows,sign):
    return [(z,lo if sign==1 else -hi,hi if sign==1 else -lo,y0,y1) for z,lo,hi,y0,y1 in rows]
def side_panel(name,points,s,mi,d=.014,b=.004):
    return panel(name,[(s*x,y,z) for x,y,z in points],mi,d,b)

skin("Single piece underside",[
    (-1.29,-.24,.24,-.11,.06),(-1.14,-.36,.36,-.18,.13),(-.72,-.44,.44,-.23,.16),
    (.34,-.49,.49,-.23,.17),(.90,-.52,.52,-.16,.20),(1.24,-.39,.39,-.10,.19)],'shell',.013)
skin("Faceted central nose",[
    (-1.28,-.25,.25,-.03,.118),(-1.14,-.33,.33,.01,.173),(-.83,-.38,.38,.035,.236),
    (-.49,-.35,.35,.063,.304),(-.24,-.286,.286,.088,.353)],'paint',.011)
skin("Rear engine deck",[
    (.31,-.33,.33,.05,.30),(.54,-.40,.40,.07,.37),(.87,-.45,.45,.075,.33),
    (1.15,-.38,.38,.04,.267),(1.24,-.30,.30,.038,.215)],'paint',.01)

# Low, open cockpit: player eye is at y=.62; dashboard and wind deflector
# intentionally sit below the eye line. No transparent canopy draw pass.
box("Footwell carbon tray",(0,.14,.034),(.46,.11,.86),'dark',.018)
skin("Driver bucket base",[(-.18,-.16,.16,.17,.216),(.25,-.17,.17,.19,.22),
    (.33,-.14,.14,.20,.295)],'seat',.016)
skin("Driver bucket back",[(.24,-.145,.145,.205,.31),(.33,-.158,.158,.19,.469),
    (.43,-.125,.125,.21,.475)],'seat',.018)
box("Head restraint",(0,.48,.418),(.176,.054,.103),'dark',.014)
box("Harness stripe",(.063,.229,.075),(.025,.012,.34),'cream',.002)
box("Harness stripe",(-.063,.229,.075),(.025,.012,.34),'cream',.002)
skin("Dash brow",[(-.365,-.221,.221,.28,.347),(-.253,-.225,.225,.315,.403),
    (-.17,-.174,.174,.30,.334)],'dark',.012)
panel("Dash display",[(-.089,.398,-.252),(.089,.398,-.252),(.111,.372,-.207),(-.111,.372,-.207)],'glass',.014,.004)
for i,w in enumerate([.021,.033,.048,.056,.077]):
    y=.377+i*.0032; z=-.212-i*.006
    box("Dash segmented readout",(-.062+w*.5,y,z),(w,.0035,.0028),'cyan',.0005)
for s in (-1,1):
    box("Control lever base",(s*.158,.273,-.135),(.06,.044,.135),'shell',.006)
    skin("Control yoke",side_sections([(-.198,.122,.188,.304,.338),(-.15,.143,.211,.29,.331),
         (-.101,.145,.196,.274,.315)],s),'alloy',.004)
    box("Switch bank",(s*.182,.322,-.121),(.029,.009,.016),'warm',.002)
    skin("Cockpit sill",side_sections([(-.44,.178,.377,.155,.298),(-.22,.215,.392,.18,.392),
        (.13,.228,.414,.20,.394),(.46,.199,.418,.18,.394),(.64,.23,.402,.175,.317)],s),'shell',.008)
    side_panel("Sill paint cap",[(.259,.388,-.20),(.335,.389,-.22),(.36,.391,.42),(.279,.395,.44)],s,'paint',.022,.005)
    # Lift nacelle is a tapered assembly, not a box with detail pasted on it.
    skin("Lower hover nacelle",side_sections([(-1.19,.325,.498,-.123,.046),(-1.025,.34,.603,-.186,.131),
        (-.73,.366,.655,-.221,.167),(-.20,.393,.665,-.225,.192),(.57,.397,.680,-.22,.204),
        (.94,.383,.669,-.177,.236),(1.207,.394,.641,-.119,.16),(1.269,.433,.594,-.105,.127)],s),'shell',.011)
    skin("Swept upper pod",side_sections([(-1.15,.357,.497,-.018,.056),(-.97,.368,.592,.03,.169),
        (-.69,.371,.642,.065,.229),(-.41,.395,.633,.089,.241),(-.10,.427,.641,.067,.235),
        (.48,.414,.668,.094,.267),(.91,.387,.678,.102,.298),(1.116,.421,.624,.084,.234)],s),'paint',.01)
    side_panel("Axial running light",[(.568,.161,-1.002),(.581,.167,-.955),(.541,.193,-.818),(.53,.198,-.857)],s,'cyan',.007,.003)
    # Dark inset and distinctly spaced titanium vanes behind the outer lip.
    side_panel("Gilled heat exchanger",[(.465,.243,.06),(.589,.239,.113),(.617,.262,.584),(.480,.265,.603)],s,'dark',.024,.008)
    for i in range(10):
        z=.127+i*.043; y=.247+i*.0016; x=.521+i*.002
        side_panel("Aft-swept cooling vane",[(x-.049,y,z),(x+.060,y,z+.022),(x+.064,y,z+.038),(x-.048,y,z+.016)],s,'alloy',.014,.002)
    # Pelican port plate and staggered standoffs tie the pod into the body.
    skin("Chassis shear plate",side_sections([(-.76,.27,.415,-.06,.113),(-.61,.25,.462,-.05,.161),
         (.46,.282,.473,-.075,.161),(.72,.303,.463,-.06,.193)],s),'alloy',.008)
    for z in (-.66,.69):
        tube("Recessed quarter turn fastener",s*.535,z,[(.242,.013),(.250,.013)],'dark',n=8,axis="y",cap=True)
        box("Fastener witness mark",(s*.535,.251,z),(.013,.003,.003),'alloy',.001)
    # A hollow rear nozzle with an inset dark throat and illuminated ring.
    x=s*.516
    tube("Thruster lip",x,.024,[(1.10,.124),(1.16,.127),(1.262,.110),(1.300,.099),(1.296,.081),(1.275,.085)],'alloy',n=24,scale=.84)
    tube("Thruster throat",x,.024,[(1.296,.080),(1.279,.074),(1.273,.034),(1.272,.004)],'dark',n=24,scale=.84,cap=True)
    tube("Thruster energized rim",x,.024,[(1.284,.081),(1.293,.081),(1.293,.073),(1.284,.073)],'cyan',n=24,scale=.84)
    for j in range(3):
        box("Segmented tail marker",(s*(.314+.047*j),.178,1.158-j*.009),(.038,.018,.024),'red',.004)
    for z in (-.60,.59):
        tube("Magnetic lift ring",s*.52,z,[(-.224,.084),(-.235,.094),(-.249,.082),(-.249,.057),(-.230,.058)],'cyan',n=20,axis="y")
        tube("Magnetic lift well",s*.52,z,[(-.229,.058),(-.218,.032),(-.219,.003)],'dark',n=20,axis="y",cap=True)
    # Side fins are low and aft, to keep the original chase sightline.
    side_panel("Stabilizer wedge",[(.579,.256,.667),(.633,.283,.766),(.654,.382,1.126),(.595,.343,1.08)],s,'shell',.035,.006)
    side_panel("Bright fin edge",[(.630,.290,.782),(.639,.288,.766),(.660,.382,1.119),(.653,.386,1.13)],s,'cream',.009,.002)
    side_panel("Nose projector",[(.185,.142,-1.193),(.242,.141,-1.183),(.286,.166,-1.064),(.231,.167,-1.083)],s,'warm',.010,.003)

# Layered lower nose intake surrounds a shadowed opening and visible grille vanes.
box("Nose cavity back",(0,.014,-1.243),(.382,.113,.027),'dark',.006)
box("Intake dividing web",(0,.028,-1.278),(.025,.114,.029),'alloy',.005)
for s in (-1,1):
    for i in range(4):
        box("Intake vertical vane",(s*(.051+i*.034),.019,-1.271),(.012,.078,.020),'alloy',.002)
    box("Intake top lip",(s*.112,.082,-1.282),(.209,.020,.024),'shell',.005)
    box("Splitter edge",(s*.15,-.049,-1.279),(.285,.030,.032),'shell',.005)

# Cream asymmetry breaks up the bronze; markings use mesh text, no font runtime.
panel("Off-center identification stripe",[(-.174,.188,-1.075),(-.139,.189,-1.075),
    (-.139,.230,-.862),(-.111,.287,-.583),(-.147,.286,-.58),(-.177,.229,-.862)],'cream',.003,.001)
panel("Shoulder race plate",[(.020,.241,-.828),(.163,.241,-.828),(.177,.275,-.657),(.027,.275,-.657)],'shell',.012,.004)
plate_text("Vehicle number","01",(.102,.278,-.728),.070,'cream')
box("Rear center bridge",(0,.401,.59),(.342,.039,.144),'dark',.009)
for j in range(8):
    box("Power deck heat sink",(-.132+.037*j,.425,.59),(.015,.018,.12),'alloy',.004)
panel("Flush rear identity plate",[(-.149,.321,.926),(.149,.321,.926),(.135,.308,1.043),(-.135,.308,1.043)],'dark',.006,.003)
plate_text("Manufacturer wordmark","F O U N D R Y",(0,.322,.969),.035,'cream',0)
box("Rear central diffuser panel",(0,.111,1.246),(.524,.122,.046),'dark',.014)
for i in range(7):
    box("Diffuser louver",(-.185+.062*i,.104,1.269),(.025,.10,.024),'alloy',.006)
box("Rear lower bumper spar",(0,.035,1.273),(.54,.031,.032),'shell',.010)
box("Rear center running light",(0,.158,1.267),(.29,.013,.021),'red',.003)

# Join all meshes once, then collapse repeated material slots before export.
bpy.ops.object.select_all(action="SELECT")
obj=next(o for o in bpy.context.selected_objects if o.type=="MESH")
bpy.context.view_layer.objects.active=obj
bpy.ops.object.join()
obj=bpy.context.object
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
old=list(obj.data.materials)
polys=[old[p.material_index] for p in obj.data.polygons]
obj.data.materials.clear()
unique=list(dict.fromkeys(polys))
for mat in unique: obj.data.materials.append(mat)
slots={m:i for i,m in enumerate(unique)}
for p,mat in zip(obj.data.polygons,polys): p.material_index=slots[mat]
obj.name="Yardbird_01_Visual"; obj.data.name="Yardbird_01_Mobile"
obj.data.calc_loop_triangles()
count=len(obj.data.loop_triangles)
print(f"YARDBIRD_MESH triangles={count} surfaces={len(unique)} dims={tuple(round(v,3) for v in obj.dimensions)}")
assert count < 15000 and len(unique)<=10
bpy.ops.export_scene.gltf(filepath=str(out/"Yardbird_01.glb"),export_format='GLB',use_selection=True,export_yup=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/"Yardbird_01.blend"))

if "--render" not in args: sys.exit(0)
studio=material("Studio floor","293441",.11,.84)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.265))
bpy.context.object.data.materials.append(studio)
scene=bpy.context.scene
scene.render.engine='CYCLES'; scene.cycles.samples=64; scene.cycles.use_denoising=False
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes['Background']; bg.inputs['Color'].default_value=(.23,.29,.38,1); bg.inputs['Strength'].default_value=.36
scene.view_settings.view_transform="AgX"
def target(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
def light(name,p,aim,power,size,color):
    d=bpy.data.lights.new(name,'AREA'); d.energy=power;d.shape='DISK';d.size=size;d.color=color
    o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);o.location=p;target(o,aim)
light("Key",(-2.1,2.8,3.2),(0,0,0),450,3.0,(1,.83,.66))
light("Fill",(2.2,1.2,1.5),(0,0,0),240,2.8,(.64,.82,1))
light("Rim",(1.2,-2.9,2.0),(0,0,0),560,2.5,(.74,.87,1))
light("Soft ceiling",(-.2,-.4,4.5),(0,0,0),160,3.1,(1,1,1))
c=bpy.data.cameras.new("Review camera");cam=bpy.data.objects.new("Review camera",c)
bpy.context.collection.objects.link(cam);scene.camera=cam
scene.render.resolution_x=1100; scene.render.resolution_y=720;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
for name,p,t,lens in [
 ("Yardbird_01_Front",(-2.65,3.63,1.74),(0,.03,.12),52),
 ("Yardbird_01_Rear",(2.75,-3.35,1.66),(0,-.06,.12),50),
 ("Yardbird_01_Driver",(0,-.12,.62),(0,3.6,.62),23),
]:
    cam.location=p;target(cam,t);c.lens=lens;scene.render.filepath=str(out/(name+".png"))
    bpy.ops.render.render(write_still=True)
