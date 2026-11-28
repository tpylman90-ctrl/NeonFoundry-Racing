"""Canyon Lab V2: continuous cliff mesh prototype. Dependencies: numpy, scipy, trimesh, vtk, Pillow."""
import sys,json
from pathlib import Path
import numpy as np,trimesh,vtk
from PIL import Image
from scipy.ndimage import map_coordinates,gaussian_filter
from vtk.util.numpy_support import numpy_to_vtk as ntv
O=Path(sys.argv[1] if len(sys.argv)>1 else 'canyon_v2');O.mkdir(parents=True,exist_ok=True)
Y0,Y1=-20,136
def center(y):return 5.7*np.sin((y+7)/20)+2.5*np.sin(y/10.8)+.028*y
def width(y,s):return 10.2+2.3*np.sin(y/17+s*1.3)+1.3*np.sin(y/7.9+s*2.1)
def ground(x,y):
 d=x-center(y);w=np.where(d<0,width(y,-1),width(y,1));e=np.clip((abs(d)-w*.61)/(w*.49),0,1.7);return .11*np.sin(y*.23)+.17*np.sin(y*.074)+.09*np.cos(x*.45+y*.13)+1.1*e**1.6+.12*np.sin(x*1.1+y*.49)*np.minimum(e+.2,1)
def color(x,y,z,s=1):
 q=z+.15*np.sin(y*.19)+.09*np.sin(y*.61+s)+.04*np.sin(x*.8);b=.5+.5*np.sin(q*1.12+.65*np.sin(q*.31));f=.5+.5*np.sin(q*5.6+np.sin(q*1.8)*.9);p=np.exp(-((q-5.5)/.36)**2)*.68+np.exp(-((q-11.9)/.46)**2)*.48+np.exp(-((q-17.2)/.6)**2)*.38;w=.5+.5*np.sin(y*.65+z*.19+np.sin(y*.27)*2);g=np.sin(y*5.4+z*7.1+x*2.7)*np.cos(y*7.7-z*3.4)+.5*np.sin(y*16.2+x*9.1+z*12.7);return np.clip(np.array([126,65,39])+(b*.65+f*.18+w*.17)[...,None]*[66,50,35]+p[...,None]*[45,39,28]+g[...,None]*[4.5,3.7,2.7],0,255)
def rgba(c):return np.concatenate((np.clip(c,0,255),np.full(c.shape[:-1]+(1,),255)),axis=-1).astype('uint8')
def wall(s):
 r=np.random.default_rng(65+s);ys=np.linspace(Y0,Y1,181);t=np.linspace(0,1,45);grid=[];knots=np.linspace(Y0,Y1,37);knots[1:-1]+=r.uniform(-1.35,1.35,len(knots)-2);but=np.interp(ys,knots,r.uniform(-1.6,2.2,len(knots)));crest=np.interp(ys,knots,r.uniform(-2.5,3.8,len(knots)));joints=r.uniform(Y0+2,Y1-2,31);jw=r.uniform(.22,.85,len(joints));jd=r.uniform(.45,2.0,len(joints));heights=np.clip(19+4.1*np.sin(ys/21+s*.9)+2.6*np.sin(ys/8.3+s)+crest,12,27)
 for i,y in enumerate(ys):
  H=heights[i];z=-.6+(H+.6)*t+.10*np.sin(t*21+y*.33)*np.sin(np.pi*t);q=z+.15*np.sin(y*.19)+.09*np.sin(y*.61+s);ledge=.75*np.tanh((q-4.6)*2.1)+.85*np.tanh((q-10.8)*1.4)+.75*np.tanh((q-16.5)*1.6);bed=.12*np.sin(q*5.6+np.sin(q*1.8)*.9)+.22*np.sin(q*2.7+.3*np.sin(y*.25));fract=np.zeros_like(t)
  for j,w,d in zip(joints,jw,jd):fract+=d*np.exp(-((y-j-.5*np.sin(z*.21+j)-.055*z*np.sin(j))/w)**2)*(.55+.45*np.sin(t*np.pi*.92))
  off=width(y,s)+1.35*t+ledge+bed+but[i]*(.65+.35*np.sin(t*2.8+1))+.50*np.sin(y*.48+t*4)+.24*np.sin(y*1.8+t*9)+fract-2*np.exp(-t*12);x=center(y)+s*off;front=np.stack((x,np.full_like(x,y),z),axis=-1);back=center(y)+s*(width(y,s)+15+1.7*np.sin(y*.12));top=[[x[-1]*(1-u)+back*u,y,H+(2*np.sin(np.pi*u)+.9*np.sin(y*.33+u*8))*np.sin(np.pi*u)] for u in np.linspace(1/6,1,6)];rear=[[back+s*1.4*np.sin(np.pi*u),y,H*(1-u)-.6*u] for u in np.linspace(.125,1,8)];grid.append(np.vstack((front,top,rear,[[.5*(back+x[0]),y,-.6],front[0]])))
 grid=np.asarray(grid);n,k=grid.shape[:2];v=grid.reshape(-1,3);f=[]
 for i in range(n-1):
  for j in range(k-1):
   a=i*k+j;b=a+k;f.extend([(a,b,a+1),(a+1,b,b+1)] if (i+j)%2 else [(a,b,b+1),(a,b+1,a+1)])
 for i in (0,n-1):
  idx=len(v);v=np.vstack((v,grid[i,:-1].mean(axis=0)))
  for j in range(k-1):f.append((idx,i*k+j,i*k+j+1))
 uv=np.vstack((np.column_stack((np.repeat(np.linspace(0,1,n),k),np.tile(np.linspace(0,1,k),n))),[[0,.5],[1,.5]]));m=trimesh.Trimesh(v,f,process=False);m.fix_normals();check=trimesh.Trimesh(v,f,process=True);check.fix_normals()
 if m.volume<0:m.invert()
 h,w=1024,2048;rr,cc=np.meshgrid(np.linspace(0,k-1,h)[::-1],np.linspace(0,n-1,w),indexing='ij');x,y,z=[map_coordinates(grid[:,:,a],[cc,rr],order=1,mode='nearest') for a in range(3)];col=color(x,y,z,s);noise=gaussian_filter(r.normal(0,1,(h,w)).astype('f'),1.1)*2.8;col+=noise[...,None]*[6,5,4];dust=np.where((rr>=44)&(rr<50),.29,.12*np.exp(-np.maximum(z,0)/1.5));col=col*(1-dust[...,None])+np.array([198,145,96])*dust[...,None];base=Image.fromarray(np.clip(col,0,255).astype('uint8'));height=.035*np.sin(z*9.8+np.sin(y*.8)*.5)+.018*np.sin(z*21+y*10)+.022*noise;dy,dx=np.gradient(height);norm=np.stack((-dx*4,dy*4,np.ones_like(dx)),axis=-1);norm/=np.linalg.norm(norm,axis=-1,keepdims=True);normal=Image.fromarray(((norm*.5+.5)*255).astype('uint8'));rough=np.clip(205+noise*9,175,240).astype('uint8');mr=Image.fromarray(np.stack((np.full_like(rough,255),rough,np.zeros_like(rough)),axis=-1));m.visual=trimesh.visual.texture.TextureVisuals(uv=uv,material=trimesh.visual.material.PBRMaterial(name=f'Sandstone_{s}',baseColorTexture=base,normalTexture=normal,metallicRoughnessTexture=mr,metallicFactor=0.,roughnessFactor=1.));return m,check.is_watertight

def terrain():
 x,y=np.meshgrid(np.linspace(-49,49,57),np.linspace(Y0-12,Y1+12,121));z=ground(x,y);v=np.column_stack((x.ravel(),y.ravel(),z.ravel()));f=[]
 for i in range(120):
  for j in range(56):a=i*57+j;f.extend([(a,a+1,a+58),(a,a+58,a+57)])
 m=trimesh.Trimesh(v,f,process=False);d=abs(x-center(y));w=np.where(x<center(y),width(y,-1),width(y,1));e=np.clip((d-w*.55)/(w*.5),0,1);g=.5+.5*np.sin(x*.47+y*.31)*np.cos(y*.91-x*.2);m.visual.vertex_colors=rgba((np.array([193,145,94])+g[...,None]*[19,15,12]-e[...,None]*[29,24,17]).reshape(-1,3));return m

def boulder(seed):
 r=np.random.default_rng(seed);m=trimesh.creation.icosphere(subdivisions=1);v=m.vertices.copy();v*= (1+.13*np.sin(v[:,0]*8+seed)*np.cos(v[:,1]*6-v[:,2]*5)+r.uniform(-.07,.07,len(v)))[:,None];v[:,2]=np.sign(v[:,2])*abs(v[:,2])**.68;v[:,0]*=1.25;v[:,2]=v[:,2]*.68+.53;m.vertices=v;m.visual.vertex_colors=rgba(color(v[:,0],v[:,1]*3,v[:,2]*3,seed));return m

def render(items,path,eye,look,clay=False,angle=55):
 ren=vtk.vtkRenderer();ren.SetBackground(.56,.67,.77);ren.SetBackground2(.83,.87,.90);ren.GradientBackgroundOn();win=vtk.vtkRenderWindow();win.SetOffScreenRendering(1);win.AddRenderer(ren);win.SetSize(1400,900);win.SetMultiSamples(4)
 if hasattr(ren,'SetUseSSAO'):ren.SetUseSSAO(True);ren.SetSSAORadius(1.7);ren.SetSSAOBias(.06);ren.SetSSAOKernelSize(32);ren.SetSSAOBlur(True)
 for m in items:
  p=vtk.vtkPolyData();pts=vtk.vtkPoints();pts.SetData(ntv(np.ascontiguousarray(m.vertices,dtype='float32'),deep=True));p.SetPoints(pts);cells=vtk.vtkCellArray();cells.SetData(ntv(np.arange(0,3*(len(m.faces)+1),3,dtype='int64'),deep=True),ntv(np.asarray(m.faces,dtype='int64').ravel(),deep=True));p.SetPolys(cells)
  if not clay:
   if m.visual.kind=='texture':p.GetPointData().SetTCoords(ntv(np.ascontiguousarray(m.visual.uv,dtype='float32'),deep=True))
   else:p.GetPointData().SetScalars(ntv(np.ascontiguousarray(m.visual.vertex_colors[:,:3],dtype='uint8'),deep=True))
  n=vtk.vtkPolyDataNormals();n.SetInputData(p);n.SetFeatureAngle(42);n.SplittingOn();n.ConsistencyOn();mapper=vtk.vtkPolyDataMapper();mapper.SetInputConnection(n.GetOutputPort());mapper.SetColorModeToDirectScalars();actor=vtk.vtkActor();actor.SetMapper(mapper);prop=actor.GetProperty();prop.SetColor(.72,.73,.74);prop.SetAmbient(.27);prop.SetDiffuse(.78);prop.SetSpecular(.025)
  if not clay and m.visual.kind=='texture':
   arr=np.ascontiguousarray(np.asarray(m.visual.material.baseColorTexture)[::-1]);h,w=arr.shape[:2];im=vtk.vtkImageData();im.SetDimensions(w,h,1);im.GetPointData().SetScalars(ntv(arr.reshape(-1,3),deep=True));tex=vtk.vtkTexture();tex.SetInputData(im);tex.InterpolateOn();actor.SetTexture(tex);prop.SetColor(1,1,1)
  ren.AddActor(actor)
 cam=ren.GetActiveCamera();cam.SetPosition(*eye);cam.SetFocalPoint(*look);cam.SetViewUp(0,0,1);cam.SetViewAngle(angle);ren.ResetCameraClippingRange();ren.AutomaticLightCreationOff()
 for pos,col,intensity in [((-55,-50,100),(1,.90,.77),1.05),((45,60,50),(.77,.85,1),.40),((0,-20,45),(1,1,1),.18)]:
  l=vtk.vtkLight();l.SetLightTypeToSceneLight();l.SetPosition(*pos);l.SetFocalPoint(*look);l.SetColor(*col);l.SetIntensity(intensity);ren.AddLight(l)
 win.Render();cap=vtk.vtkWindowToImageFilter();cap.SetInput(win);cap.Update();wr=vtk.vtkPNGWriter();wr.SetFileName(str(path));wr.SetInputConnection(cap.GetOutputPort());wr.Write();win.Finalize()

def main():
 scene=trimesh.Scene();views=[];stats={}
 def add(m,name,geo=None,t=None):
  geo=geo or name;t=np.eye(4) if t is None else t
  if geo not in scene.geometry:scene.geometry[geo]=m
  scene.graph.update(frame_to=name,matrix=t,geometry=geo);copy=m.copy();copy.apply_transform(t);views.append(copy)
 for s in (-1,1):
  m,closed=wall(s);stats[f'wall_{s}']={'triangles':len(m.faces),'watertight_after_uv_weld':bool(closed)};add(m,f'continuous_cliff_{s}')
 add(terrain(),'canyon_floor');assets=[boulder(s) for s in (8,17,29,41)];r=np.random.default_rng(392)
 for i in range(100):
  y=r.uniform(Y0+2,Y1-2);s=r.choice([-1,1]);x=center(y)+s*width(y,s)*r.uniform(.72,1.01);scale=r.uniform(.12,.75) if i>20 else r.uniform(.7,1.65);t=trimesh.transformations.rotation_matrix(r.uniform(0,6.28),[0,0,1]);t[:3,:3]=t[:3,:3]@np.diag([scale*r.uniform(.75,1.3),scale,scale*r.uniform(.5,1.1)]);t[:3,3]=[x,y,ground(x,y)-.15*scale];add(assets[i%4],f'talus_{i:03d}',f'rock_{i%4}',t)
 stats['scene']={'placed_triangles':sum(len(m.faces) for m in views),'components':len(views),'unique_meshes':len(scene.geometry),'v1_triangles':240499};stats['scene']['reduction_percent']=round(100*(1-stats['scene']['placed_triangles']/240499),2);(O/'metrics.json').write_text(json.dumps(stats,indent=2));print(stats,flush=True)
 scene.apply_transform(trimesh.transformations.rotation_matrix(-np.pi/2,[1,0,0]));scene.export(O/'canyon_v2.glb',include_normals=True)
 render(views,O/'canyon_v2_preview.png',(center(-12),-12,3.3),(center(25),25,6.0));render(views,O/'canyon_v2_overview.png',(58,-70,105),(0,55,0),angle=51);render(views,O/'canyon_v2_clay.png',(center(12),12,4),(center(46),46,10),clay=True)
if __name__=='__main__':main()
