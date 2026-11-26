@tool
extends Node2D

const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const GELAP := Color("#101a21")
const BAJA := Color("#293e48")
const BAYANG := Color("#162b35")
const BIBIR := Color("#597376")
const TEMBAGA := Color("#9e6c46")
const KUNINGAN := Color("#d6a573")
const KREM := Color("#f7e3c2")
const UNGU := Color("#ddc8ff")
const TOSKA := Color("#8cdec9")

@export var alur_ke_kanan := false:
	set(nilai):
		alur_ke_kanan = nilai
		queue_redraw()

var _dial := "Tekanan Pipa"
var _tuas := "Relai Cadangan"
var _angka := 3
var _lulus := false


func atur(dial: String, tuas: String, angka: int, lulus: bool) -> void:
	_dial = dial
	_tuas = tuas
	_angka = angka
	_lulus = lulus
	queue_redraw()


func _draw() -> void:
	for x in [-306, 306]:
		draw_rect(Rect2(x - 36, -207, 72, 207), GELAP)
		draw_rect(Rect2(x - 29, -201, 58, 188), BAJA)
		draw_rect(Rect2(x - 29, -158, 58, 8), TEMBAGA)
		draw_rect(Rect2(x - 46, -14, 92, 12), TEMBAGA)
		draw_rect(Rect2(x - 46, -14, 92, 3), KUNINGAN)
	draw_set_transform(Vector2(0, -88))
	_pelat(Rect2(-456, -502, 912, 410), 24, GELAP)
	_pelat(Rect2(-450, -496, 900, 398), 20, TEMBAGA)
	_pelat(Rect2(-442, -488, 884, 382), 17, BAJA)
	draw_rect(Rect2(-411, -486, 822, 4), BIBIR)
	draw_rect(Rect2(-421, -471, 842, 347), GELAP)
	draw_rect(Rect2(-416, -466, 832, 337), Color("#172e39"))
	for y in range(-453, -132, 12):
		draw_line(Vector2(-416, y), Vector2(416, y), Color("#1d3641"))
	for x in [-430, 430]:
		for y in [-466, -130]:
			draw_circle(Vector2(x, y), 7.0, GELAP)
			draw_circle(Vector2(x, y), 4.0, KUNINGAN)

	var arah := PackedVector2Array([Vector2(-388, -435), Vector2(-356, -453), Vector2(-356, -442),
		Vector2(-328, -442), Vector2(-328, -428), Vector2(-356, -428), Vector2(-356, -417)])
	if alur_ke_kanan:
		for i in arah.size():
			arah[i].x = -716.0 - arah[i].x
	draw_colored_polygon(arah, UNGU)
	_teks("ABSTRAKSI", Vector2(-304, -419), 43, KREM)
	var sisi_brankas := "kanan" if alur_ke_kanan else "kiri"
	_teks("Atur dua kontrol berikut. Ambil kunci di ujung %s." % sisi_brankas, Vector2(-387, -375), 29, KREM)
	_baris(-352, "DIAL", _dial, str(_angka))
	_baris(-255, "TUAS", _tuas, "HIDUP")
	var petunjuk := "F · Atur panel di tiga tingkat" if alur_ke_kanan else "F · Atur panel di sepanjang dek"
	_teks("Brankas terbuka. Lanjut ke %s." % sisi_brankas if _lulus else petunjuk,
		Vector2(-387, -140), 27, TOSKA if _lulus else UNGU)


func _baris(y: float, jenis: String, judul: String, target: String) -> void:
	draw_rect(Rect2(-387, y, 774, 70), BAYANG)
	draw_rect(Rect2(-387, y, 774, 70), BIBIR, false, 2)
	draw_rect(Rect2(-387, y, 5, 70), UNGU)
	draw_rect(Rect2(209, y + 12, 160, 46), GELAP)
	_teks(jenis, Vector2(-366, y + 46), 24, UNGU)
	_teks(judul, Vector2(-243, y + 47), 34, KREM)
	var lebar := FONT.get_string_size(target, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	_teks(target, Vector2(289 - lebar * 0.5, y + 47), 32, TOSKA)


func _pelat(area: Rect2, sudut: float, warna: Color) -> void:
	var kiri := area.position.x
	var kanan := area.end.x
	var atas := area.position.y
	var bawah := area.end.y
	draw_colored_polygon(PackedVector2Array([
		Vector2(kiri + sudut, atas), Vector2(kanan - sudut, atas),
		Vector2(kanan, atas + sudut), Vector2(kanan, bawah - sudut),
		Vector2(kanan - sudut, bawah), Vector2(kiri + sudut, bawah),
		Vector2(kiri, bawah - sudut), Vector2(kiri, atas + sudut),
	]), warna)


func _teks(teks: String, posisi: Vector2, ukuran: int, warna: Color) -> void:
	draw_string(FONT, posisi, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, warna)
