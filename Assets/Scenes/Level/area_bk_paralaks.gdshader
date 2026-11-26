shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform sampler2D siang : source_color, repeat_disable;
uniform sampler2D sore : source_color, repeat_disable;
uniform vec4 bobot = vec4(1.0, 0.0, 0.0, 0.0);

varying vec4 warna_sprite;

void vertex() {
	warna_sprite = COLOR;
}

vec4 warna_premultiplied(vec4 gambar) {
	return vec4(gambar.rgb * gambar.a, gambar.a);
}

void fragment() {
	vec4 campuran = vec4(0.0);
	if (bobot.x > 0.0) {
		campuran += warna_premultiplied(texture(TEXTURE, UV)) * bobot.x;
	}
	if (bobot.y > 0.0) {
		campuran += warna_premultiplied(texture(siang, UV)) * bobot.y;
	}
	if (bobot.z > 0.0) {
		campuran += warna_premultiplied(texture(sore, UV)) * bobot.z;
	}
	COLOR = vec4(campuran.rgb * warna_sprite.rgb, campuran.a) * warna_sprite.a;
}
