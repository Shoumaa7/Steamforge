shader_type canvas_item;
render_mode unshaded;

uniform sampler2D pagi : source_color, filter_linear, repeat_enable;
uniform sampler2D siang : source_color, filter_linear, repeat_enable;
uniform sampler2D sore : source_color, filter_linear, repeat_enable;
uniform sampler2D malam : source_color, filter_linear, repeat_enable;
uniform vec4 bobot = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec2 pusat_kamera = vec2(0.0, -250.0);
uniform vec2 ukuran_dunia = vec2(3200.0, 1800.0);

void fragment() {
	vec2 titik = (UV - vec2(0.5)) * ukuran_dunia;
	float x = (titik.x + pusat_kamera.x * 0.28) / 5300.0 + 0.5;
	float y = titik.y / 2600.0 + 0.57 + clamp((pusat_kamera.y + 250.0) / 6500.0, -0.25, 0.12);
	vec2 uv = vec2(x, clamp(y, 0.001, 0.999));

	vec3 warna = vec3(0.0);
	if (bobot.x > 0.0) {
		warna += texture(pagi, uv).rgb * bobot.x;
	}
	if (bobot.y > 0.0) {
		warna += texture(siang, uv).rgb * bobot.y;
	}
	if (bobot.z > 0.0) {
		warna += texture(sore, uv).rgb * bobot.z;
	}
	if (bobot.w > 0.0) {
		warna += texture(malam, uv).rgb * bobot.w;
	}
	COLOR = vec4(warna, 1.0);
}
