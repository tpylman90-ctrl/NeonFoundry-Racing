# Canyon Lab V1: original procedural rock geometry, separate from game.
# pip install numpy scipy scikit-image trimesh vtk
# python build_canyon.py output
import sys,json
from pathlib import Path
import numpy as np,trimesh,vtk
from skimage.measure import marching_cubes
from vtk.util.numpy_support import numpy_to_vtk as ntv,vtk_to_numpy as vtn
O=Path(sys.argv[1] if len(sys.argv)>1 else Path(__file__).parent);O.mkdir(parents=True,exist_ok=True)
def poly(v,f,c=None):
 p=vtk.vtkPolyData();pts=vtk.vtkPoints();pts.SetData(ntv(np.ascontiguousarray(v,dtype='float32'),deep=True));p.SetPoints(pts);cells=vtk.vtkCellArray();cells.SetData(ntv(np.arange(0,3*(len(f)+1),3,dtype='int64'),deep=True),ntv(np.asarray(f,dtype='int64').ravel(),deep=True));p.SetPolys(cells)
 if c is not None:p.GetPointData().SetScalars(ntv(np.ascontiguousarray(c[:,:3],dtype='uint8'),deep=True))
 return p
def rock(seed,kind,target):
 r=np.random.default_rng(seed);step=.085;a=[np.arange(-4.5,4.51,step,dtype='f'),np.arange(-3.8,3.81,step,dtype='f'),np.arange(-.9,9.81,step,dtype='f')];X,Y,Z=np.meshgrid(*a,indexing='ij',sparse=True)
 phase=Z*7.2+.28*np.sin(X*1.5+Y*1.1)+.15*np.sin(Y*3.1-Z*.7)+seed*.7;scale=1-.12*(.5+.5*np.cos(phase))**7+.04*np.sin(phase*.48)+.035*np.sin(Z*2.2+X*1.2);x=(X-.10*np.sin(Z*.7+seed))/scale;y=(Y-.12*np.sin(Z*.9+seed*.2))/scale
 specs={'spire':[(0,0,.5,2.05,1.65,.78),(-.62,.12,1.5,1.04,1.15,1.45),(.72,-.18,1.4,.95,1.05,1.25),(-.34,.05,3.2,1.13,1.14,2.1),(.53,.1,4.7,.99,1.05,2.55),(-.52,-.24,6.5,1.07,1.20,1.98),(.57,.42,6.8,1.00,1.05,1.76)],'cliff':[(0,0,.55,3.45,1.95,.95),(-1.65,.1,3,1.62,1.55,3.15),(0,.2,3.75,1.7,1.75,3.9),(1.6,.25,3.1,1.52,1.62,3.25),(-.7,-.95,1.55,1.40,1.15,1.65),(1.55,-.7,1.4,1.35,1.1,1.4)],'boulder':[(0,0,.35,2.25,1.55,.6),(-.62,0,1.05,1.35,1.2,1.2),(.68,.2,1.12,1.2,1.25,1.3),(.02,-.2,1.7,1.22,1.1,.8)]}[kind]
 field=None
 for cx,cy,cz,rx,ry,rz in specs:
  cx+=r.uniform(-.1,.1);cy+=r.uniform(-.1,.1);p=2.7;q=((abs((x-cx)/rx)**p+abs((y-cy)/ry)**p+abs((Z-cz)/rz)**p)**(1/p)-1)*min(rx,ry,rz)
  if field is None:field=q
  else:h=np.maximum(.21-np.abs(field-q),0)/.21;field=np.minimum(field,q)-h*h*.21*.25
 field+=.05*np.sin(X*5.1+Y*2.2+Z*2.9)+.029*np.sin(X*9-Y*5.4+Z*7.4)+.025*np.sin(Y*12.1+Z*5.7);field=np.maximum(field,-Z-.05)
 v,f,_,_=marching_cubes(field,0,spacing=(step,)*3,gradient_direction='ascent');v+=np.array([i[0] for i in a]);hi=trimesh.Trimesh(v,f,process=True);hi.fix_normals();d=vtk.vtkQuadricDecimation();d.SetInputData(poly(hi.vertices,hi.faces));d.SetTargetReduction(1-target/len(hi.faces));d.VolumePreservationOn();d.Update();q=d.GetOutput();m=trimesh.Trimesh(vtn(q.GetPoints().GetData()).copy(),vtn(q.GetPolys().GetConnectivityArray()).reshape(-1,3).copy(),process=True);m.fix_normals()
 x,y,z=m.vertices.T;nz=m.vertex_normals[:,2];band=.5+.5*np.sin(z*7.2+.28*np.sin(x*1.5+y*1.1)+seed*.7);grain=.5+.5*np.sin(x*6.1+y*4.3+z*3.9)*np.cos(y*5.2-z*4.2);mix=np.clip(.30*band+.18*grain+.08*np.sin(z*1.9),0,1);rgb=np.array([110,45,27])+np.array([108,80,47])*mix[:,None]*1.65;sand=np.clip((nz-.48)/.46,0,1)*(.65+.3*grain);sand=np.maximum(sand,np.clip((.35-z)/.45,0,.8));rgb=rgb*(1-sand[:,None])+np.array([222,183,126])*sand[:,None];m.visual.vertex_colors=np.column_stack((np.clip(rgb,0,255),np.full(len(z),255))).astype('uint8');return hi,m
def export(s,p):
 s=s.copy();s.apply_transform(trimesh.transformations.rotation_matrix(-np.pi/2,[1,0,0]));s.export(p)
def render(items,path,eye,look,clay=False,wire=False,size=(1200,850)):
 ren=vtk.vtkRenderer();ren.SetBackground(.18,.23,.31);ren.SetBackground2(.69,.76,.83);ren.GradientBackgroundOn();win=vtk.vtkRenderWindow();win.SetOffScreenRendering(1);win.AddRenderer(ren);win.SetSize(*size);win.SetMultiSamples(8)
 for m in items:
  p=poly(m.vertices,m.faces,None if clay else m.visual.vertex_colors);n=vtk.vtkPolyDataNormals();n.SetInputData(p);n.SetFeatureAngle(30);n.SplittingOn();n.ConsistencyOn();mapper=vtk.vtkPolyDataMapper();mapper.SetInputConnection(n.GetOutputPort());mapper.SetColorModeToDirectScalars();actor=vtk.vtkActor();actor.SetMapper(mapper);prop=actor.GetProperty();prop.SetColor(.69,.72,.76);prop.SetAmbient(.27);prop.SetDiffuse(.75);prop.SetSpecular(.06)
  if wire:prop.EdgeVisibilityOn();prop.SetEdgeColor(.12,.15,.19);prop.SetLineWidth(.6)
  ren.AddActor(actor)
 cam=ren.GetActiveCamera();cam.SetPosition(*eye);cam.SetFocalPoint(*look);cam.SetViewUp(0,0,1);cam.SetViewAngle(36);ren.ResetCameraClippingRange();ren.AutomaticLightCreationOff()
 for pos,col,intensity in [((-30,-40,50),(1,.85,.70),.95),((25,12,25),(.73,.83,1),.48),((0,-10,15),(1,1,1),.20)]:
  l=vtk.vtkLight();l.SetLightTypeToSceneLight();l.SetPosition(*pos);l.SetFocalPoint(*look);l.SetColor(*col);l.SetIntensity(intensity);ren.AddLight(l)
 win.Render();cap=vtk.vtkWindowToImageFilter();cap.SetInput(win);cap.Update();wr=vtk.vtkPNGWriter();wr.SetFileName(str(path));wr.SetInputConnection(cap.GetOutputPort());wr.Write();win.Finalize()
def main():
 assets=[];stats={}
 for seed,kind,target in [(7,'spire',4200),(18,'cliff',7000),(29,'boulder',350),(41,'spire',4000),(54,'cliff',6500),(68,'boulder',250)]:
  hi,m=rock(seed,kind,target);assets.append(m);stats[f'{kind}_{seed}']={'master_triangles':len(hi.faces),'optimized_triangles':len(m.faces),'watertight':bool(m.is_watertight)}
  if seed==7:
   export(trimesh.Scene(hi),O/'pillar_master.glb');export(trimesh.Scene(m),O/'pillar.glb');render([m],O/'pillar_material.png',(9,-14,9),(0,0,4));render([m],O/'pillar_wire.png',(9,-14,9),(0,0,4),True,True);render([hi],O/'pillar_clay.png',(9,-14,9),(0,0,4),True)
 rng=np.random.default_rng(84);scene=trimesh.Scene();views=[]
 def add(mesh,pos,scale,ang,name,geo):
  t=trimesh.transformations.rotation_matrix(ang,[0,0,1]);t[:3,:3]=t[:3,:3]@np.diag(scale);t[:3,3]=pos
  if geo not in scene.geometry:scene.geometry[geo]=mesh
  scene.graph.update(frame_to=name,matrix=t,geometry=geo);copy=mesh.copy();copy.apply_transform(t);views.append(copy)
 for side in [-1,1]:
  for i in range(17):
   y=i*4.5-8;x=side*(10+1.8*np.sin(y*.09))+1.8*np.sin(y*.06);k=int(rng.choice([0,1,3,4],p=[.21,.29,.21,.29]));s=rng.uniform(1.1,1.65);add(assets[k],(x,y,-.12),(s*rng.uniform(.85,1.2),s,s*rng.uniform(.85,1.2)),rng.uniform(-.6,.6)+side*.14,f'wall_{side}_{i}',f'rock_{k}')
  for i in range(65):
   y=rng.uniform(-9,67);x=side*rng.uniform(6.6,11)+1.8*np.sin(y*.06);s=rng.uniform(.07,.42);k=int(rng.choice([2,5]));add(assets[k],(x,y,-.05),(s,s,s*rng.uniform(.55,1)),rng.uniform(0,6.28),f'debris_{side}_{i}',f'rock_{k}')
 xx,yy=np.meshgrid(np.linspace(-42,42,45),np.linspace(-28,90,60));zz=.04*np.sin(xx*.6+yy*.2)+.03*np.cos(yy*.7);v=np.column_stack((xx.ravel(),yy.ravel(),zz.ravel()));f=[]
 for j in range(59):
  for i in range(44):
   a=j*45+i;f.extend([(a,a+1,a+46),(a,a+46,a+45)])
 g=trimesh.Trimesh(v,f,process=False);k=.5+.5*np.sin(v[:,0]*.31+v[:,1]*.17)*np.cos(v[:,1]*.42);g.visual.vertex_colors=np.column_stack((np.array([188,143,94])+k[:,None]*np.array([25,19,13]),np.full(len(k),255))).astype('uint8');add(g,(0,0,0),(1,1,1),0,'ground','ground');export(scene,O/'canyon.glb');render(views,O/'canyon_preview.png',(0,-17,4.5),(1,38,4),size=(1440,900));render(views,O/'canyon_overview.png',(36,-25,32),(0,24,1),size=(1440,900));stats['scene']={'placed_triangles':sum(len(m.faces) for m in views),'objects':len(views),'unique_meshes':len(scene.geometry)};(O/'metrics.json').write_text(json.dumps(stats,indent=2))
if __name__=='__main__':main()
