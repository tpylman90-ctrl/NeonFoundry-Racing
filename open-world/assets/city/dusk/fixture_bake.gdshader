shader_type spatial;
uniform sampler2D road_field : filter_linear_mipmap, repeat_disable;
uniform vec4 dye : source_color = vec4(1.0);
uniform vec4 lamp_tint : source_color = vec4(0.0);
uniform float lamp_strength = 0.0;
uniform float metal_fraction = 0.0;
uniform float rough_value = .8;
varying vec3 bake_world;

void vertex() {
    bake_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
    vec2 p=vec2((bake_world.x+50.0)/100.0,(bake_world.z-12.0)/406.0);
    vec4 color_field=texture(road_field,p);
    vec3 light=color_field.r*vec3(.40,.16,.055)+color_field.g*vec3(.058,.25,.32);
    float height_falloff=mix(1.0,.59,smoothstep(.2,8.0,bake_world.y));
    ALBEDO=dye.rgb;
    ROUGHNESS=rough_value;
    METALLIC=metal_fraction;
    EMISSION=light*dye.rgb*height_falloff+lamp_tint.rgb*lamp_strength;
}
