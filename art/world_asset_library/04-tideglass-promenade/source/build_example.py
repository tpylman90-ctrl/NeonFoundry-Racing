"""Generate one self-contained Godot streetside assembly using the actual props."""
from pathlib import Path
import json,os,math
P=Path(os.environ['NFR_OUTPUT']);d=json.loads((P/'catalog.json').read_text());M={r['id']:r for r in d['assets']}
A=[]
def place(id,x,z,y=0,yaw=0):
 A.append({'id':id,'pos':[x,y,z],'yaw':yaw})
for id,x in [('deco_tideglass_hotel',-23.9),('deco_halcyon_picture_palace',-8.45),('deco_low_resolve_records',3.28),('deco_vesper_arcade',12.44),('deco_corner_outboard_customs',24.00)]:
 z=6.43-M[id]['dimensions_m'][2]*.5
 place(id,x,z,.06)
place('deco_tideglass_market_canopy',-26.1,20.51,.23,math.pi)
place('deco_shore_stair_with_landing',1.71,24.09,-.46,math.pi)
place('deco_promenade_round_lookout',17.39,22.48,-.10)
place('deco_quay_lifeguard_kiosk',24.84,22.4,.09,math.pi)
place('deco_public_bus_canopy',-3.1,7.20,.21,math.pi)
place('deco_evening_edition_stand',1.02,7.45,.21)
place('deco_neon_street_pylon',-15.53,19.41,.23)
for x in [-22.5,-9.3,5.97,20.6]:
 place('deco_arc_lamp_pair',x,18.98,.23)
for x in [-12.23,9.54,14.22]:
 place('deco_street_palm_single',x,21.76,.23,(x%3)*.71)
for x in [-22.33,-6.80,6.81]:
 place('deco_curved_promenade_guard',x,23.19,.23)
for x in [-17.65,-.31,10.47]:
 place('deco_low_bench_planter',x,19.79,.23,(x%2)*.13)
for x in [-19.2,4.51,26.78]:
 place('deco_bollard_triplet',x,18.46,.23)

surface=[
 {'name':'Building pads','pos':[.0,-.045,.10],'size':[66.,.195,15.0],'color':[.41,.43,.42]},
 {'name':'Shops sidewalk','pos':[.0,.104,7.29],'size':[66.,.21,2.34],'color':[.55,.55,.48]},
 {'name':'Shop side curb','pos':[.0,.045,8.50],'size':[66.,.142,.15],'color':[.63,.61,.53]},
 {'name':'Continuous promenade street','pos':[.0,-.045,13.15],'size':[66.,.17,9.18],'color':[.135,.150,.159]},
 {'name':'Water side curb','pos':[.0,.08,17.83],'size':[66.,.17,.16],'color':[.62,.62,.54]},
 {'name':'Waterfront walk','pos':[.0,.11,20.54],'size':[66.,.223,5.37],'color':[.52,.54,.50]},
 {'name':'Quay retaining face','pos':[.0,-.38,23.32],'size':[65.98,1.04,.54],'color':[.35,.38,.37]},
 {'name':'Studio water plane','pos':[.0,-.67,31.17],'size':[66.,.085,15.30],'color':[.057,.225,.269]},
]
for j in range(12):surface.append({'name':'Lane marking '+str(j+1),'pos':[(j-5.5)*5.35,.044,13.15],'size':[2.73,.013,.09],'color':[.72,.59,.40]})
for x in [-18.1,16.9]:
 for j in range(7):surface.append({'name':f'Crossing marking {x} {j}','pos':[x,.055,9.22+j*1.22],'size':[2.59,.014,.47],'color':[.65,.65,.58]})
lane=(8.58,17.70)
for a in A:
 r=M[a['id']]
 x,y,z=a['pos']; yaw0=a['yaw']
 hw,_,hd=[t*.5 for t in r['dimensions_m']]
 dz=abs(hw*math.sin(yaw0))+abs(hd*math.cos(yaw0))
 # Do not attach art over the street. Tree/canopy collision is always separate.
 assert z+dz<=lane[0]+.06 or z-dz>=lane[1]-.06,(a,r['dimensions_m'],dz)
print('PROMENADE_LAYOUT',len(A),'asset placements; five distinct storefront silhouettes; unobstructed center lane',lane)
(P/'layout.json').write_text(json.dumps({'placements':A,'studio_surfaces':surface,'layout_note':'Standalone example; this is not a modification to the game. No player or gameplay systems included.'},indent=2)+'\n')
ids={a['id']:f'p{i+1}' for i,a in enumerate({item['id']:item for item in A}.values())}
def vector(items):return 'Vector3('+', '.join(str(round(x,5)) for x in items)+')'
T=[f'[gd_scene load_steps={len(ids)+len(surface)*2+3} format=3]']
for id,r in ids.items():T.append(f'[ext_resource type="PackedScene" path="res://art/world_asset_library/04-tideglass-promenade/{M[id]["file"]}" id="{r}"]')
for i,s in enumerate(surface):
 k=f'k{i}';c=','.join(str(x) for x in s['color'])
 T+=['[sub_resource type="StandardMaterial3D" id="mat_'+k+'"]',f'albedo_color = Color({c},1)','roughness = 0.96',
     '[sub_resource type="BoxMesh" id="mesh_'+k+'"]',f'material = SubResource("mat_{k}")',f'size = {vector(s["size"])}']
T+=['[sub_resource type="Environment" id="Environment_single"]','background_mode = 1','background_color = Color(0.55,0.67,0.73,1)','ambient_light_source = 3','ambient_light_color = Color(0.75,0.82,0.92,1)','ambient_light_energy = 0.53',
'[node name="TideglassPromenadeArtPreview" type="Node3D"]',
'[node name="OneSun" type="DirectionalLight3D" parent="."]','rotation_degrees = Vector3(-44, -29, 0)','light_energy = 0.92',
'[node name="StudioEnvironment" type="WorldEnvironment" parent="."]','environment = SubResource("Environment_single")',
'[node name="AerialCamera" type="Camera3D" parent="."]','position = Vector3(0, 28, 54)','rotation_degrees = Vector3(-28, 0, 0)','current = true','fov = 59']
for i,a in enumerate(A):
 T.extend([f'[node name="{a["id"]}_{i}" parent="." instance=ExtResource("{ids[a["id"]]}")]',f'position = {vector(a["pos"])}',f'rotation = Vector3(0, {a["yaw"]}, 0)'])
for i,s in enumerate(surface):
 T.extend([f'[node name="Surface_{i}" type="MeshInstance3D" parent="."]',f'position = {vector(s["pos"])}',f'mesh = SubResource("mesh_k{i}")','cast_shadow = 0'])
(P/'TideglassPromenadePreview.tscn').write_text('\n\n'.join(T)+'\n')
