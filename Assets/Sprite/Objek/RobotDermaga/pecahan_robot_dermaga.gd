extends Node2D
## Lima bagian bodi dan roda lepas, diikuti percikan singkat.

const DURASI := 0.40
const BIDANG := [
	[Vector2(0, 0), Vector2(238, 0), Vector2(233, 68), Vector2(205, 144), Vector2(0, 151)],
	[Vector2(238, 0), Vector2(442, 0), Vector2(442, 149), Vector2(277, 155), Vector2(205, 144), Vector2(233, 68)],
	[Vector2(0, 151), Vector2(191, 144.5), Vector2(190, 280), Vector2(0, 280)],
	[Vector2(191, 144.5), Vector2(205, 144), Vector2(277, 155), Vector2(272, 280), Vector2(190, 280)],
	[Vector2(277, 155), Vector2(442, 149), Vector2(442, 280), Vector2(272, 280)],
]
const ARAH := [Vector2(-100, -76), Vector2(112, -92), Vector2(-112, 44), Vector2(14, 33), Vector2(114, 47)]
const PUTARAN := [-1.1, 0.97, -2.4, 1.39, 2.5]

var _pecahan: Array[Polygon2D] = []
var _asal: Array[Vector2] = []
var _pusat := Vector2.ZERO
var _fase := 1.0
var _animasi: Tween


func siapkan(gambar: Sprite2D) -> void:
	_pusat = gambar.position
	var setengah := gambar.texture.get_size() * 0.5
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for uraian in BIDANG:
		var uv := PackedVector2Array(uraian)
		var pusat := Vector2.ZERO
		for titik in uv:
			pusat += titik
		pusat /= uv.size()
		var bentuk := PackedVector2Array()
		for titik in uv:
			bentuk.append(titik - pusat)
		var bagian := Polygon2D.new()
		bagian.polygon = bentuk
		bagian.uv = uv
		bagian.texture = gambar.texture
		bagian.scale = gambar.scale
		bagian.antialiased = true
		add_child(bagian)
		_pecahan.append(bagian)
		_asal.append(gambar.position + (pusat - setengah) * gambar.scale)
	sembunyikan()


func ledakkan() -> void:
	show()
	_terapkan_pecah(0.0)
	_animasi = create_tween()
	_animasi.tween_method(_terapkan_pecah, 0.0, 1.0, DURASI)


func sembunyikan() -> void:
	if _animasi and _animasi.is_valid():
		_animasi.kill()
	hide()


func _terapkan_pecah(fase: float) -> void:
	_fase = fase
	for i in _pecahan.size():
		var bagian := _pecahan[i]
		bagian.position = _asal[i] + ARAH[i] * fase + Vector2(0, 94.0 * fase * fase)
		bagian.rotation = PUTARAN[i] * fase
		bagian.modulate.a = 1.0 - smoothstep(0.54, 1.0, fase)
	queue_redraw()


func _draw() -> void:
	if _fase >= 1.0:
		return
	var pijar := 1.0 - smoothstep(0.0, 0.42, _fase)
	if pijar > 0.0:
		draw_circle(_pusat, 29.0 + 25.0 * _fase, Color(1.0, 0.58, 0.26, pijar * 0.7), true, -1, true)
		draw_circle(_pusat, 15.0, Color(1.0, 0.89, 0.61, pijar), true, -1, true)
	var terang := 1.0 - smoothstep(0.3, 0.95, _fase)
	for i in 11:
		var arah := Vector2.from_angle(TAU * i / 11.0)
		var p := _pusat + arah * (22.0 + _fase * (88.0 + 15.0 * (i % 3)))
		draw_line(p, p + arah * (17.0 * terang + 3.0), Color(1.0, 0.67, 0.35, terang), 3.0, true)
