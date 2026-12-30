shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaves : source_color,filter_linear_mipmap_anisotropic;
void fragment() {
    vec3 sample_color=texture(leaves,UV).rgb;
    ALPHA=sample_color.g*15.8;
    ALPHA_SCISSOR_THRESHOLD=.51;
    ALBEDO=sample_color*COLOR.rgb;
    BACKLIGHT=sample_color*.52;
    ROUGHNESS=.88;
    SPECULAR=.12;
}
