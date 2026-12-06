"""Surfaceless GLES3 readback of the changed lighting terms. Not a game FPS test."""
import ctypes as C
import os
from pathlib import Path
from PIL import Image
import numpy as np
os.environ.setdefault("EGL_PLATFORM","surfaceless")
os.environ.setdefault("LIBGL_ALWAYS_SOFTWARE","1")
egl=C.CDLL("libEGL.so.1")
gl=C.CDLL("libGLESv2.so.2")
I=C.c_int; U=C.c_uint; P=C.c_void_p; B=C.c_char_p

def fn(lib,name,ret,args):
    f=getattr(lib,name); f.restype=ret; f.argtypes=args; return f
def ef(n,r,*a): return fn(egl,n,r,a)
def gf(n,r,*a): return fn(gl,n,r,a)
def ints(*vals):return (I*len(vals))(*vals)

display=ef("eglGetDisplay",P,P)(None)
major,minor=I(),I()
assert ef("eglInitialize",U,P,P,P)(display,C.byref(major),C.byref(minor))
assert ef("eglBindAPI",U,U)(0x30A0)
config=P(); count=I()
assert ef("eglChooseConfig",U,P,P,P,I,P)(display,ints(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3038),C.byref(config),1,C.byref(count))
assert count.value
W,H=712,440
surface=ef("eglCreatePbufferSurface",P,P,P,P)(display,config,ints(0x3057,W,0x3056,H,0x3038))
context=ef("eglCreateContext",P,P,P,P,P)(display,config,None,ints(0x3098,3,0x3038))
assert ef("eglMakeCurrent",U,P,P,P,P)(display,surface,surface,context)
print(gf("glGetString",B,U)(0x1F01).decode())
vertex = """
#version 300 es
out vec2 uv;
void main(){vec2 p=vec2(float((gl_VertexID<<1)&2),float(gl_VertexID&2));
  uv = p;
  gl_Position = vec4(p * 2.0 - 1.0,0.0,1.0);}
"""
fragment = """
#version 300 es
precision highp float;
in vec2 uv; out vec4 color;
uniform sampler2D tex;
uniform int candidate;
uniform int scale;
float inside(vec2 p){return step(0.0,p.x)*step(p.x,1.0)*step(0.0,p.y)*step(p.y,1.0);}
void main(){
  vec2 p=(uv-.5)*float(scale)+.5;
  float height=uv.y*28.;
  float grade=1.0-smoothstep(4.,21.,height);
  float bounce=1.0-smoothstep(1.3,6.8,height);
  float road_side=smoothstep(.23,.95,uv.x);
  vec2 du=dFdx(p);vec2 dv=dFdy(p);
  vec4 road, facade, glass;
  if(candidate==0) {
    road=texture(tex,p)*inside(p)*road_side;
    facade=texture(tex,p)*bounce*inside(p);
    glass=texture(tex,p)*grade;
  } else {
    bool valid=all(greaterThanEqual(p,vec2(0.))) && all(lessThanEqual(p,vec2(1.)));
    road=vec4(0.);facade=vec4(0.);glass=vec4(0.);
    if (road_side>0.&&valid) road=textureGrad(tex,p,du,dv)*road_side;
    if (bounce>0.&&valid) facade=textureGrad(tex,p,du,dv)*bounce;
    if (grade>0.) glass=textureGrad(tex,p,du,dv)*grade;
  }
  color=vec4(dot(road.rgb,vec3(.37,.51,.12)),dot(facade.rgb,vec3(.34,.36,.3)),dot(glass.rgb,vec3(.34,.36,.3)),1.);
}
"""
def shader(kind,source):
    s=gf("glCreateShader",U,U)(kind)
    gf("glShaderSource",None,U,I,P,P)(s,1,(B*1)(source.lstrip().encode()),None)
    gf("glCompileShader",None,U)(s)
    ok=I();gf("glGetShaderiv",None,U,U,P)(s,0x8B81,C.byref(ok))
    if not ok.value:
        buf=C.create_string_buffer(4096)
        gf("glGetShaderInfoLog",None,U,I,P,P)(s,4096,None,buf)
        raise RuntimeError(buf.value)
    return s
program=gf("glCreateProgram",U)()
for item in (shader(0x8B31,vertex),shader(0x8B30,fragment)):
    gf("glAttachShader",None,U,U)(program,item)
gf("glLinkProgram",None,U)(program)
status=I();gf("glGetProgramiv",None,U,U,P)(program,0x8B82,C.byref(status));assert status.value
gf("glUseProgram",None,U)(program)
vao=U();gf("glGenVertexArrays",None,I,P)(1,C.byref(vao));gf("glBindVertexArray",None,U)(vao.value)
tex=U();gf("glGenTextures",None,I,P)(1,C.byref(tex));gf("glBindTexture",None,U,U)(0x0DE1,tex.value)
for key,value in [(0x2801,0x2703),(0x2800,0x2601),(0x2802,0x812F),(0x2803,0x812F)]:
    gf("glTexParameteri",None,U,U,I)(0x0DE1,key,value)
gf("glViewport",None,I,I,I,I)(0,0,W,H)
location=gf("glGetUniformLocation",I,U,B)
uniform=gf("glUniform1i",None,I,I)
maxdiff=0
changed=0
trials=0
for path in ("assets/city/dusk/dusk_road_field.png","assets/city/afterdark/circuit_light.png"):
    src=np.asarray(Image.open(Path(path)).convert("RGBA").transpose(Image.Transpose.FLIP_TOP_BOTTOM)).copy()
    gf("glTexImage2D",None,U,I,I,I,I,I,U,U,P)(0x0DE1,0,0x8058,src.shape[1],src.shape[0],0,0x1908,0x1401,src.ctypes.data)
    gf("glGenerateMipmap",None,U)(0x0DE1)
    for zoom in (2,7,19):
        uniform(location(program,b"scale"),zoom)
        layers=[]
        for mode in (0,1):
            uniform(location(program,b"candidate"),mode)
            gf("glDrawArrays",None,U,I,I)(4,0,3)
            out=np.empty((H,W,4),np.uint8)
            gf("glReadPixels",None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,out.ctypes.data)
            layers.append(out.astype(np.int16))
        diff=np.abs(layers[1]-layers[0])
        maxdiff=max(maxdiff,int(diff.max()))
        changed+=int(np.count_nonzero(diff))
        trials+=1
print(f"LIGHT_TERMS {W*H*trials:,} pixels across {trials} GLES3 comparisons; {changed} channels changed, largest delta={maxdiff}/255")
assert maxdiff<=1
