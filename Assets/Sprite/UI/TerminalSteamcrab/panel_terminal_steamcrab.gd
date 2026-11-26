extends CanvasLayer

signal saklar_diganti(bagian: int, nyala: bool)
signal jalankan_diminta

const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const FONT_ISI := preload("res://Assets/Font/CakraFetch/ChakraPetch-Regular.ttf")
const ROBOT := preload("res://Assets/Scripts/steamcrab_servis.gd")
const LENGKAP := 0b111
const KREM := Color("#f4e3c7")
const REDUP := Color("#abc2c1")
const TOSKA := Color("#83e6cb")
const AMBER := Color("#f2b579")
const TEMBAGA := Color("#aa7853")
const BINGKAI := Color("#436068")
const PETUNJUK_RUSAK := [
	"Pasang modul pada sendi di dek.",
	"Sambungkan lima relai dan uji terminal.",
	"Stabilkan dua tekanan di manometer.",
]
const PETUNJUK_AMAN := [
	"Modul terpasang.",
	"Arus sudah diuji.",
	"Kedua tekanan stabil.",
]

@onready var _panel: Panel = $Panel
@onready var _ikhtisar: Panel = $Panel/Ikhtisar
@onready var _grid: Node2D = $Panel/Ikhtisar/Grid
@onready var _robot: ROBOT = $Panel/Ikhtisar/Steamcrab
@onready var _judul: Label = $Panel/Judul
@onready var _pengantar: Label = $Panel/Pengantar
@onready var _nomor_unit: Label = $Panel/Ikhtisar/NamaUnit
@onready var _jumlah: Label = $Panel/Ikhtisar/Jumlah
@onready var _arahan: Label = $Panel/Arahan
@onready var _tutup: Button = $Panel/Tutup
@onready var _jalankan: Button = $Panel/Jalankan
@onready var _baris: Array[Panel] = [$Panel/Kaki, $Panel/Capit, $Panel/Boiler]
@onready var _saklar: Array[CheckButton] = [$Panel/Kaki/Saklar, $Panel/Capit/Saklar, $Panel/Boiler/Saklar]

var _menjeda := false


func _ready() -> void:
	hide()
	_buat_tema()
	_grid.draw.connect(_gambar_grid)
	_tutup.pressed.connect(tutup)
	_jalankan.pressed.connect(func() -> void: jalankan_diminta.emit())
	for i in _saklar.size():
		var bagian := 1 << i
		_saklar[i].toggled.connect(func(nyala: bool) -> void: saklar_diganti.emit(bagian, nyala))
	get_viewport().size_changed.connect(_tata_ulang)
	_tata_ulang()


func _exit_tree() -> void:
	if _menjeda:
		get_tree().paused = false


func buka() -> void:
	if get_tree().paused:
		return
	_menjeda = true
	get_tree().paused = true
	show()
	_tutup.grab_focus()


func tutup() -> void:
	hide()
	if _menjeda:
		_menjeda = false
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interaksi"):
		get_viewport().set_input_as_handled()
		tutup()


func tampilkan(aman: int, aktif: int, beroperasi: bool) -> void:
	_robot.atur_perbaikan(aman)
	var jumlah := 0
	for i in _baris.size():
		var bagian := 1 << i
		var selamat := (aman & bagian) != 0
		var menyala := (aktif & bagian) != 0
		jumlah += int(menyala)
		var warna := TOSKA if selamat else AMBER
		var baris := _baris[i]
		var kondisi := baris.get_node("Kondisi") as Label
		var rincian := baris.get_node("Rincian") as Label
		(baris.get_node("Lampu") as ColorRect).color = warna
		kondisi.text = "AMAN" if selamat else "RUSAK"
		kondisi.add_theme_color_override("font_color", warna)
		kondisi.add_theme_stylebox_override("normal", _gaya(Color("#203c3c") if selamat else Color("#422d26"), warna))
		rincian.text = PETUNJUK_AMAN[i] if selamat else PETUNJUK_RUSAK[i]
		_saklar[i].disabled = not selamat or beroperasi
		_saklar[i].set_pressed_no_signal(menyala)
		_saklar[i].text = "Nyala" if menyala else "Mati"

	_jumlah.text = "%d / %d subsistem aktif" % [jumlah, _baris.size()]
	_jumlah.add_theme_color_override("font_color", TOSKA if aktif == LENGKAP else REDUP)
	_jalankan.disabled = beroperasi or aman != LENGKAP or aktif != LENGKAP
	if beroperasi:
		_arahan.text = "Steamcrab sudah dijalankan."
	elif aman != LENGKAP:
		_arahan.text = "Perbaiki bagian yang rusak di dek."
	elif aktif != LENGKAP:
		_arahan.text = "Nyalakan ketiga saklar untuk menjalankan Steamcrab."
	else:
		_arahan.text = "Semua subsistem aktif. Steamcrab siap berjalan."


func _tata_ulang() -> void:
	var ruang := get_viewport().get_visible_rect().size
	var tersedia := ruang - Vector2(32, 32)
	var faktor := maxf(0.05, minf(1.2, minf(tersedia.x / _panel.size.x, tersedia.y / _panel.size.y)))
	_panel.scale = Vector2.ONE * faktor
	_panel.position = ((ruang - _panel.size * faktor) * 0.5).floor()


func _buat_tema() -> void:
	var tema := Theme.new()
	tema.default_font = FONT
	tema.default_font_size = 18
	tema.set_color("font_color", "Label", KREM)
	_panel.theme = tema
	var bingkai := _gaya(Color("#12232b"), TEMBAGA, 2)
	bingkai.shadow_color = Color(0.021, 0.033, 0.041, 0.68)
	bingkai.shadow_size = 12
	_panel.add_theme_stylebox_override("panel", bingkai)
	_ikhtisar.add_theme_stylebox_override("panel", _gaya(Color("#112930"), BINGKAI))
	_gaya_label(_judul, 41, KREM)
	_gaya_label(_pengantar, 14, TOSKA)
	_gaya_label(_nomor_unit, 17, REDUP)
	_gaya_label(_jumlah, 19, REDUP)
	_gaya_label(_arahan, 18, REDUP, FONT_ISI)
	_gaya_tombol(_tutup)
	_gaya_tombol(_jalankan, true)
	var nyala := _ikon_saklar(true, true)
	var mati := _ikon_saklar(false, true)
	var nyala_redup := _ikon_saklar(true, false)
	var mati_redup := _ikon_saklar(false, false)
	for i in _baris.size():
		var baris := _baris[i]
		baris.add_theme_stylebox_override("panel", _gaya(Color("#192f37"), BINGKAI))
		_gaya_label(baris.get_node("Nama"), 24, KREM)
		_gaya_label(baris.get_node("Kondisi"), 15, AMBER)
		_gaya_label(baris.get_node("Rincian"), 16, REDUP, FONT_ISI)
		var saklar := _saklar[i]
		_gaya_tombol(saklar)
		saklar.add_theme_icon_override("checked", nyala)
		saklar.add_theme_icon_override("unchecked", mati)
		saklar.add_theme_icon_override("checked_disabled", nyala_redup)
		saklar.add_theme_icon_override("unchecked_disabled", mati_redup)


func _gaya_label(label: Label, ukuran: int, warna: Color, font: Font = FONT) -> void:
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", ukuran)
	label.add_theme_color_override("font_color", warna)


func _gaya_tombol(tombol: BaseButton, utama := false) -> void:
	var normal := _gaya(Color("#8be4c7"), TOSKA, 2) if utama else _gaya(Color("#273d42"), BINGKAI)
	var sorot := _gaya(Color("#a2f1d9"), Color("#c9f8de"), 2) if utama else _gaya(Color("#354c4f"), TEMBAGA)
	var tekan := _gaya(Color("#62c8ab"), TOSKA, 2) if utama else _gaya(Color("#264b45"), TOSKA)
	tombol.add_theme_stylebox_override("normal", normal)
	tombol.add_theme_stylebox_override("hover", sorot)
	tombol.add_theme_stylebox_override("pressed", tekan)
	tombol.add_theme_stylebox_override("hover_pressed", tekan)
	tombol.add_theme_stylebox_override("focus", _gaya(Color.TRANSPARENT, AMBER, 2))
	tombol.add_theme_stylebox_override("disabled", _gaya(Color("#223238"), Color("#3a5056")))
	tombol.add_theme_color_override("font_color", Color("#122b29") if utama else KREM)
	tombol.add_theme_color_override("font_hover_color", Color("#122b29") if utama else KREM)
	tombol.add_theme_color_override("font_pressed_color", Color("#122b29") if utama else TOSKA)
	tombol.add_theme_color_override("font_hover_pressed_color", TOSKA)
	tombol.add_theme_color_override("font_focus_color", Color("#122b29") if utama else KREM)
	tombol.add_theme_color_override("font_disabled_color", Color("#819499"))
	tombol.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _gaya(isi: Color, tepi: Color, tebal := 1) -> StyleBoxFlat:
	var gaya := StyleBoxFlat.new()
	gaya.bg_color = isi
	gaya.border_color = tepi
	gaya.set_border_width_all(tebal)
	gaya.set_corner_radius_all(5)
	gaya.content_margin_left = 11.0
	gaya.content_margin_right = 11.0
	return gaya


func _ikon_saklar(nyala: bool, tersedia: bool) -> ImageTexture:
	var gambar := Image.create_empty(40, 22, false, Image.FORMAT_RGBA8)
	gambar.fill_rect(Rect2i(1, 2, 38, 18), BINGKAI if tersedia else Color("#384b50"))
	gambar.fill_rect(Rect2i(3, 4, 34, 14), Color("#1c4240") if nyala else Color("#15272c"))
	var kenop := TOSKA if nyala else AMBER
	if not tersedia:
		kenop = Color("#63847d") if nyala else Color("#55696e")
	gambar.fill_rect(Rect2i(22 if nyala else 5, 6, 13, 10), kenop)
	return ImageTexture.create_from_image(gambar)


func _gambar_grid() -> void:
	var area := Rect2(Vector2(17, 51), _ikhtisar.size - Vector2(34, 102))
	var warna := Color(0.24, 0.46, 0.46, 0.24)
	for x in range(int(area.position.x), int(area.end.x), 24):
		_grid.draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), warna)
	for y in range(int(area.position.y), int(area.end.y), 24):
		_grid.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), warna)
