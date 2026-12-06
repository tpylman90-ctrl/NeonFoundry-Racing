shader_type spatial;
render_mode unshaded, cull_back;
#include "res://assets/interiors/lighting/shop_bake.gdshaderinc"

uniform vec4 dye : source_color = vec4(1.0);
uniform vec4 lamp_tint : source_color = vec4(0.0);
uniform float lamp_strength = 0.0;
uniform float metal_fraction = 0.0;
uniform float rough_value = .8;
uniform sampler2D diffuse_map : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_diffuse = false;
uniform bool instance_dye = false;
varying vec3 bake_world;
varying vec3 bake_normal;

void vertex() {
    bake_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    bake_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    vec3 n=normalize(bake_normal);
    vec3 base=(instance_dye ? COLOR.rgb : dye.rgb);
    if (has_diffuse) { base*=texture(diffuse_map,UV).rgb; }
    vec3 irradiance=baked_shop(bake_world,n);
    // Small static edge sheen retains the read of brushed retail metal without a live lamp.
    float edge=max(0.0,dot(n,normalize(vec3(.28,.62,.50))));
    float sheen=pow(edge,3.0+rough_value*5.0)*metal_fraction*.13;
    ALBEDO=base*irradiance+vec3(sheen)+lamp_tint.rgb*lamp_strength;
}
