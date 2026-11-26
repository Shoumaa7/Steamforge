extends "res://Assets/Scripts/Prototipe/prototipe_dasar.gd"
## PROTOTIPE 4 - KODE GERBANG  (pilar: ALGORITMA)
## Susun blok perintah (MAJU / LOMPAT / TUNGGU), lalu jalankan agar robot kecil sampai ke gerbang.
## - JURANG  : harus dilompati (LOMPAT melewati 1 petak).
## - UAP     : menyembur pada langkah ke-3, 6, 9, ... robot yang berada di petak uap saat itu hancur.
## Jika robot sampai di petak tujuan, gerbang untuk pemain terbuka.

const JUMLAH_SEL := 10
const X_SEL0 := 440.0
const LEBAR_SEL := 140.0
const Y_TRACK := -110.0
const TIPE_SEL: Array[String] = [
	"lantai", "lantai", "jurang", "lantai", "uap",
	"lantai", "jurang", "lantai", "lantai", "tujuan",
]
const MAKS_BLOK := 12
const DETIK_LANGKAH := 0.6
const WARNA_PERINTAH := {
	"maju": Color(0.45, 0.75, 1.0),
	"lompat": Color(0.55, 0.95, 0.6),
	"tunggu": Color(1.0, 0.75, 0.4),
}
const X_GERBANG := 2700.0

var _program: Array[String] = []
var _berjalan: bool = false
var _sel: int = 0
var _langkah_tampil: int = 0
var _sorot: int = -1
var _robot_pos: Vector2 = Vector2.ZERO
var _robot_warna: Color = Color.WHITE
var _robot_alpha: float = 1.0
var _gerbang: StaticBody2D
var _wadah_program: HFlowContainer
var _label_status: Label

func _bangun() -> void:
	judul = "PROTOTIPE 4 - KODE GERBANG  (Algoritma)"
	buat_lantai(-900.0, 4200.0)
	buat_checkpoint(500.0)

	_gerbang = StaticBody2D.new()
	_gerbang.set_script(load("res://Assets/Scripts/gate.gd"))
	_gerbang.position = Vector2(X_GERBANG, LANTAI_Y)
	add_child(_gerbang)
	buat_teks("GERBANG", Vector2(X_GERBANG, -40.0), 28, KUNINGAN, 300.0)
	buat_area(Vector2(3400.0, LANTAI_Y - 300.0), Vector2(100.0, 700.0), func() -> void:
		tampilkan_pesan("Selesai! Urutan perintah yang tepat = algoritma.", 4.0))
	buat_teks("SELESAI", Vector2(3400.0, 120.0), 36, Color(0.5, 1.0, 0.8), 400.0)

	_buat_ui()
	_reset_robot()
	atur_status("Susun program di panel kanan, lalu tekan JALANKAN.")

func _proses_prototipe(_delta: float) -> void:
	queue_redraw()

# ------------------------------------------------------------ UI PROGRAM

func _buat_ui() -> void:
	var lapisan := CanvasLayer.new()
	lapisan.layer = 6
	add_child(lapisan)
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -500.0
	panel.offset_right = -14.0
	panel.offset_top = 150.0
	panel.offset_bottom = 520.0
	lapisan.add_child(panel)
	var isi := MarginContainer.new()
	for sisi in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		isi.add_theme_constant_override(sisi, 12)
	panel.add_child(isi)
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 8)
	isi.add_child(kolom)

	kolom.add_child(_buat_label("PROGRAM ROBOT", 24, KUNINGAN))
	var bantuan := _buat_label("Klik blok perintah untuk menambah. Klik blok di program untuk menghapus.\nUap menyembur setiap 3 langkah.", 16, Color(0.8, 0.85, 0.9))
	bantuan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bantuan.custom_minimum_size = Vector2(460.0, 0.0)
	kolom.add_child(bantuan)

	var palet := HBoxContainer.new()
	palet.add_theme_constant_override("separation", 8)
	kolom.add_child(palet)
	for nama in ["maju", "lompat", "tunggu"]:
		var b := _buat_tombol(nama.to_upper(), WARNA_PERINTAH[nama])
		b.pressed.connect(_tambah.bind(nama))
		palet.add_child(b)

	kolom.add_child(_buat_label("Program (maks %d blok):" % MAKS_BLOK, 18, Color(0.9, 0.95, 1.0)))
	_wadah_program = HFlowContainer.new()
	_wadah_program.custom_minimum_size = Vector2(460.0, 110.0)
	_wadah_program.add_theme_constant_override("h_separation", 6)
	_wadah_program.add_theme_constant_override("v_separation", 6)
	kolom.add_child(_wadah_program)

	var aksi := HBoxContainer.new()
	aksi.add_theme_constant_override("separation", 8)
	kolom.add_child(aksi)
	var jalan := _buat_tombol("JALANKAN", Color(0.5, 1.0, 0.7))
	jalan.pressed.connect(_jalankan)
	aksi.add_child(jalan)
	var hapus := _buat_tombol("HAPUS SEMUA", Color(1.0, 0.5, 0.45))
	hapus.pressed.connect(_hapus_semua)
	aksi.add_child(hapus)

	_label_status = _buat_label("", 18, Color(1.0, 0.9, 0.6))
	_label_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_status.custom_minimum_size = Vector2(460.0, 0.0)
	kolom.add_child(_label_status)
	_segarkan_program()

func _buat_label(teks: String, ukuran: int, warna: Color) -> Label:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	if _font:
		l.add_theme_font_override("font", _font)
	return l

func _buat_tombol(teks: String, warna: Color) -> Button:
	var b := Button.new()
	b.text = teks
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 40.0)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", warna)
	b.add_theme_color_override("font_hover_color", warna.lightened(0.3))
	if _font:
		b.add_theme_font_override("font", _font)
	return b

func _tambah(perintah: String) -> void:
	if _berjalan:
		return
	if _program.size() >= MAKS_BLOK:
		_label_status.text = "Program penuh (maks %d blok)." % MAKS_BLOK
		return
	_program.append(perintah)
	_segarkan_program()

func _hapus_blok(indeks: int) -> void:
	if _berjalan or indeks >= _program.size():
		return
	_program.remove_at(indeks)
	_segarkan_program()

func _hapus_semua() -> void:
	if _berjalan:
		return
	_program.clear()
	_reset_robot()
	_segarkan_program()
	_label_status.text = ""

func _segarkan_program() -> void:
	for c in _wadah_program.get_children():
		_wadah_program.remove_child(c)
		c.queue_free()
	for i in _program.size():
		var perintah := _program[i]
		var b := _buat_tombol("%d. %s" % [i + 1, perintah.to_upper()], WARNA_PERINTAH[perintah])
		if i == _sorot:
			b.add_theme_stylebox_override("normal", _gaya_sorot())
		b.pressed.connect(_hapus_blok.bind(i))
		_wadah_program.add_child(b)

func _gaya_sorot() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.35, 0.3, 0.12)
	s.border_color = Color(1.0, 0.9, 0.5)
	s.set_border_width_all(3)
	s.set_corner_radius_all(4)
	return s

# ------------------------------------------------------------ EKSEKUSI

func _pos_sel(indeks: int) -> Vector2:
	return Vector2(X_SEL0 + indeks * LEBAR_SEL + LEBAR_SEL / 2.0, Y_TRACK)

func _reset_robot() -> void:
	_sel = 0
	_langkah_tampil = 0
	_sorot = -1
	_robot_pos = _pos_sel(0)
	_robot_warna = Color.WHITE
	_robot_alpha = 1.0

func _uap_aktif(langkah: int) -> bool:
	return langkah > 0 and langkah % 3 == 0

func _jalankan() -> void:
	if _berjalan or _program.is_empty():
		return
	_reset_robot()
	_berjalan = true
	_label_status.text = "Berjalan..."
	var hasil: String = await _eksekusi()
	if not is_inside_tree():
		return
	_sorot = -1
	_segarkan_program()
	match hasil:
		"sukses":
			_label_status.text = "BERHASIL! Robot sampai. Gerbang terbuka."
			tampilkan_pesan("Robot sampai! Gerbang terbuka.", 3.0)
			AudioManager.play_sfx("success", -7.0)
			_gerbang.call("buka")
			atur_status("Gerbang terbuka. Lanjut ke kanan.")
			_berjalan = false
			return
		"selesai":
			_label_status.text = "Program selesai, tapi robot belum sampai. Perbaiki urutannya."
			await get_tree().create_timer(0.9).timeout
			if not is_inside_tree():
				return
		_:
			_label_status.text = "GAGAL: %s. Perbaiki program lalu coba lagi." % hasil
			tampilkan_pesan("Robot gagal!", 1.6)
			AudioManager.play_sfx("failure", -7.0)
			await get_tree().create_timer(0.9).timeout
			if not is_inside_tree():
				return
	_reset_robot()
	_berjalan = false

## Menjalankan program langkah demi langkah. Mengembalikan "sukses", "selesai" atau alasan gagal.
func _eksekusi() -> String:
	for i in _program.size():
		_sorot = i
		_segarkan_program()
		var langkah := i + 1
		_langkah_tampil = langkah
		var perintah := _program[i]
		var tujuan := _sel
		var lompat := false
		match perintah:
			"maju":
				tujuan = mini(_sel + 1, JUMLAH_SEL - 1)
			"lompat":
				tujuan = mini(_sel + 2, JUMLAH_SEL - 1)
				lompat = true
		var awal := _robot_pos
		var akhir := _pos_sel(tujuan)
		var tw := create_tween()
		if lompat:
			tw.tween_method(func(u: float) -> void:
				_robot_pos = awal.lerp(akhir, u) + Vector2(0.0, -90.0 * sin(PI * u)), 0.0, 1.0, DETIK_LANGKAH)
		elif tujuan != _sel:
			tw.tween_property(self, "_robot_pos", akhir, DETIK_LANGKAH)
		else:
			tw.tween_interval(DETIK_LANGKAH)
		await tw.finished
		if not is_inside_tree():
			return "dibatalkan"
		_sel = tujuan
		var tipe := TIPE_SEL[_sel]
		if tipe == "jurang":
			await _animasi_jatuh()
			return "robot jatuh ke jurang di langkah %d" % langkah
		if tipe == "uap" and _uap_aktif(langkah):
			await _animasi_hancur()
			return "robot terkena uap di langkah %d" % langkah
		if tipe == "tujuan":
			return "sukses"
	return "selesai"

func _animasi_jatuh() -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "_robot_pos:y", _robot_pos.y + 260.0, 0.5).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_robot_alpha", 0.0, 0.5)
	await tw.finished

func _animasi_hancur() -> void:
	_robot_warna = Color(1.0, 0.3, 0.25)
	var tw := create_tween()
	tw.tween_property(self, "_robot_alpha", 0.0, 0.5)
	await tw.finished

# ------------------------------------------------------------ GAMBAR

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var kuningan := KUNINGAN
	var x_kiri := X_SEL0 - 40.0
	var lebar_total := JUMLAH_SEL * LEBAR_SEL + 80.0
	# bingkai monitor
	draw_rect(Rect2(x_kiri, Y_TRACK - 200.0, lebar_total, 330.0), Color(0.07, 0.09, 0.11))
	draw_rect(Rect2(x_kiri, Y_TRACK - 200.0, lebar_total, 330.0), kuningan, false, 5.0)
	draw_string(font, Vector2(x_kiri + 16.0, Y_TRACK - 165.0), "JALUR ROBOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, kuningan)
	draw_string(font, Vector2(x_kiri + lebar_total - 330.0, Y_TRACK - 165.0), "langkah: %d" % _langkah_tampil, HORIZONTAL_ALIGNMENT_RIGHT, 310.0, 26, Color(0.9, 0.95, 1.0))
	# petak
	for i in JUMLAH_SEL:
		var x := X_SEL0 + i * LEBAR_SEL
		var tipe := TIPE_SEL[i]
		draw_string(font, Vector2(x, Y_TRACK + 70.0), "%d" % i, HORIZONTAL_ALIGNMENT_CENTER, LEBAR_SEL, 20, Color(0.6, 0.65, 0.7))
		if tipe == "jurang":
			draw_rect(Rect2(x + 10.0, Y_TRACK + 6.0, LEBAR_SEL - 20.0, 52.0), Color(0.02, 0.02, 0.03))
			draw_string(font, Vector2(x, Y_TRACK + 40.0), "JURANG", HORIZONTAL_ALIGNMENT_CENTER, LEBAR_SEL, 18, Color(0.85, 0.35, 0.3))
			continue
		draw_rect(Rect2(x + 4.0, Y_TRACK, LEBAR_SEL - 8.0, 26.0), kuningan.darkened(0.45))
		draw_rect(Rect2(x + 4.0, Y_TRACK, LEBAR_SEL - 8.0, 6.0), kuningan)
		if tipe == "uap":
			draw_rect(Rect2(x + 48.0, Y_TRACK - 22.0, 44.0, 22.0), Color(0.55, 0.38, 0.16))
			if _uap_aktif(_langkah_tampil):
				for dx: float in [-26.0, 0.0, 26.0]:
					draw_colored_polygon(PackedVector2Array([
						Vector2(x + 70.0 + dx, Y_TRACK - 22.0),
						Vector2(x + 70.0 + dx - 20.0, Y_TRACK - 190.0),
						Vector2(x + 70.0 + dx + 20.0, Y_TRACK - 190.0)]), Color(0.92, 0.96, 1.0, 0.55))
			else:
				draw_string(font, Vector2(x, Y_TRACK - 34.0), "UAP /3", HORIZONTAL_ALIGNMENT_CENTER, LEBAR_SEL, 18, Color(0.7, 0.8, 0.9))
		elif tipe == "tujuan":
			draw_rect(Rect2(x + 58.0, Y_TRACK - 90.0, 8.0, 90.0), Color(0.75, 0.75, 0.78))
			draw_colored_polygon(PackedVector2Array([
				Vector2(x + 66.0, Y_TRACK - 90.0),
				Vector2(x + 122.0, Y_TRACK - 68.0),
				Vector2(x + 66.0, Y_TRACK - 46.0)]), Color(0.3, 0.9, 0.6))
	# robot
	var a := _robot_alpha
	var warna := Color(_robot_warna.r * 0.85, _robot_warna.g * 0.75, _robot_warna.b * 0.6, a)
	var dasar := _robot_pos
	draw_rect(Rect2(dasar.x - 34.0, dasar.y - 74.0, 68.0, 56.0), warna)
	draw_rect(Rect2(dasar.x - 34.0, dasar.y - 74.0, 68.0, 8.0), Color(1.0, 1.0, 1.0, a * 0.45))
	draw_circle(dasar + Vector2(0.0, -48.0), 11.0, Color(0.3, 0.95, 1.0, a))
	draw_circle(dasar + Vector2(-20.0, -10.0), 11.0, Color(0.15, 0.15, 0.17, a))
	draw_circle(dasar + Vector2(20.0, -10.0), 11.0, Color(0.15, 0.15, 0.17, a))
