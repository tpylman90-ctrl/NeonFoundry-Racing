shader_type spatial;
render_mode specular_schlick_ggx;
varying vec3 local_position;
uniform bool walk_cycle=false;
void vertex() {
    local_position=VERTEX;
    if (walk_cycle && VERTEX.y<.86) {
        float drive=sin(TIME*8.5+INSTANCE_CUSTOM.x*6.283+step(0.0,VERTEX.x)*3.14159);
        VERTEX.z+=drive*.23*(1.0-clamp(VERTEX.y/.86,0.0,1.0));
        VERTEX.y+=max(0.0,drive)*.07*(1.0-clamp(VERTEX.y/.86,0.0,1.0));
    }
}
void fragment() {
    vec3 tint=COLOR.rgb;
    float panel=0.94+sin(local_position.y*77.0)*.017;
    ALBEDO=tint*panel;
    ROUGHNESS=walk_cycle ? .72 : .38;
    METALLIC=walk_cycle ? .02 : .26;
    EMISSION=tint*COLOR.a*(walk_cycle ? .28 : 2.0);
}
