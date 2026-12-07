"""Validate actual fragment bodies on a surfaceless GLES3 driver.

This checks syntax/linking, not Android hardware performance or a Godot frame.
Run from the project root with python3 tests/metro_surface_gles.py.
"""
from pathlib import Path
import re

base=Path("tools/perf/check_light_terms.py").read_text()
exec(base[:base.index("fragment = ")]+base[base.index("def shader(kind,source):"):base.index("program=gf")])
for name in ("region_terrain","trinity_water","metro_lawn"):
    source=Path("assets/city",name+".gdshader").read_text()
    source=re.sub(r'^(?:shader_type|render_mode|varying).*?;\s*','',source,flags=re.M)
    source=re.sub(r'(uniform \w+ \w+)\s*(?::[^;=]+)?(?:\s*=\s*[^;]+)?;',r"\1;",source)
    source=re.sub(r'void vertex\(\)\s*\{.*?\}',"",source,flags=re.S)
    source=source.replace("void fragment()", "void evaluate()")
    frag="""#version 300 es
precision highp float;
in vec2 uv;
out vec4 color;
vec3 ALBEDO, NORMAL;
float ROUGHNESS;
uniform float TIME;
vec2 xy, world_xz;
vec3 ground_pos, world_normal, VERTEX, rally_setting;
vec4 COLOR;
"""+source+"""
void main(){
    xy=world_xz=uv*130.0;
    ground_pos=vec3(xy.x,2.0,xy.y); world_normal=NORMAL=vec3(0,1,0);
    COLOR=vec4(.3,.44,.23,.15); VERTEX=vec3(xy*.01,2.0); rally_setting=vec3(.7,.0,.0);
    evaluate();
    color=vec4(ALBEDO,ROUGHNESS);
}
"""
    prog=gf("glCreateProgram",U)()
    for stage in (shader(0x8B31,vertex),shader(0x8B30,frag)):
        gf("glAttachShader",None,U,U)(prog,stage)
    gf("glLinkProgram",None,U)(prog)
    linked=I()
    gf("glGetProgramiv",None,U,U,P)(prog,0x8B82,C.byref(linked))
    assert linked.value, name
    print(name+": linked on GLES3")
