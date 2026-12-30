shader_type spatial;

// World-scale tread teeth become a continuous dark metal at a distance.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool granite = false;
varying vec3 pos;
varying vec3 normal;
void vertex() {
    pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
    vec2 uv = abs(normal.y) > 0.6 ? pos.xz : vec2(pos.x, pos.y);
    vec3 wear = texture(grain, uv * 1.32).rgb;
    if (granite) {
        float l = dot(texture(stone, uv * .36).rgb, vec3(.25, .60, .15));
        ALBEDO = vec3(1.085,1.04,.99) * (l * 1.26 + .075) * (.95+.10*wear.b);
        ROUGHNESS = .36+.15*wear.g;
    } else {
        float pitch = uv.x * 121.;
        float vis = 1.0 - smoothstep(.25,.88,fwidth(pitch));
        float rib = smoothstep(.20,.48,abs(fract(pitch)-.5));
        float shade = mix(.46,rib,vis);
        ALBEDO = vec3(.058,.059,.063) * (.45+1.24*shade) * (.72+.52*wear.b);
        ROUGHNESS = .48-.17*shade+.11*wear.r;
        METALLIC = .29;
        SPECULAR = .14;
        NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(.55*sin(pitch*6.283)*vis,0.,0.));
    }
}
