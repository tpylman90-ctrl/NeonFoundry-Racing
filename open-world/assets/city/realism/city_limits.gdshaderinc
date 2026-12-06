// Ease into existing regional materials instead of forcing the daylight city tint into the outer biomes.
float realism_city(vec2 p) {
    return smoothstep(-570.,-535.,p.x) * (1.-smoothstep(522.,566.,p.x)) *
        smoothstep(10.,34.,p.y) * (1.-smoothstep(1096.,1134.,p.y));
}
