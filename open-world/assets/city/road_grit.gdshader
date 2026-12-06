shader_type spatial;
#include "res://assets/city/afterdark/circuit_light.gdshaderinc"
render_mode specular_schlick_ggx;
uniform sampler2D surface_pack : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_repairs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 base_tint : source_color = vec4(1.0);
uniform sampler2D dusk_road_field : filter_linear_mipmap, repeat_disable;
uniform bool realism = false;
uniform float dusk_mix : hint_range(0.0,1.0) = 0.0;
uniform sampler2D boulevard_strip : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_pos;
varying vec3 model_normal;
varying vec2 span_uv;
varying flat float mapped_span;

void vertex() {
    mapped_span=INSTANCE_CUSTOM.b;
    span_uv=vec2(VERTEX.x+.5,(INSTANCE_CUSTOM.r+VERTEX.z*INSTANCE_CUSTOM.g)*(256./96.));
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    model_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    vec2 uv = world_pos.xz;
    vec4 broad = texture(surface_pack, uv * 0.038);
    // Sparse older repairs: sample one of the two scans, not both.
    float fault = broad.r*.65+broad.g*.35;
    bool patched = fault > .72 && uv.y>28.0;
    vec4 grit;
    if (patched) { grit = texture(scan_repairs, uv / 4.0); }
    else { grit = texture(scan_asphalt, uv / 2.8); }
    float var_sat = mix(0.76, 1.23, broad.g);
    float patch = smoothstep(0.46, 0.83, broad.r * 0.65 + broad.g * 0.35);
    float fiber = mix(.91, grit.r / .56, .70);
    float side = smoothstep(0.23, 0.95, abs(model_normal.y));
    // Subtle rubber falloff at Press Row. Avoid raised, razor-edged decal strips.
    float chase_lane = 1.0 - smoothstep(0.18, 0.95, abs(abs(uv.x) - 4.4));
    float starts = smoothstep(24.0, 50.0, uv.y) * (1.0 - smoothstep(140.0, 162.0, uv.y));
    float wear = mix(1.0, 0.89, chase_lane * starts * mix(0.35, 1.0, broad.r));
    ALBEDO = COLOR.rgb * base_tint.rgb * var_sat * fiber * mix(0.72, 1.0, side) * wear * (patched ? .94 : 1.0);
    // Scan's packed GL tangent-plane relief, not added mesh or altered collision.
    vec2 relief = (grit.gb * 2.0 - 1.0) * (.48 * side);
    vec3 road_normal = normalize(model_normal+vec3(relief.x,0.0,-relief.y));
    NORMAL = normalize(mat3(VIEW_MATRIX) * road_normal);
    METALLIC = 0.0;
    ROUGHNESS = mix(clamp(grit.a,.67,.99),.72,patch*.40);
    if (realism && mapped_span > .5) {
        vec2 span_dx=dFdx(span_uv);
        vec2 span_dy=dFdy(span_uv);
        vec3 field=vec3(0.);
        if (side>.6) {
            field=textureGrad(boulevard_strip,span_uv,span_dx,span_dy).rgb;
        }
        float across=abs(span_uv.x-.5);
        vec3 paving=mix(ALBEDO,vec3(dot(ALBEDO,vec3(.2126,.7152,.0722))),.66);
        paving *= (1.10-field.g*.28)*(1.0-field.b*.50);
        vec3 ink=mix(vec3(.82,.78,.67),vec3(.86,.61,.16),1.-smoothstep(.01,.03,across));
        ALBEDO=mix(ALBEDO,mix(paving,ink,field.r*.88),step(.6,side));
        ROUGHNESS=mix(ROUGHNESS,.88,max(field.g*.6,field.r));
    }
    if (dusk_mix > 0.5) {
        vec2 baked_uv = vec2((uv.x + 50.0) / 100.0, (uv.y - 12.0) / 406.0);
        // Outside the old Press Row field the previous code multiplied this sample by zero.
        vec2 du = dFdx(baked_uv);
        vec2 dv = dFdy(baked_uv);
        vec4 field=vec4(0.0);
        if (side>0.0 && all(greaterThanEqual(baked_uv,vec2(0.0))) && all(lessThanEqual(baked_uv,vec2(1.0)))) {
            field=textureGrad(dusk_road_field,baked_uv,du,dv)*side;
        }
        float patch_edge = smoothstep(.40,.73,broad.g);
        float repaired = mix(.91,1.045,patch_edge);
        ALBEDO *= repaired * (1.0 - field.b * .54);
        ROUGHNESS = mix(ROUGHNESS,.49,field.a);
        vec3 lamp = field.r*vec3(.72,.30,.095) + field.g*vec3(.062,.32,.43);
        vec4 circuit = night_district_field(uv) * side;
        float wet = circuit.a * (.56 + broad.g*.44);
        vec2 reflected = vec2(circuit.r,circuit.b);
        float streak = mix(.69,1.0,smoothstep(.23,.83,grit.r));
        ROUGHNESS = mix(ROUGHNESS,.32,wet*.85);
        EMISSION = lamp * (.20 + .075*patch_edge + field.a*.055) +
            circuit.rgb * (.17 + wet*.38) * (streak+.025*reflected.x);
    }
}
