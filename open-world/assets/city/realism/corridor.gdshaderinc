// Distances in world metres. The pilot covers the fixed benchmark and Exchange approach.
float realism_corridor(vec2 p) {
    float press = (1.0 - smoothstep(39.0, 110.0, abs(p.x))) *
        smoothstep(10.0, 37.0, p.y) * (1.0 - smoothstep(586.0, 650.0, p.y));
    float cross = (1.0 - smoothstep(31.0, 103.0, abs(p.y - 348.0))) *
        smoothstep(-436.0, -360.0, p.x) * (1.0 - smoothstep(-10.0, 32.0, p.x));
    float deck = (1.0 - smoothstep(35.0, 105.0, abs(p.x + 355.0))) *
        smoothstep(340.0, 370.0, p.y) * (1.0 - smoothstep(565.0, 630.0, p.y));
    return max(press,max(cross,deck));
}
