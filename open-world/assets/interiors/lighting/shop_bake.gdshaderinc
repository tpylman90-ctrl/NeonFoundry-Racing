uniform sampler2D shop_irradiance : filter_linear, repeat_disable;

vec3 baked_shop(vec3 world, vec3 normal_world) {
    vec3 room=world-vec3(3060.0,0.0,3060.0);
    vec2 xz=clamp(room.xz/vec2(13.64,16.28)+.5,vec2(0.0),vec2(1.0));
    float py=clamp((room.y-.05)/1.34,0.0,3.0);
    float lo=floor(py);
    vec2 texels=xz*95.0+vec2(1.5);
    vec2 first=vec2(texels.x/98.0,(texels.y+lo*98.0)/392.0);
    vec2 second=vec2(first.x,(texels.y+min(3.0,lo+1.0)*98.0)/392.0);
    vec3 radiance=mix(texture(shop_irradiance,first).rgb,texture(shop_irradiance,second).rgb,fract(py));
    float face=.72+.28*dot(normal_world,normalize(vec3(.22,.93,.28)));
    return vec3(.59,.61,.64)*(face*.34+.66)+radiance*(.46+.33*face);
}
