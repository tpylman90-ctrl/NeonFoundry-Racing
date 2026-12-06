uniform sampler2D afterdark_field : filter_linear_mipmap, repeat_disable;
vec4 night_district_field(vec2 position_xz) {
    return texture(afterdark_field,(position_xz+vec2(560.0,0.0))/1120.0);
}
