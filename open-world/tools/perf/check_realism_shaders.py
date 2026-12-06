"""Compile the isolated Godot fragment bodies as GLSL ES3 and verify their A/B masks.

Not a Godot frame capture, driver benchmark, or Android performance measurement.
"""
from pathlib import Path
BASE=Path(__file__).with_name("check_light_terms.py").read_text()
exec(BASE[:BASE.index("fragment = ")]+BASE[BASE.index('def shader(kind,source):'):BASE.index('program=gf')])
proj=Path.cwd()
import re

def substitute(path):
    src=path.read_text()
    src=re.sub(r'^#include "(?:res://)([^"]+)"',lambda m:(proj/m[1]).read_text(),src,flags=re.M)
    src=re.sub(r'^(?:shader_type|render_mode|varying).*?;\s*','',src,flags=re.M)
    src=re.sub(r'(uniform \w+ \w+)\s*(?::[^;=]+)?(?:\s*=\s*[^;]+)?;',r"\1;",src)
    src=re.sub(r'void vertex\(\)\s*\{.*?\}', '', src, flags=re.S)
    return re.sub(r'\bpatch\b','repair_patch',src).replace('void fragment()', 'void evaluate()')

pre='''
#version 300 es
precision highp float;
in vec2 uv;
out vec4 color;
vec3 ALBEDO, NORMAL, EMISSION;
float ROUGHNESS, METALLIC;
vec3 world_pos, model_normal, world_normal, pos_ws, normal_ws;
vec2 span_uv; float mapped_span;
vec4 COLOR=vec4(.26,.29,.35,1.);
const mat4 VIEW_MATRIX=mat4(1.);
const mat4 INV_VIEW_MATRIX=mat4(vec4(1,0,0,0),vec4(0,1,0,0),vec4(0,0,1,0),vec4(0,3,24,1));
'''
vao=U()
gf("glGenVertexArrays",None,I,P)(1,C.byref(vao))
gf("glBindVertexArray",None,U)(vao.value)
gf("glViewport",None,I,I,I,I)(0,0,W,H)
sources={"surface_pack":"foundry_surface_pack.png","scan_asphalt":"materials/asphalt.png","scan_repairs":"district_materials/road_repair.png","boulevard_strip":"realism/boulevard_strip.png","scan_wall":"materials/concrete.png"}
for name in ('road_grit','city_surface','architectural_glass'):
    path=Path("assets/city",name+".gdshader")
    body=substitute(path)
    road=name=='road_grit'
    setup="world_pos=vec3((uv.x-.5)*30.,.02,57.+uv.y*96.); model_normal=vec3(0,1,0); span_uv=vec2((uv.x-.5)*1.5+.5,uv.y); mapped_span=abs(uv.x-.5)<1./3. ? 1. : 0.;" if road else """
    world_pos=pos_ws=vec3((uv.x-.5)*30.,.12+uv.y*11.,286.); world_normal=normal_ws=vec3(0,0,-1);
    """
    frag=pre+body+f'''
    void main(){{ {setup} ALBEDO=vec3(0.); EMISSION=vec3(0.); evaluate();
    color=vec4(ALBEDO+EMISSION,1.); }}
    '''
    program=gf("glCreateProgram",U)()
    for item in (shader(0x8B31,vertex),shader(0x8B30,frag)):
        gf("glAttachShader",None,U,U)(program,item)
    gf("glLinkProgram",None,U)(program)
    st=I();gf("glGetProgramiv",None,U,U,P)(program,0x8B82,C.byref(st))
    assert st.value, name
    gf("glUseProgram",None,U)(program)
    location=lambda n: gf("glGetUniformLocation",I,U,B)(program,n.encode())
    for unit,(sampler,asset) in enumerate(sources.items()):
        loc=location(sampler)
        if loc<0: continue
        t=U()
        gf("glGenTextures",None,I,P)(1,C.byref(t))
        gf("glActiveTexture",None,U)(0x84C0+unit)
        gf("glBindTexture",None,U,U)(0x0DE1,t.value)
        gf("glTexParameteri",None,U,U,I)(0x0DE1,0x2801,0x2703)
        pixels=np.asarray(Image.open(Path("assets/city",asset)).convert("RGBA")).copy()
        gf("glTexImage2D",None,U,I,I,I,I,I,U,U,P)(0x0DE1,0,0x8058,pixels.shape[1],pixels.shape[0],0,0x1908,0x1401,pixels.ctypes.data)
        gf("glGenerateMipmap",None,U)(0x0DE1)
        gf("glUniform1i",None,I,I)(loc,unit)
    for name_u, value in {"base_tint":(1.,1.,1.,1.),"tint_color":(1.,1.,1.,1.)}.items():
        gf("glUniform4f",None,I,*([C.c_float]*4))(location(name_u),*value)
    for name_u, value in {"wall_period":5.6,"wall_strength":.64}.items():
        gf("glUniform1f",None,I,C.c_float)(location(name_u),value)
    frames=[]
    for mode in (0,1):
        gf("glUniform1i",None,I,I)(location("realism"),mode)
        gf("glDrawArrays",None,U,I,I)(4,0,3)
        data=np.empty((H,W,4),dtype=np.uint8)
        gf("glReadPixels",None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,data.ctypes.data)
        frames.append(data)
    diff=np.any(frames[0]!=frames[1],axis=2)
    assert diff.sum()>30000,(name,diff.sum())
    if road:
        assert not diff[:,:85].any() and not diff[:,-85:].any(), "Road details escaped the pilot surface."
        brightens=frames[1][:,:,:3].max(axis=2).astype(int)-frames[0][:,:,:3].max(axis=2).astype(int)
        print("road paint highlight",int(brightens.max()),int((brightens>50).sum()))
        assert (brightens>50).sum()>250, "No legible paint pixels detected."
    print(f"{name}: linked in GLES3; {int(diff.sum())} of {diff.size} sample pixels changed.")
