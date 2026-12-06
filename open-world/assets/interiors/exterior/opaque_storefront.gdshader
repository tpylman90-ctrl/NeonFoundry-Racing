shader_type spatial;
render_mode specular_schlick_ggx;
// Fake sky / street reflections on a solid shop panel. No screen read, alpha,
// reflection pass or shop geometry is needed behind the storefront.
uniform vec4 glass_base : source_color = vec4(.14,.21,.28,1.0);
uniform vec4 trim_tint : source_color = vec4(.85,.62,.38,1.0);
uniform float finish_id = 0.0;
varying vec3 world_at;
varying vec3 world_normal;

void vertex() {
    world_at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
    vec3 n=normalize(world_normal);
    vec3 eye=normalize(INV_VIEW_MATRIX[3].xyz-world_at);
    vec3 reflected=reflect(-eye,n);
    float facing=abs(dot(n,eye));
    float rim=(1.0-facing)*(1.0-facing);
    float sky_height = smoothstep(-.42,.75,reflected.y);
    float horizon = exp(-abs(reflected.y+.055)*(5.0+finish_id*1.3));
    float y=clamp(world_at.y*.245,0.0,1.0);
    float skyline_u=world_at.z*.216+reflected.z*1.8;
    float roof_line=.26+.06*sin(skyline_u*2.3)+.06*sin(skyline_u*.98+.3);
    float roof=1.0-smoothstep(roof_line-.045,roof_line+.045,y+reflected.y*.31);
    float reflect_streak=1.0-smoothstep(.018,.088,abs(fract(skyline_u*.52+reflected.y*.32)-.41));
    float frost=.93+.07*sin(world_at.y*9.5+sin(world_at.z*8.7));
    float shadow=1.0-.23*roof-.12*(1.0-y);
    vec3 tint=glass_base.rgb*shadow*(finish_id>1.5 ? frost : 1.0);
    vec3 sky=mix(vec3(.07,.085,.115),vec3(.34,.39,.48),sky_height);
    float glow=(.14+.18*rim)*horizon+.047*reflect_streak*(.3+.7*rim);
    ALBEDO=tint+sky*(.10+rim*.21)+trim_tint.rgb*glow*.23;
    ROUGHNESS=.31+.075*finish_id+.09*roof;
    METALLIC=.19;
    EMISSION=tint*.45+sky*(.05+horizon*.065)+trim_tint.rgb*glow*.28;
}
