extends CanvasLayer
## Panel eksekusi dan penyusun perintah Robot Dermaga.

signal perintah_dipilih(indeks: int)
signal blok_dihapus(indeks: int)
signal lintasan_digeser(posisi: float)
signal program_dihapus
signal aksi_program
signal ditutup

const KONSOL := preload("res://Assets/Scripts/panel_robot_dermaga.gd")
const PENGGULUNG := preload("res://Assets/Sprite/UI/ProgramRobot/penggulung_rel.gd")
const TOMBOL_PERINTAH := preload("res://Assets/Sprite/UI/ProgramRobot/tombol_perintah_robot.gd")
const KREM := Color("#f4e3c4")
const MUTED := Color("#9bb2b1")
const AKTIF := Color("#a9ecc4")
const GALAT := Color("#ffab95")
const KUNINGAN := Color("#ad916a")

var _peta: PENGGULUNG
var _palet: Array[Button] = []
var _blok: Array[Button] = []
var _gaya_blok: Array[StyleBox] = []
var _gulir: ScrollContainer
var _urutan: HBoxContainer
var _jumlah: Label
var _status: Label
var _rujukan_petak: Label
var _jalankan: Button
var _hapus: Button
var _batas := 0
var _sorotan := -1


func bangun(tipe_petak: Array[String], batas: int) -> void:
	_batas = batas
	layer = 12
	hide()
	var wadah := PanelContainer.new()
	add_child(wadah)
	wadah.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	wadah.grow_vertical = Control.GROW_DIRECTION_BEGIN
	wadah.offset_left = 28
	wadah.offset_right = -28
	wadah.offset_bottom = -18
	var bingkai := _gaya(Color("#11252c"), KUNINGAN, 1, 14)
	bingkai.border_width_top = 3
	bingkai.shadow_color = Color(0.02, 0.05, 0.06, 0.72)
	bingkai.shadow_size = 9
	bingkai.shadow_offset = Vector2(0, 4)
	wadah.add_theme_stylebox_override("panel", bingkai)

	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 7)
	wadah.add_child(kolom)
	var judul := _label("Program Robot Dermaga", 24, KREM)
	kolom.add_child(judul)

	var baris_peta := HBoxContainer.new()
	kolom.add_child(baris_peta)
	var judul_peta := _label("Lintasan · Gulir atau seret", 14, MUTED)
	judul_peta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	baris_peta.add_child(judul_peta)
	_rujukan_petak = _label("", 15, KREM)
	baris_peta.add_child(_rujukan_petak)
	_peta = PENGGULUNG.new()
	_peta.atur_lintasan(tipe_petak)
	_peta.posisi_berubah.connect(func(posisi: float) -> void:
		_rujukan_petak.text = _peta.nama_petak()
		lintasan_digeser.emit(posisi))
	kolom.add_child(_peta)
	sorot_petak(0)

	var baris_palet := HBoxContainer.new()
	baris_palet.add_theme_constant_override("separation", 10)
	kolom.add_child(baris_palet)
	for i in KONSOL.PERINTAH.size():
		var t := TOMBOL_PERINTAH.new()
		t.atur(i)
		t.pressed.connect(perintah_dipilih.emit.bind(i))
		_palet.append(t)
		baris_palet.add_child(t)

	_jumlah = _label("", 14, MUTED)
	kolom.add_child(_jumlah)
	_gulir = ScrollContainer.new()
	_gulir.custom_minimum_size.y = 42
	_gulir.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var sabuk := _gulir.get_h_scroll_bar()
	sabuk.add_theme_stylebox_override("scroll", _gaya(Color("#152b31"), Color("#152b31"), 0, 3))
	sabuk.add_theme_stylebox_override("grabber", _gaya(Color("#867657"), Color("#867657"), 0, 3))
	sabuk.add_theme_stylebox_override("grabber_highlight", _gaya(KUNINGAN, KUNINGAN, 0, 3))
	kolom.add_child(_gulir)
	_urutan = HBoxContainer.new()
	_urutan.add_theme_constant_override("separation", 6)
	_gulir.add_child(_urutan)

	var bawah := HBoxContainer.new()
	bawah.add_theme_constant_override("separation", 8)
	kolom.add_child(bawah)
	_status = _label("", 15, KREM)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 34
	bawah.add_child(_status)

	_hapus = _tombol("Hapus Semua", GALAT)
	_hapus.pressed.connect(program_dihapus.emit)
	bawah.add_child(_hapus)
	_jalankan = _tombol("Jalankan", AKTIF)
	_jalankan.custom_minimum_size.x = 94
	_jalankan.pressed.connect(aksi_program.emit)
	bawah.add_child(_jalankan)
	var tutup := _tombol("Tutup", MUTED)
	tutup.pressed.connect(ditutup.emit)
	bawah.add_child(tutup)
	isi_program([])
	AudioManager.pasang_semua_tombol(wadah)


func isi_program(program: Array[int], ke_akhir := false) -> void:
	for tombol in _blok:
		_urutan.remove_child(tombol)
		tombol.queue_free()
	_blok.clear()
	_gaya_blok.clear()
	_sorotan = -1
	_jumlah.text = "Urutan · %d / %d blok · Klik blok untuk menghapus" % [program.size(), _batas]
	for i in program.size():
		var perintah := program[i]
		var t := _tombol("%02d  %s" % [i + 1, KONSOL.PERINTAH[perintah]], KONSOL.WARNA[perintah])
		t.pressed.connect(blok_dihapus.emit.bind(i))
		_urutan.add_child(t)
		AudioManager.pasang_tombol(t)
		_blok.append(t)
		_gaya_blok.append(t.get_theme_stylebox("disabled"))
	if ke_akhir and not _blok.is_empty():
		_lihat_blok.call_deferred(true)


func atur_aksi(berjalan: bool, selesai: bool) -> void:
	var terkunci := berjalan or selesai
	for t in _palet:
		t.disabled = terkunci or _blok.size() >= _batas
		t.queue_redraw()
	for t in _blok:
		t.disabled = terkunci
	_peta.atur_kunci(berjalan)
	_hapus.disabled = terkunci or _blok.is_empty()
	_jalankan.text = "Hentikan" if berjalan else "Jalankan"
	_jalankan.disabled = selesai or (_blok.is_empty() and not berjalan)


func sorot_langkah(indeks: int) -> void:
	if _sorotan >= 0:
		_blok[_sorotan].add_theme_stylebox_override("disabled", _gaya_blok[_sorotan])
	_sorotan = indeks
	if indeks >= 0:
		var t := _blok[indeks]
		t.add_theme_stylebox_override("disabled", _gaya(Color("#4d4130"), Color("#e3bf8a"), 2))
		_lihat_blok.call_deferred()


func _lihat_blok(terakhir := false) -> void:
	var indeks := _blok.size() - 1 if terakhir else _sorotan
	if indeks >= 0 and indeks < _blok.size():
		_gulir.ensure_control_visible(_blok[indeks])


func sorot_petak(indeks: int) -> void:
	_peta.fokus(indeks)
	_rujukan_petak.text = _peta.nama_petak()


func atur_sasaran(indeks: int, nama: String, sisa: int) -> void:
	_peta.atur_sasaran(indeks, nama, sisa)
	_rujukan_petak.text = _peta.nama_petak()


func atur_status(teks: String, warna := KREM) -> void:
	_status.text = teks
	_status.add_theme_color_override("font_color", warna)


func _label(teks: String, ukuran: int, warna: Color) -> Label:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_override("font", KONSOL.FONT)
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	return l


func _tombol(teks: String, warna: Color) -> Button:
	var t := Button.new()
	t.text = teks
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	t.custom_minimum_size.y = 32
	t.add_theme_font_override("font", KONSOL.FONT)
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", warna)
	t.add_theme_color_override("font_hover_color", Color.WHITE)
	t.add_theme_color_override("font_pressed_color", Color.WHITE)
	t.add_theme_color_override("font_disabled_color", warna.darkened(0.22))
	t.add_theme_stylebox_override("normal", _gaya(Color("#203a40"), warna.darkened(0.52), 1))
	t.add_theme_stylebox_override("hover", _gaya(Color("#315057"), warna, 1))
	t.add_theme_stylebox_override("pressed", _gaya(Color("#3e5a5b"), warna, 2))
	t.add_theme_stylebox_override("focus", _gaya(Color.TRANSPARENT, KREM, 2))
	t.add_theme_stylebox_override("disabled", _gaya(Color("#172f35"), warna.darkened(0.66), 1))
	return t


func _gaya(isi: Color, tepi: Color, garis: int, padding := 7) -> StyleBoxFlat:
	var gaya := StyleBoxFlat.new()
	gaya.bg_color = isi
	gaya.border_color = tepi
	gaya.set_border_width_all(garis)
	gaya.content_margin_left = padding
	gaya.content_margin_right = padding
	gaya.content_margin_top = padding * 0.64
	gaya.content_margin_bottom = padding * 0.64
	return gaya
