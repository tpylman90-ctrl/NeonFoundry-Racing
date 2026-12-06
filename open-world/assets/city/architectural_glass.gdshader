shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://assets/city/afterdark/circuit_light.gdshaderinc"
#include "res://assets/city/realism/city_limits.gdshaderinc"
uniform bool realism = false;
uniform float dusk_mix : hint_range(0.0,1.0) = 0.0;
varying vec3 pos_ws;
varying vec3 normal_ws;
void vertex() {
    pos_ws=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    normal_ws=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    vec3 wn=normalize(normal_ws);
    vec3 eye=normalize(INV_VIEW_MATRIX[3].xyz-pos_ws);
    float rim=pow(1.0-abs(dot(eye,wn)),2.0);
    float along=abs(wn.x)>abs(wn.z) ? pos_ws.z : pos_ws.x;
    float line=1.0-smoothstep(.022,.095,abs(fract(along*.279)-.5));
    float floor_tone=.84+.16*fract(pos_ws.y*.37);
    vec3 glass=COLOR.rgb*floor_tone*(1.0-.37*line);
    vec3 env=mix(vec3(.065,.105,.17),vec3(.25,.37,.49),1.0-dusk_mix);
    ALBEDO=glass+env*rim*.32;
    ROUGHNESS=.35+.12*line;
    METALLIC=.16;
    EMISSION=glass*mix(.14,.29,dusk_mix)+env*(.048+rim*.17);
    if (realism) {
        float route=realism_city(pos_ws.xz);
        // Opaque glazing with a subdued sky/ground Fresnel, no screen effects or added lights.
        vec3 reflected=mix(vec3(.105,.121,.128),vec3(.27,.37,.48),
                         smoothstep(-.45,.32,reflect(-eye,wn).y));
        ALBEDO=mix(ALBEDO, glass*.43+reflected*(.21+rim*.36), route);
        EMISSION=mix(EMISSION,reflected*(.045+rim*.13),route);
        ROUGHNESS=mix(ROUGHNESS,.31+.19*line,route);
    }
    if (dusk_mix>.5) {
        float grade=1.0-smoothstep(4.,21.,pos_ws.y);
        vec2 uv=(pos_ws.xz+vec2(560.0,0.0))/1120.0;
        vec2 du=dFdx(uv);
        vec2 dv=dFdy(uv);
        if (grade>0.0) {
            EMISSION+=textureGrad(afterdark_field,uv,du,dv).rgb*.09*grade;
        }
    }
}
