shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float radius = p.x*p.x*1.09 + p.y*p.y;
    float veil = 1.0 - smoothstep(0.09, 1.0, radius);
    ALBEDO = vec3(0.04, 0.48, 0.52);
    ALPHA = veil * veil * 0.36;
}
