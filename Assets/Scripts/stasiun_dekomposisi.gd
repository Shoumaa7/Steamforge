@tool
extends Area2D

enum Jenis { SEKRING, DAYA, KATUP, MODUL, PENGGERAK, PELAT, LACI, KUNCI }

const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const KUNCI := preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-dekomposisi.png")
const DUDUKAN_SEKRING := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/dudukan-sekring.png")
const SEKRING := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/sekring-tabung.png")
const PANEL := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/panel-daya.png")
const KATUP := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/katup-tekanan.png")
const TROLI := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/troli-modul.png")
const MODUL := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/modul-penggerak.png")
const DUDUKAN_MODUL := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/dudukan-modul.png")
const DASAR_PELAT := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/dasar-pelat-tekan.png")
const PIJAKAN := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/pijakan-pelat-tekan.png")
const LACI := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/laci-pengunci.png")
const PENGUNCI := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/batang-pengunci.png")
const BRANKAS := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/brankas-kunci.png")

const SKALA_STASIUN := 1.25
const GELAP := Color("#121e25")
const KUNINGAN := Color("#a87543")
const REDUP := Color("#394b4b")
const AMBER := Color("#f3bf70")
const TOSKA := Color("#83f3d5")
const KREM := Color("#ffe8c2")

@export var jenis: Jenis:
	set(nilai):
		jenis = nilai
		queue_redraw()
@export var judul: String:
	set(nilai):
		judul = nilai
		queue_redraw()
@export var sprite_kunci: Texture2D = KUNCI:
	set(nilai):
		sprite_kunci = nilai
		queue_redraw()
@export_range(1, 5) var jumlah_lampu := 4:
	set(nilai):
		jumlah_lampu = nilai
		queue_redraw()

var selesai := false
var tersedia := true
var progres := 0
var petunjuk := ""


func atur(status_selesai: bool, bisa_dipakai: bool) -> void:
	selesai = status_selesai
	tersedia = bisa_dipakai
	queue_redraw()


func sorot(teks: String) -> void:
	petunjuk = teks
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * SKALA_STASIUN)
	var warna := TOSKA if selesai else (AMBER if tersedia else REDUP)
	var puncak := 0.0
	match jenis:
		Jenis.SEKRING:
			puncak = _gambar_beralas(DUDUKAN_SEKRING)
			if not selesai:
				var pusat := Vector2(0, -87)
				gambar_sekring(self, pusat)
				puncak = minf(puncak, pusat.y - SEKRING.get_height() / 2.0)
			_gambar_lampu(Vector2(0, -22), warna, 5)
		Jenis.DAYA:
			puncak = _gambar_beralas(PANEL)
			if selesai:
				_gambar_komponen(self, SEKRING, Vector2(-4, -65), 0.68)
			_gambar_lampu(Vector2(-4, -42), warna, 5)
		Jenis.KATUP:
			puncak = _gambar_beralas(KATUP)
			_gambar_lampu(Vector2(-13, -87), warna, 5)
		Jenis.MODUL:
			puncak = _gambar_beralas(TROLI)
			if not selesai:
				var pusat := Vector2(0, -66)
				gambar_modul(self, pusat)
				puncak = minf(puncak, pusat.y - MODUL.get_height() / 2.0)
			_gambar_lampu(Vector2(0, -23), warna, 5)
		Jenis.PENGGERAK:
			puncak = _gambar_beralas(DUDUKAN_MODUL)
			if selesai:
				_gambar_komponen(self, MODUL, Vector2(18, -104), 0.9)
			_gambar_lampu(Vector2(0, -40), warna, 5)
		Jenis.PELAT:
			_gambar_beralas(DASAR_PELAT)
			_gambar_komponen(self, PIJAKAN, Vector2(0, -14 if selesai else -21))
			_gambar_lampu(Vector2(0, -6), warna, 3)
			puncak = -28
		Jenis.LACI:
			puncak = _gambar_beralas(LACI)
			if tersedia and not selesai:
				_gambar_komponen(self, PENGUNCI, Vector2(-3, -43))
			_gambar_lampu(Vector2(-3, -75), warna, 6)
		Jenis.KUNCI:
			puncak = _gambar_brankas()
	draw_set_transform(Vector2.ZERO)
	var atas_stasiun := puncak * SKALA_STASIUN
	_label(judul, atas_stasiun - 12, 27, KREM)
	_label(petunjuk, atas_stasiun - 43, 22, AMBER)


func _gambar_beralas(tekstur: Texture2D) -> float:
	var ukuran := tekstur.get_size()
	var posisi := Vector2(-ukuran.x / 2.0, 2.0 - ukuran.y)
	draw_texture(tekstur, posisi)
	return posisi.y + 2.0


static func _gambar_komponen(
		kanvas: CanvasItem, tekstur: Texture2D, pusat: Vector2, skala := 1.0
) -> void:
	var ukuran := tekstur.get_size() * skala
	kanvas.draw_texture_rect(tekstur, Rect2(pusat - ukuran / 2.0, ukuran), false)


static func gambar_sekring(kanvas: CanvasItem, pusat: Vector2, skala := 1.0) -> void:
	_gambar_komponen(kanvas, SEKRING, pusat, skala)


static func gambar_modul(kanvas: CanvasItem, pusat: Vector2, skala := 1.0) -> void:
	_gambar_komponen(kanvas, MODUL, pusat, skala)


func _gambar_lampu(pusat: Vector2, warna: Color, radius: float) -> void:
	draw_circle(pusat, radius + 2.0, GELAP, true, -1, true)
	draw_circle(pusat, radius + 1.0, KUNINGAN, true, -1, true)
	draw_circle(pusat, radius - 1.0, warna, true, -1, true)


func _gambar_brankas() -> float:
	var puncak := _gambar_beralas(BRANKAS)
	if not selesai and sprite_kunci:
		var warna_kunci := Color.WHITE if tersedia else Color(0.74, 0.86, 0.87, 0.78)
		draw_texture_rect(sprite_kunci, Rect2(-56, -160, 112, 65), false, warna_kunci)
	for i in jumlah_lampu:
		var x := (i - (jumlah_lampu - 1) / 2.0) * 32.0
		_gambar_lampu(Vector2(x, -31), TOSKA if i < progres else REDUP, 8)
	return puncak


func _label(teks: String, y: float, ukuran: int, warna: Color) -> void:
	if teks.is_empty():
		return
	var lebar := FONT.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x
	var posisi := Vector2(-lebar / 2.0, y)
	draw_string_outline(FONT, posisi, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, 6, GELAP)
	draw_string(FONT, posisi, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, warna)
