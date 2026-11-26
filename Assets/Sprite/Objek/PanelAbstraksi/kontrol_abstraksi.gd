@tool
extends Area2D

const PROTOTIPE := preload("res://Assets/Scripts/Prototipe/kontrol_gauge.gd")
const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const ALAS := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/panel-daya.png")
const MAKS := 5
const GELAP := Color("#101a21")
const BAJA := Color("#2d4550")
const BIBIR := Color("#61797b")
const TEMBAGA := Color("#976541")
const KUNINGAN := Color("#d3a374")
const KREM := Color("#f8e2bd")
const UNGU := Color("#ddc8ff")
const TOSKA := Color("#80d9c9")

@export var jenis: PROTOTIPE.Jenis:
	set(pilihan):
		jenis = pilihan
		queue_redraw()
@export var judul: String:
	set(teks):
		judul = teks
		queue_redraw()
@export_range(0, 5) var nilai := 0:
	set(baru):
		nilai = baru
		queue_redraw()

var _disorot := false


func putar() -> void:
	nilai = PROTOTIPE.nilai_berikutnya(jenis, nilai, MAKS)


func sorot(aktif: bool) -> void:
	if _disorot != aktif:
		_disorot = aktif
		queue_redraw()


func _draw() -> void:
	draw_texture_rect_region(ALAS, Rect2(-133, -65, 266, 65), Rect2(0, 106, 211, 50))
	_pelat(Rect2(-144, -294, 288, 252), 18, GELAP)
	_pelat(Rect2(-140, -290, 280, 244), 16, UNGU if _disorot else TEMBAGA)
	_pelat(Rect2(-134, -284, 268, 232), 13, BAJA)
	draw_rect(Rect2(-118, -281, 236, 4), BIBIR)
	draw_rect(Rect2(-119, -270, 238, 39), GELAP)
	draw_rect(Rect2(-119, -233, 238, 2), TEMBAGA)
	_teks(judul, Vector2(0, -243), 25, KREM)
	for y in [-218, -67]:
		for x in [-116, 116]:
			_baut(Vector2(x, y))

	if jenis == PROTOTIPE.Jenis.DIAL:
		_gambar_dial()
	else:
		_gambar_tuas()

	if _disorot:
		var petunjuk := "F · Putar dial  ·  %d" % nilai if jenis == PROTOTIPE.Jenis.DIAL else (
			"F · Ubah tuas  ·  %s" % ("HIDUP" if nilai == 1 else "MATI"))
		_teks(petunjuk, Vector2(0, -312), 27, UNGU)


func _gambar_dial() -> void:
	var pusat := Vector2(0, -151)
	draw_circle(pusat, 74, GELAP)
	draw_circle(pusat, 70, TEMBAGA)
	draw_circle(pusat, 65, KUNINGAN)
	draw_circle(pusat, 60, Color("#d9c298"))
	draw_circle(pusat + Vector2(0, -2), 54, Color("#f4e2b8"))
	for i in range(MAKS + 1):
		var arah := Vector2.from_angle(deg_to_rad(135.0 + i * 270.0 / MAKS))
		draw_line(pusat + arah * 41, pusat + arah * 52, Color("#614732"), 3.0, true)
	var arah_jarum := Vector2.from_angle(deg_to_rad(135.0 + nilai * 270.0 / MAKS))
	draw_line(pusat - arah_jarum * 11, pusat + arah_jarum * 45, Color("#854431"), 6.0, true)
	draw_circle(pusat, 9, GELAP)
	draw_circle(pusat, 5, KUNINGAN)
	draw_rect(Rect2(-27, -86, 54, 32), GELAP)
	_teks(str(nilai), Vector2(0, -62), 26, KREM)


func _gambar_tuas() -> void:
	_pelat(Rect2(-78, -212, 156, 126), 11, GELAP)
	_pelat(Rect2(-72, -207, 144, 115), 9, TEMBAGA)
	_pelat(Rect2(-65, -200, 130, 102), 7, Color("#172931"))
	draw_line(Vector2(-42, -144), Vector2(42, -144), Color("#526969"), 3.0)
	var hidup := nilai == 1
	var engsel := Vector2(0, -121)
	var ujung := Vector2(39 if hidup else -39, -180)
	draw_line(engsel, ujung, GELAP, 17.0, true)
	draw_line(engsel, ujung, BIBIR, 11.0, true)
	draw_line(engsel + Vector2(2, 0), ujung + Vector2(2, 0), KUNINGAN, 4.0, true)
	draw_circle(engsel, 12, TEMBAGA)
	draw_circle(engsel, 6, KUNINGAN)
	_pelat(Rect2(ujung - Vector2(17, 10), Vector2(34, 20)), 5, GELAP)
	_pelat(Rect2(ujung - Vector2(14, 7), Vector2(28, 14)), 4, TOSKA if hidup else KUNINGAN)
	draw_rect(Rect2(-65, -87, 130, 33), GELAP)
	_teks("HIDUP" if hidup else "MATI", Vector2(0, -62), 24, TOSKA if hidup else KREM)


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


func _baut(posisi: Vector2) -> void:
	draw_circle(posisi, 7, GELAP)
	draw_circle(posisi, 4, KUNINGAN)
	draw_line(posisi + Vector2(-2, 2), posisi + Vector2(2, -2), TEMBAGA, 2)


func _teks(teks: String, pusat: Vector2, ukuran: int, warna: Color) -> void:
	var lebar := FONT.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x
	var posisi := pusat - Vector2(lebar * 0.5, 0)
	draw_string_outline(FONT, posisi, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, 4, GELAP)
	draw_string(FONT, posisi, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, warna)
