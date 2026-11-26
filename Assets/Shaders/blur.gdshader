shader_type canvas_item;

// Mengambil gambar layar di belakang layer ini
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 5.0) = 3.5;
uniform vec4 darken_color : source_color = vec4(0.0, 0.0, 0.0, 0.7);

void fragment() {
    // Ambil pixel di belakang dengan level LOD mipmap untuk efek blur instan
    vec4 screen_color = textureLod(SCREEN_TEXTURE, SCREEN_UV, blur_amount);
    // Campurkan dengan warna gelap semi-transparan
    COLOR = mix(screen_color, vec4(darken_color.rgb, 1.0), darken_color.a);
}