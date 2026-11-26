extends Node2D
## Target dua tembakan. Retakan mengikuti batas empat pecahan tekstur balok.

const SEAM_ATAS := [Vector2(154, 0), Vector2(144, 55), Vector2(169, 92), Vector2(145, 130)]
const SEAM_TENGAH := [Vector2(145, 130), Vector2(160, 155)]
const SEAM_BAWAH := [Vector2(160, 155), Vector2(130, 184), Vector2(148, 217), Vector2(135, 253), Vector2(151, 300)]
const SEAM_KIRI := [Vector2(0, 121), Vector2(43, 128), Vector2(68, 110), Vector2(104, 136), Vector2(145, 130)]
const SEAM_KANAN := [Vector2(160, 155), Vector2(202, 177), Vector2(226, 158), Vector2(253, 175), Vector2(302, 160)]
const ARAH := [Vector2(-105, -26), Vector2(-79, 45), Vector2(121, -25), Vector2(94, 34)]
const DURASI_HANCUR := 0.63
const DURASI_RETAK := 0.23

@onready var _gambar: Sprite2D = $Gambar
var _retakan: Node2D
var _pecahan: Array[Polygon2D] = []
var _pusat_pecahan: Array[Vector2] = []
var _animasi: Tween


func _ready() -> void:
	var separuh := _gambar.texture.get_size() / 2.0
	_retakan = Node2D.new()
	_gambar.add_child(_retakan)
	for bagian in [SEAM_ATAS + SEAM_TENGAH.slice(1) + SEAM_BAWAH.slice(1), SEAM_KIRI, SEAM_KANAN]:
		var titik := PackedVector2Array()
		for p: Vector2 in bagian:
			titik.append(p.clamp(Vector2(4, 4), _gambar.texture.get_size() - Vector2(4, 4)) - separuh)
		_tambah_garis(titik, Color("#1e100c"), 8.0, Vector2.ZERO)
		_tambah_garis(titik, Color("#e0a276"), 2.4, Vector2(1.6, 1.9))
	_retakan.hide()

	_buat_pecahan([Vector2.ZERO] + SEAM_ATAS + _terbalik(SEAM_KIRI).slice(1), separuh)
	_buat_pecahan(SEAM_KIRI + SEAM_TENGAH.slice(1) + SEAM_BAWAH.slice(1) + [Vector2(0, 300)], separuh)
	_buat_pecahan(SEAM_ATAS + SEAM_TENGAH.slice(1) + SEAM_KANAN.slice(1) + [Vector2(302, 0)], separuh)
	_buat_pecahan(SEAM_BAWAH + [Vector2(302, 300)] + _terbalik(SEAM_KANAN).slice(0, SEAM_KANAN.size() - 1), separuh)


func _terbalik(daftar: Array) -> Array:
	var hasil := daftar.duplicate()
	hasil.reverse()
	return hasil


func _tambah_garis(titik: PackedVector2Array, warna: Color, tebal: float, geser: Vector2) -> void:
	var garis := Line2D.new()
	garis.position = geser
	garis.points = titik
	garis.width = tebal
	garis.default_color = warna
	garis.antialiased = true
	_retakan.add_child(garis)


func _buat_pecahan(uv: Array, separuh: Vector2) -> void:
	var pusat := Vector2.ZERO
	for p: Vector2 in uv:
		pusat += p
	pusat /= uv.size()
	var titik := PackedVector2Array()
	for p: Vector2 in uv:
		titik.append(p - pusat)
	var bagian := Polygon2D.new()
	bagian.texture = _gambar.texture
	bagian.texture_filter = _gambar.texture_filter
	bagian.polygon = titik
	bagian.uv = PackedVector2Array(uv)
	bagian.scale = _gambar.scale
	bagian.antialiased = true
	bagian.hide()
	add_child(bagian)
	_pecahan.append(bagian)
	_pusat_pecahan.append(_gambar.position + (pusat - separuh) * _gambar.scale)


func pulihkan(tampak: bool) -> void:
	if _animasi and _animasi.is_valid():
		_animasi.kill()
	_gambar.visible = tampak
	_gambar.modulate = Color.WHITE
	_retakan.hide()
	for bagian in _pecahan:
		bagian.hide()


func kena_tembak(sisa: int) -> float:
	_animasi = create_tween()
	if sisa > 0:
		_retakan.show()
		_gambar.modulate = Color("#ffd4ae")
		_animasi.tween_property(_gambar, "modulate", Color.WHITE, DURASI_RETAK)
		return DURASI_RETAK

	_gambar.hide()
	for bagian in _pecahan:
		bagian.show()
	_pecah(0.0)
	_animasi.tween_method(_pecah, 0.0, 1.0, DURASI_HANCUR)
	_animasi.tween_callback(func() -> void:
		for bagian in _pecahan:
			bagian.hide())
	return DURASI_HANCUR


func _pecah(fase: float) -> void:
	for i in _pecahan.size():
		var bagian := _pecahan[i]
		var arah: Vector2 = ARAH[i]
		bagian.position = _pusat_pecahan[i] + arah * fase + Vector2(0, -134.0 * fase + 198.0 * fase * fase)
		bagian.rotation = (0.8 if arah.x > 0 else -0.8) * fase
		bagian.modulate.a = 1.0 - smoothstep(0.43, 1.0, fase)
