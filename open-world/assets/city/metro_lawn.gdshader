shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 xy;

void vertex() { xy=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }

void fragment() {
    float grain=texture(turf,xy*.24).g;
    float mow=smoothstep(.12,.29,abs(fract((xy.x+xy.y*.16)/4.8)-.5));
    ALBEDO=COLOR.rgb*(.76+grain*.43+mow*.073);
    ROUGHNESS=.98;
}
