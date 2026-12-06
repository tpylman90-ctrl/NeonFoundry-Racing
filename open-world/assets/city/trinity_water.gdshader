shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;
varying vec2 world_xz;

void vertex() {
    world_xz=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}

void fragment() {
    // Opaque and screen-independent: no reflection buffer, refraction, or alpha stacking.
    float ripples=sin(world_xz.y*0.68+sin(world_xz.x*0.23)*2.1-TIME*1.05);
    float drift=sin(world_xz.x*0.39-world_xz.y*0.14+TIME*0.73);
    float broad=sin(world_xz.x*0.037+world_xz.y*0.021+TIME*0.18);
    float water_detail=(ripples*0.029+drift*0.036+broad*0.063);
    vec3 river=COLOR.rgb;
    ALBEDO=river*(0.98+water_detail)+vec3(0.017,0.023,0.022)*(drift*0.5+0.5);
    ROUGHNESS=0.83;
}
