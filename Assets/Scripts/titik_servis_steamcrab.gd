@tool
extends Area2D

enum Jenis {
	DIAGNOSIS, SENDI, RAK, RELAI_A, RELAI_B, TERMINAL, SUPLAI, BUANG, MANOMETER,
	RELAI, SUPLAI_BANTU, BUANG_BANTU,
}

const STASIUN := preload("res://Assets/Scripts/stasiun_dekomposisi.gd")
const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const BAYANG := Color("#111e24")
const KREM := Color("#ffe8c2")
const AMBER := Color("#ffbd75")
const TOSKA := Color("#83f3d5")
const REDUP := Color("#829794")
const SKALA := 1.25

@export var jenis: Jenis:
	set(nilai):
		jenis = nilai
		queue_redraw()
@export var judul: String:
	set(nilai):
		judul = nilai
		queue_redraw()
@export var tekstur: Texture2D:
	set(nilai):
		tekstur = nilai
		queue_redraw()

var _status := ""
var _warna := REDUP
var _petunjuk := ""
var _modul_ada := true


func atur(status: String, warna: Color, modul_ada := false) -> void:
	_status = status
	_warna = warna
	_modul_ada = modul_ada
	queue_redraw()


func sorot(petunjuk: String) -> void:
	if petunjuk != _petunjuk:
		_petunjuk = petunjuk
		queue_redraw()


func _draw() -> void:
	var atas := -205.0
	if tekstur:
		var ukuran := tekstur.get_size() * SKALA
		draw_texture_rect(tekstur, Rect2(Vector2(-ukuran.x * 0.5, -ukuran.y), ukuran), false)
		atas = -ukuran.y
	if _modul_ada:
		if jenis == Jenis.RAK:
			STASIUN.gambar_modul(self, Vector2(0, -104))
		elif jenis == Jenis.SENDI:
			STASIUN.gambar_modul(self, Vector2(22.0, -130.0), 1.05)
	atas = minf(atas, -255.0)
	if not _status.is_empty():
		var lebar := FONT.get_string_size(_status, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
		var bingkai := Rect2(-lebar * 0.5 - 15.0, atas - 35.0, lebar + 30, 34)
		draw_rect(bingkai, BAYANG)
		draw_rect(bingkai, Color("#a97847"), false, 2.0)
		_label(_status, atas - 10.0, 23, _warna)
	_label(judul, atas - 47.0, 30, KREM)
	_label(_petunjuk, atas - 86.0, 25, AMBER)


func _label(teks: String, y: float, ukuran: int, warna: Color) -> void:
	if teks.is_empty():
		return
	var lebar := FONT.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x
	var posisi := Vector2(-lebar * 0.5, y)
	draw_string_outline(FONT, posisi, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, 7, BAYANG)
	draw_string(FONT, posisi, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, warna)
