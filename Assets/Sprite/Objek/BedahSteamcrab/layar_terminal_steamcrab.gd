@tool
extends Node2D

const ALAS := preload("res://Assets/Sprite/Objek/StasiunDekomposisi/panel-daya.png")
const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const BAYANG := Color("#0e181e")
const BAJA := Color("#243b47")
const BIBIR := Color("#557076")
const TEMBAGA := Color("#96633d")
const KILAU := Color("#dba06a")
const AMBER := Color("#f4b66f")
const TOSKA := Color("#81e8c9")
const BAGIAN := ["KAKI", "CAPIT", "BOILER"]

var _aman := 0
var _aktif := 0
var _beroperasi := false


func atur(aman: int, aktif: int, beroperasi: bool) -> void:
	_aman = aman
	_aktif = aktif
	_beroperasi = beroperasi
	queue_redraw()


func _draw() -> void:
	draw_texture_rect_region(ALAS, Rect2(-132, -57, 264, 57), Rect2(0, 110, 211, 46))
	_pelat(Rect2(-98, -106, 196, 67), 11, BAYANG)
	_pelat(Rect2(-94, -102, 188, 57), 9, BAJA)
	draw_rect(Rect2(-87, -57, 174, 5), TEMBAGA)

	_pelat(Rect2(-132, -240, 264, 158), 14, BAYANG)
	_pelat(Rect2(-128, -236, 256, 150), 12, TEMBAGA)
	_pelat(Rect2(-123, -231, 246, 140), 10, BAJA)
	draw_rect(Rect2(-108, -229, 216, 3), BIBIR)
	draw_rect(Rect2(-103, -215, 206, 104), BAYANG)
	draw_rect(Rect2(-99, -211, 198, 96), Color("#102930"))
	draw_rect(Rect2(-99, -211, 198, 2), Color("#427b76"))
	for y in range(-202, -115, 9):
		draw_line(Vector2(-99, y), Vector2(99, y), Color("#193942"), 1)
	_label("BEROPERASI" if _beroperasi else "KONSOL SERVIS", Vector2(0, -177), 18, TOSKA)
	for i in BAGIAN.size():
		var x := (i - 1) * 63.0
		var bit := 1 << i
		var warna := Color("#a97051")
		if (_aktif & bit) != 0:
			warna = TOSKA
		elif (_aman & bit) != 0:
			warna = AMBER
		draw_rect(Rect2(x - 21, -157, 42, 5), warna)
		_label(BAGIAN[i], Vector2(x, -132), 14, warna)
	for posisi in [Vector2(-115, -222), Vector2(115, -222), Vector2(-115, -103), Vector2(115, -103)]:
		draw_circle(posisi, 5, BAYANG)
		draw_circle(posisi, 3, KILAU)
		draw_line(posisi + Vector2(-2, 1), posisi + Vector2(2, -1), TEMBAGA, 1)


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


func _label(teks: String, pusat: Vector2, ukuran: int, warna: Color) -> void:
	var lebar := FONT.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x
	draw_string(FONT, pusat - Vector2(lebar * 0.5, 0), teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, warna)
