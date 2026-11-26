shader_type canvas_item;

uniform float sudut_roda = 0.0;
varying vec4 tinta;

void vertex() {
	tinta = COLOR;
}

void fragment() {
	vec2 piksel = UV / TEXTURE_PIXEL_SIZE;
	vec2 pusat = piksel.x < 225.0 ? vec2(121.5, 216.5) : vec2(330.5, 216.5);
	vec2 jarak = piksel - pusat;
	float lingkar_roda = 1.0 - smoothstep(59.0, 64.0, length(jarak));
	float c = cos(sudut_roda);
	float s = sin(sudut_roda);
	vec2 putaran = vec2(c * jarak.x + s * jarak.y, -s * jarak.x + c * jarak.y);
	vec4 diam = texture(TEXTURE, UV);
	vec4 bergerak = texture(TEXTURE, (pusat + putaran) * TEXTURE_PIXEL_SIZE);
	COLOR = mix(diam, bergerak, lingkar_roda) * tinta;
}
