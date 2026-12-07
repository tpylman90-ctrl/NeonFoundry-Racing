shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D geology : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D duff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D prairie_turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rally_micro : filter_linear_mipmap, repeat_enable;
uniform vec4 ironcap_area = vec4(0.0,0.0,1.0,1.0);
uniform vec4 copper_area = vec4(0.0,0.0,1.0,1.0);
uniform vec4 chalk_area = vec4(0.0,0.0,1.0,1.0);
uniform float metro_tint=0.0;
varying vec3 ground_pos;
varying vec3 world_normal;
varying vec3 rally_setting;

float landscape_weight(vec2 uv, vec4 region) {
    return 1.0-smoothstep(0.56,1.0,length((uv-region.xy)/region.zw));
}

void vertex() {
    ground_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    vec2 world_xz=ground_pos.xz;
    rally_setting=vec3(landscape_weight(world_xz,ironcap_area),
                       landscape_weight(world_xz,copper_area),landscape_weight(world_xz,chalk_area))*step(.5,metro_tint);
}
float crop_patch(vec2 uv, vec4 box) {
    vec2 q=min(uv-box.xy,box.zw-uv);
    return smoothstep(1.0,7.0,min(q.x,q.y));
}
void fragment() {
    vec3 p=ground_pos;
    vec2 uv=p.xz;
    vec3 n=normalize(world_normal);
    float dry=smoothstep(1080.0,1510.0,-p.x)*(1.0-smoothstep(835.0,1060.0,p.z));
    float slope=1.0-abs(n.y);
    vec2 drift=vec2(sin(uv.y*0.032),sin(uv.x*0.025))*3.4;
    float broad=texture(geology,(uv+drift)/64.0).r;
    vec3 worn=texture(geology,(uv+drift*0.09)/8.0).rgb;
    vec3 sand=texture(sand_albedo,(uv+drift)/9.5).rgb;
    vec3 forest=texture(duff_albedo,(uv+drift)/7.0).rgb;
    float divide=smoothstep(0.18,0.66,dry+broad*0.19);
    vec3 soil=mix(forest,sand,divide);
    float bands=sin(p.y*1.11+p.x*.018+p.z*.013+broad*4.7)*.5+.5;
    float exposed=smoothstep(.035,.23,slope+broad*.042);
    vec3 bluff=soil;
    if (exposed>.025) {
        vec2 section=mix(p.xy,p.zy,smoothstep(.25,.75,abs(n.x)));
        vec2 cliff_uv=section/10.5+vec2(0.0,drift.x*.15);
        bluff=texture(cliff_albedo,cliff_uv).rgb*(.78+bands*.38);
        vec2 micro=(texture(cliff_relief,cliff_uv).rg*2.0-1.0)*(.12*exposed);
        NORMAL=normalize(NORMAL+vec3(micro.x,micro.y,0.0));
    }
    float shoulder=COLOR.a;
    vec3 ground=mix(soil,worn*.63+soil*.31,shoulder*.78);
    vec3 tint=COLOR.rgb;
    float veins=(.81+broad*.36)*(1.-smoothstep(.065,.24,slope)*.07);
    ALBEDO=mix(ground,bluff,exposed)*veins*mix(vec3(1.0),tint*1.8,.42);
    // Metro lowlands read as real prairie and riparian vegetation instead of
    // inheriting the original test region's pale, high-contrast dirt.
    if (metro_tint>0.5) {
        float variation=0.81+broad*.34+(ground.g-0.5)*.16;
        float turf=texture(prairie_turf,uv/3.15).g;
        float close_mix=1.0-smoothstep(45.0,220.0,length(VERTEX));
        vec3 planted=tint*variation*mix(1.0,0.79+turf*0.50,close_mix);
        ALBEDO=mix(ALBEDO,planted,.81*(1.0-exposed*.51)*(1.0-shoulder*.56));
        // Match biome_plan.gd; reuse the existing sand/grit samples rather than a new pass.
        if (uv.x>1170.0 && uv.y>2850.0) {
            float shore=5076.0+260.0*(1.0-smoothstep(1120.0,1690.0,uv.x))
                +31.0*sin(uv.x*.006)+16.0*cos(uv.x*.012)-uv.y;
            float river_mouth=(1.0-smoothstep(0.0,15.0,abs(uv.y-5150.0)))*(1.0-smoothstep(1700.0,1900.0,uv.x));
            float beach=smoothstep(4700.0,4980.0,uv.y)*(1.0-smoothstep(41.0,135.0,shore))*(1.0-river_mouth);
            float dunes=smoothstep(2210.0,2590.0,uv.x+sin(uv.y*.007)*52.0)
                *smoothstep(2880.0,3250.0,uv.y)*(1.0-smoothstep(4330.0,4650.0,uv.y));
            float grains=0.78+sand.r*.26+worn.r*.17+broad*.12;
            float wind=sin(uv.y*1.23+sin(uv.x*.39)*.74+sin(uv.x*.078)*3.1);
            float distance_fade=1.0-smoothstep(42.0,155.0,length(VERTEX));
            vec3 coastal=tint*(grains+wind*.065*distance_fade)*mix(.82,1.08,smoothstep(-4.0,30.0,shore));
            vec3 arid=tint*(grains+wind*.11*distance_fade+bands*.095);
            ALBEDO=mix(ALBEDO,mix(arid,coastal,beach),max(beach,dunes)*.74*(1.0-shoulder*.91));
        }
        if (uv.x < -2750.0 && uv.y > 2475.0 && uv.y < 3640.0) {
            float rows_a=max(crop_patch(uv,vec4(-4990.,3145.,-4735.,3367.)),crop_patch(uv,vec4(-3085.,2500.,-2817.,2740.)));
            float rows_b=max(crop_patch(uv,vec4(-4230.,3125.,-3980.,3360.)),crop_patch(uv,vec4(-4915.,3430.,-4701.,3615.)));
            vec2 axes=vec2(uv.x*.92+uv.y*.36,uv.y*.98-uv.x*.15);
            float furrows=sin(mix(axes.x,axes.y,rows_b)*2.32+.11*sin(uv.y*.31));
            float alias_guard=1.0-smoothstep(.18,1.15,max(fwidth(axes.x),fwidth(axes.y)));
            float soil_between=smoothstep(-.46,.34,furrows)*alias_guard;
            float plot=max(rows_a,rows_b)*(1.0-shoulder);
            ALBEDO=mix(ALBEDO,tint*(.91+broad*.23)*mix(vec3(1.10,1.10,.92),vec3(.67,.56,.39),soil_between*.69),plot*.95);
        }
        // One extra fetch only at low altitude in one of three named areas.
        // Layered faces still read beyond the high-frequency texture radius.
        vec3 setting=rally_setting;
        float mask=max(setting.x,max(setting.y,setting.z))*(1.0-shoulder*.96);
        if (mask>0.004) {
            float material_edge=smoothstep(.035,.20,slope);
            float laminated=.56+.30*bands+.14*broad;
            vec3 strata=mix(vec3(.22,.24,.22),vec3(.59,.53,.43),laminated);
            vec3 oxide=mix(vec3(.49,.275,.163),vec3(.74,.515,.32),laminated);
            vec3 chalk=mix(ALBEDO,vec3(.56,.56,.41)*(0.72+.28*bands),material_edge*.86);
            vec3 styled=mix(chalk,oxide,setting.y);
            styled=mix(styled,mix(ALBEDO,strata,.50+material_edge*.46),setting.x);
            float distance_m=length(VERTEX);
            float grit_weight=(1.0-smoothstep(22.0,104.0,distance_m))*mask;
            if (grit_weight>.012) {
                vec2 skew=vec2(uv.x*.87+uv.y*.47,uv.y*.87-uv.x*.47);
                vec2 map_uv=mix(uv,skew,setting.y)/(3.8-1.25*setting.y);
                vec4 packed_sample=texture(rally_micro,map_uv+drift*.024);
                float grit=mix(packed_sample.b,packed_sample.g,setting.y);
                grit=mix(grit,packed_sample.r,setting.x);
                styled*=1.0+(grit-.53)*.79*grit_weight;
                NORMAL=normalize(NORMAL+vec3(packed_sample.a-.51,grit-.53,0.0)*(.102*grit_weight));
            }
            ALBEDO=mix(ALBEDO,styled,mask*.87);
        }
    }
    ROUGHNESS=.97-dry*.04;
}
