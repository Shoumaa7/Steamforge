@tool
extends Node2D

const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const BAYANG := Color("#142128")
const PADAM := Color("#58646a")
const ALIR := Color("#77e3cb")
const CABANG := Color("#d99455")
const WARNA_PORT := Color("#d4ddd2")

@export var relai_a: Node2D
@export var relai_b: Node2D
@export var relai_lanjutan: Array[Node2D]
@export var terminal: Node2D
@export_range(0, 2) var port_utama_a := 2
@export_range(0, 2) var port_utama_b := 1
@export var port_utama_lanjutan: PackedInt32Array

var _port_aktif := PackedInt32Array()
var _waktu := 0.0


func daftar_relai() -> Array[Node2D]:
	var daftar: Array[Node2D] = [relai_a, relai_b]
	daftar.append_array(relai_lanjutan)
	return daftar


func port_tujuan() -> PackedInt32Array:
	var daftar := PackedInt32Array([port_utama_a, port_utama_b])
	for i in relai_lanjutan.size():
		daftar.append(clampi(port_utama_lanjutan[i], 0, 2) if i < port_utama_lanjutan.size() else 0)
	return daftar


func atur(port_aktif: PackedInt32Array) -> void:
	_port_aktif = port_aktif.duplicate()
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not Engine.is_editor_hint():
		_waktu += delta
	queue_redraw()


func _draw() -> void:
	var relai := daftar_relai()
	var tujuan := port_tujuan()
	var bertegangan := true
	for i in relai.size():
		var berikut := terminal if i == relai.size() - 1 else relai[i + 1]
		var aktif := _port_aktif[i] if i < _port_aktif.size() else 0
		_gambar_relai(relai[i], berikut, aktif, tujuan[i], bertegangan)
		bertegangan = bertegangan and aktif == tujuan[i]


func _gambar_relai(asal: Node2D, penerima: Node2D, port_aktif: int, port_utama: int, bertegangan: bool) -> void:
	if not is_instance_valid(asal) or not is_instance_valid(penerima):
		return
	var port := asal.get_node_or_null("Port")
	var beban := asal.get_node_or_null("BebanUji")
	var masuk := penerima.get_node_or_null("MasukKabel") as Marker2D
	if port == null or beban == null or masuk == null:
		return

	var indeks_beban := 0
	for i in port.get_child_count():
		var keluar := port.get_child(i) as Marker2D
		var utama := i == port_utama
		var tujuan := masuk
		if not utama:
			if indeks_beban >= beban.get_child_count():
				break
			tujuan = beban.get_child(indeks_beban) as Marker2D
			indeks_beban += 1
		if keluar == null or tujuan == null:
			continue
		var belokan := keluar.get_node_or_null("Belokan") as Marker2D
		if belokan == null:
			continue

		var hidup := bertegangan and i == port_aktif
		var warna := (ALIR if utama else CABANG) if hidup else PADAM
		var mulai := to_local(keluar.global_position)
		var tikungan := to_local(belokan.global_position)
		var akhir := to_local(tujuan.global_position)
		var titik := _lintasan(asal, mulai, tikungan, akhir, utama)
		draw_polyline(titik, BAYANG, 17.0, true)
		draw_polyline(titik, warna, 7.0, true)
		draw_circle(mulai, 9.0, warna, true, -1, true)
		_label(keluar.name, mulai + Vector2(18 * signf(keluar.position.x), -13), warna if hidup else WARNA_PORT)
		if not utama:
			draw_rect(Rect2(akhir - Vector2(11, 11), Vector2(22, 22)), BAYANG)
			draw_rect(Rect2(akhir - Vector2(6, 6), Vector2(12, 12)), warna)
		if hidup:
			_gambar_pulsa(titik)


func _lintasan(asal: Node2D, mulai: Vector2, tikungan: Vector2, akhir: Vector2, utama: bool) -> PackedVector2Array:
	var jalur := asal.get_node_or_null("JalurUtama") if utama else null
	if jalur == null:
		return PackedVector2Array([mulai, Vector2(tikungan.x, mulai.y), tikungan, Vector2(akhir.x, tikungan.y), akhir])
	var titik := PackedVector2Array([mulai])
	for anak in jalur.get_children():
		if anak is Marker2D:
			titik.append(to_local(anak.global_position))
	titik.append(akhir)
	return titik


func _gambar_pulsa(titik: PackedVector2Array) -> void:
	var tahap := fmod(_waktu * 360.0, 360.0)
	for i in range(1, titik.size()):
		var arah := titik[i] - titik[i - 1]
		var panjang := arah.length()
		while tahap < panjang:
			var posisi := titik[i - 1] + arah * (tahap / panjang)
			draw_circle(posisi, 7.0, Color("#fff0b8"), true, -1, true)
			tahap += 360.0
		tahap -= panjang


func _label(teks: String, pusat: Vector2, warna: Color) -> void:
	var besar := 22
	var lebar := FONT.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, besar).x
	var posisi := pusat - Vector2(lebar * 0.5, 0)
	draw_string_outline(FONT, posisi, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, besar, 6, BAYANG)
	draw_string(FONT, posisi, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, besar, warna)
