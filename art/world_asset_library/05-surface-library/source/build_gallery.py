from pathlib import Path
import json,os
P=Path(os.environ['NFR_SURFACES_OUT']); catalog=json.loads((P/'catalog.json').read_text())
ROOT='res://art/world_asset_library/05-surface-library'
M=catalog['materials']
for mode in ('budget','detail'):
 s=[f'[gd_scene load_steps={len(M)*2+2} format=3]']
 for i,m in enumerate(M):
  kid=f'm{i:02d}'
  s.append(f'[ext_resource type="Material" path="{ROOT}/{m["presets"][mode]}" id="{kid}"]')
 for i,m in enumerate(M):
  s.extend([f'[sub_resource type="BoxMesh" id="preview{i}"]','size = Vector3(1.16, 0.12, 1.13)',f'material = ExtResource("m{i:02d}")'])
 s.extend(['[sub_resource type="Environment" id="studio"]','background_mode = 1','background_color = Color(0.14, 0.18, 0.20, 1)','ambient_light_source = 3','ambient_light_color = Color(0.75, 0.82, 0.88, 1)','ambient_light_energy = 0.52','[node name="SurfaceSamples" type="Node3D"]',
 '[node name="SingleStudioSun" type="DirectionalLight3D" parent="."]','rotation_degrees = Vector3(-53, -35, 0)','light_energy = 1.25',
 '[node name="StudioEnvironment" type="WorldEnvironment" parent="."]','environment = SubResource("studio")',
 '[node name="GalleryCamera" type="Camera3D" parent="."]','position = Vector3(0, 10, 6.5)','rotation_degrees = Vector3(-59, 0, 0)','projection = 1','size = 9.1','current = true'])
 for i,m in enumerate(M):
  x=(i%6-2.5)*1.33; z=(i//6-2.5)*1.34
  s.extend([f'[node name="{m["id"]}" type="MeshInstance3D" parent="."]',f'position = Vector3({x:.3f}, 0, {z:.3f})',f'mesh = SubResource("preview{i}")','cast_shadow = 0'])
 (P/f'SurfaceGallery_{mode}.tscn').write_text('\n\n'.join(s)+'\n')
