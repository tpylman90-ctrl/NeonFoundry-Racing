shader_type spatial;
render_mode unshaded;
#include "res://assets/interiors/lighting/shop_bake.gdshaderinc"
uniform sampler2D grain_atlas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int finish_mode = 0;
varying vec2 room_xz;

void vertex() {
    room_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - vec2(3060.0);
}

void fragment() {
    vec2 uv = room_xz;
    float rough = .79;
    float value = 1.0;
    if (finish_mode == 1) {
        // Subtle elongated grain on individually colored Bay & Beam planks.
        float long_grain = texture(grain_atlas, uv * vec2(3.3,.16)).b;
        float pores = texture(grain_atlas, uv * vec2(9.6,.32)).g;
        value = .78 + .29 * long_grain + .20 * pores;
        rough = .62 + .16 * pores;
    } else {
        // Aggregate specks remain subtle enough to let the joints read at driving distance.
        vec2 grit = texture(grain_atlas, uv * .83).gb;
        value = .83 + grit.x * .22 + smoothstep(.65,.91,grit.y) * .15;
        rough = .54 + .21 * grit.y;
    }
    ALBEDO = COLOR.rgb * value * baked_shop(vec3(room_xz.x+3060.0,.01,room_xz.y+3060.0),vec3(0.0,1.0,0.0));
    ROUGHNESS = rough;
}
