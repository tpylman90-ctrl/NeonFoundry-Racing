shader_type spatial;
uniform sampler2D surface_pack : filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk_road_field : filter_linear_mipmap, repeat_disable;
uniform float dusk_mix : hint_range(0.0,1.0) = 0.0;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
    vec3 n = abs(world_normal);
    vec2 uv = n.y > 0.7 ? world_pos.xz : vec2(n.x > n.z ? world_pos.z : world_pos.x, world_pos.y);
    vec4 high = texture(surface_pack, uv * 0.21);
    vec4 low = texture(surface_pack, uv * 0.041);
    float grain = mix(0.87, 1.15, high.b);
    float mottled = mix(0.79, 1.24, low.g);
    float base_grime = mix(0.73,1.0,smoothstep(0.0,2.35,world_pos.y));
    ALBEDO = COLOR.rgb * grain * mottled * base_grime;
    ROUGHNESS = mix(0.72, 0.94, low.a);
    if (dusk_mix > 0.5) {
        vec2 p = vec2((world_pos.x + 50.0) / 100.0, (world_pos.z - 12.0) / 406.0);
        vec4 field = texture(dusk_road_field,p);
        float inside = step(0.0,p.x)*step(p.x,1.0)*step(0.0,p.y)*step(p.y,1.0);
        float ground_bounce = (1.0-smoothstep(1.3,6.8,world_pos.y))*inside;
        EMISSION = (vec3(.21,.08,.025)*field.r+vec3(.021,.11,.15)*field.g) * ground_bounce;
    }
}
