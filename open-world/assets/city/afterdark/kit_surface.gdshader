shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://assets/city/afterdark/circuit_light.gdshaderinc"
uniform bool emissive_strip = false;
uniform float dusk_mix = 1.0;
varying vec3 pos_ws;
void vertex() {
    pos_ws = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = .73;
    if (emissive_strip) {
        EMISSION = COLOR.rgb * mix(.12,1.06,dusk_mix);
        ALBEDO *= .62;
    } else if (dusk_mix > .5) {
        vec3 spill = night_district_field(pos_ws.xz).rgb;
        EMISSION = spill * (.028 + COLOR.rgb*.18) * mix(1.0,.45,smoothstep(1.,8.,pos_ws.y));
    }
}
