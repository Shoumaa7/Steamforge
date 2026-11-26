@tool
extends Node2D
## Stasiun sinyal dermaga. Origin berada di permukaan jembatan.

signal pola_selesai

enum Fase { SIAGA, PUTAR, JAWAB, SELESAI }

const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const PELAT := preload("res://Assets/Sprite/Objek/LampuBerirama/pelat-panel-dermaga.png")
const LAMPU := preload("res://Assets/Sprite/Objek/LampuBerirama/lampu-sinyal-kuningan.png")
const WARNA: Array[Color] = [Color("#59dcff"), Color("#ffca6b"), Color("#ff8a9a"), Color("#a9eda7")]
const NAMA: Array[String] = ["Biru", "Amber", "Merah", "Hijau"]
const TINTA := Color("#0b171e")
const KREM := Color("#ffe7be")
const REDUP := Color("#75999c")
const SIAP := Color("#9ef5cc")
const SALAH := Color("#ff8a81")
const PUTAR := 4
const X_PUTAR := 428.0
const TIANG_KIRI := -398.0
const TIANG_KANAN := 492.0
const POSISI_PANEL := Vector2((TIANG_KIRI + TIANG_KANAN) * 0.5, 77.0)
const Y_KATUP := -136.0
const JARAK_KATUP := 194.0
const JANGKAUAN := 88.0
const AWAL := 0.7
const LANGKAH := 0.96
const NYALA := 0.69

@export_range(1, 5) var nomor := 1:
	set(nilai):
		nomor = nilai
		queue_redraw()
@export var urutan := PackedInt32Array([0, 1, 0, 1]):
	set(nilai):
		urutan = nilai
		jumlah_katup = 0
		for indeks in urutan:
			jumlah_katup = maxi(jumlah_katup, indeks + 1)
		queue_redraw()
@export var cahaya: GradientTexture2D
@export var putar_di_kiri := false:
	set(nilai):
		putar_di_kiri = nilai
		queue_redraw()

var jumlah_katup := 2
var fase := Fase.SIAGA
var progres := 0
var _sorotan := -1
var _waktu_putar := 0.0
var _lampu_aktif := -1
var _kilat := 0.0
var _keliru := false


func _ready() -> void:
	set_process(false)


func pulihkan(selesai: bool) -> void:
	fase = Fase.SELESAI if selesai else Fase.SIAGA
	progres = urutan.size() if selesai else 0
	_lampu_aktif = -1
	_kilat = 0.0
	_keliru = false
	set_process(false)
	queue_redraw()


func sorot(kaki: Vector2, bisa_interaksi: bool) -> void:
	var lokal := to_local(kaki)
	var pilihan := -1
	if bisa_interaksi and fase in [Fase.SIAGA, Fase.JAWAB] and lokal.y >= -150.0 and lokal.y <= 60.0:
		if absf(lokal.x - _x_putar()) <= JANGKAUAN:
			pilihan = PUTAR
		elif fase == Fase.JAWAB:
			for i in jumlah_katup:
				if absf(lokal.x - _x_katup(i)) <= JANGKAUAN:
					pilihan = i
					break
	if _sorotan != pilihan:
		_sorotan = pilihan
		queue_redraw()


func gunakan() -> bool:
	if _sorotan < 0 or fase in [Fase.PUTAR, Fase.SELESAI]:
		return false
	if _sorotan == PUTAR:
		fase = Fase.PUTAR
		progres = 0
		_keliru = false
		_kilat = 0.0
		_waktu_putar = 0.0
		_lampu_aktif = -1
		set_process(true)
		AudioManager.play_sfx("mechanism_stop")
		queue_redraw()
	elif fase == Fase.JAWAB and not (_keliru and _kilat > 0.0):
		_masukkan(_sorotan)
	return true


func _masukkan(indeks: int) -> void:
	if indeks == urutan[progres]:
		progres += 1
		_keliru = false
		_lampu_aktif = indeks
		_kilat = 0.32
		if progres == urutan.size():
			pulihkan(true)
			pola_selesai.emit()
		else:
			AudioManager.play_sfx("mechanism_stop", -3.0)
			set_process(true)
	else:
		progres = 0
		_keliru = true
		_lampu_aktif = -1
		_kilat = 0.8
		AudioManager.play_sfx("failure", -5.0)
		set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if fase == Fase.PUTAR:
		_waktu_putar += delta
		var waktu_sinyal := _waktu_putar - AWAL
		var langkah := floori(waktu_sinyal / LANGKAH)
		var lampu := -1
		if langkah >= urutan.size():
			fase = Fase.JAWAB
			_lampu_aktif = -1
			set_process(false)
			AudioManager.play_sfx("mechanism_stop", -5.0)
			queue_redraw()
			return
		if langkah >= 0 and fposmod(waktu_sinyal, LANGKAH) < NYALA:
			lampu = urutan[langkah]
		if _lampu_aktif != lampu:
			_lampu_aktif = lampu
			if lampu >= 0:
				AudioManager.play_sfx_at("mechanism_stop", global_position, -6.0, 1200.0, 0.0)
			queue_redraw()
	elif _kilat > 0.0:
		_kilat = maxf(_kilat - delta, 0.0)
		if _kilat == 0.0:
			_lampu_aktif = -1
			set_process(false)
			queue_redraw()


func _x_putar() -> float:
	return -X_PUTAR if putar_di_kiri else X_PUTAR


func _x_katup(indeks: int) -> float:
	var offset := (indeks + 1) * JARAK_KATUP
	return _x_putar() + offset if putar_di_kiri else _x_putar() - offset


func _draw() -> void:
	var kiri := -TIANG_KANAN if putar_di_kiri else TIANG_KIRI
	var kanan := -TIANG_KIRI if putar_di_kiri else TIANG_KANAN
	for x in [kiri, kanan]:
		_pipa(Vector2(x, -375), Vector2(x, -4))
		draw_texture_rect(PELAT, Rect2(x - 45, -27, 90, 27), false)
	_pipa(Vector2(kiri, -113), Vector2(kanan, -113))
	draw_set_transform(Vector2(-POSISI_PANEL.x, POSISI_PANEL.y) if putar_di_kiri else POSISI_PANEL)
	draw_texture_rect(PELAT, Rect2(-490, -624, 980, 291), false)
	_gambar_lensa(Vector2(-336, -479), 0.67)
	_teks("Suar Pasang   %02d / 05" % nomor, Vector2(-220, -519), 44, KREM)

	var instruksi := "Amati warna dan simbol."
	var petunjuk := "Tekan F di katup PUTAR."
	var warna := REDUP
	match fase:
		Fase.PUTAR:
			instruksi = "Amati urutan nyala."
			petunjuk = "Tunggu sampai lampu berhenti."
			warna = WARNA[0]
		Fase.JAWAB:
			instruksi = "Ulangi dengan katup yang cocok."
			petunjuk = "%d / %d sinyal cocok" % [progres, urutan.size()]
			warna = SIAP
			if _keliru:
				instruksi = "Keliru. Mulai lagi dari awal."
				petunjuk = "Pakai PUTAR untuk melihat ulang."
				warna = SALAH
		Fase.SELESAI:
			instruksi = "Pola cocok."
			petunjuk = "Brankas ada di ujung kanan." if putar_di_kiri else "Brankas ada di ujung kiri."
			warna = SIAP
	_teks(instruksi, Vector2(-220, -474), 32, KREM)
	_teks(petunjuk, Vector2(-220, -433), 28, warna)
	for i in urutan.size():
		var titik := Vector2(-212 + i * 31, -406)
		draw_circle(titik, 8.0, Color("#101e24"), true, -1, true)
		if i < progres:
			draw_circle(titik, 7.0, SIAP, true, -1.0, true)
		else:
			draw_circle(titik, 7.0, REDUP, false, 2.0, true)

	draw_set_transform(Vector2.ZERO)
	for i in jumlah_katup:
		_gambar_katup(i, _x_katup(i), NAMA[i].to_upper(), WARNA[i])
	_gambar_katup(PUTAR, _x_putar(), "PUTAR", KREM)


func _pipa(dari: Vector2, ke: Vector2) -> void:
	draw_line(dari, ke, TINTA, 30.0, true)
	draw_line(dari, ke, Color("#504036"), 20.0, true)
	draw_line(dari - Vector2(5, 5), ke - Vector2(5, 5), Color("#947253"), 4.0, true)


func _gambar_lensa(pusat: Vector2, skala: float) -> void:
	var warna := Color.TRANSPARENT
	var simbol := _lampu_aktif
	if fase == Fase.SELESAI:
		warna = SIAP
		simbol = 5
	elif _keliru and _kilat > 0.0:
		warna = SALAH
		simbol = 6
	elif _lampu_aktif >= 0:
		warna = WARNA[_lampu_aktif]

	if warna.a > 0.0 and cahaya:
		_sinar(pusat, 172.0, Color(warna, 0.30))
	var ukuran := LAMPU.get_size() * skala
	draw_texture_rect(LAMPU, Rect2(pusat - ukuran / 2.0, ukuran), false)
	if warna.a > 0.0:
		draw_circle(pusat, 56.0, Color(warna, 0.18), true, -1, true)
		_sinar(pusat, 62.0, Color(warna, 0.86))
		draw_arc(pusat, 54.0, 0.0, TAU, 48, Color(warna, 0.75), 2.0, true)
		_gambar_simbol(pusat, simbol, 35.0, warna.lerp(Color.WHITE, 0.7))


func _sinar(pusat: Vector2, radius: float, warna: Color) -> void:
	if cahaya:
		draw_texture_rect(cahaya, Rect2(pusat - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, warna)


func _gambar_katup(indeks: int, x: float, judul: String, warna: Color) -> void:
	var pusat := Vector2(x, Y_KATUP)
	var disorot := indeks == _sorotan
	var ditekan := _lampu_aktif == indeks and fase == Fase.JAWAB
	draw_texture_rect(PELAT, Rect2(x - 83, -90, 166, 50), false)
	_teks(judul, Vector2(x, -57), 23, warna, true)
	var ukuran := Vector2(90, 125)
	draw_texture_rect(LAMPU, Rect2(pusat - ukuran / 2.0, ukuran), false)
	draw_circle(pusat, 28.0, Color(warna, 0.19), true, -1, true)
	if ditekan or disorot:
		_sinar(pusat, 43.0, Color(warna, 0.55))
	draw_circle(pusat, 28.0, Color(warna, 0.86 if disorot or ditekan else 0.43), false, 2.0, true)
	_gambar_simbol(pusat, indeks, 15.0, warna)
	if disorot:
		draw_texture_rect(PELAT, Rect2(x - 82, -277, 164, 44), false)
		_teks("F  ·  " + judul, Vector2(x, -248), 23, KREM, true)


func _gambar_simbol(p: Vector2, simbol: int, r: float, warna: Color) -> void:
	var tebal := maxf(3.0, r * 0.14)
	match simbol:
		0:
			draw_arc(p, r * 0.72, 0.0, TAU, 40, warna, tebal, true)
		1:
			draw_polyline(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r),
				p + Vector2(-r, 0), p + Vector2(0, -r)]), warna, tebal, true)
		2:
			draw_polyline(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, r * 0.7),
				p + Vector2(-r, r * 0.7), p + Vector2(0, -r)]), warna, tebal, true)
		3:
			var ombak := PackedVector2Array()
			for i in 25:
				var t := float(i) / 24.0
				ombak.append(p + Vector2(lerpf(-r, r, t), -sin(t * TAU) * r * 0.38))
			draw_polyline(ombak, warna, tebal, true)
		PUTAR:
			draw_arc(p, r * 0.8, -0.8, TAU - 1.8, 36, warna, tebal, true)
			draw_polyline(PackedVector2Array([p + Vector2(r * 0.6, -r), p + Vector2(r * 0.58, -r * 0.55),
				p + Vector2(r, -r * 0.52)]), warna, tebal, true)
		5:
			draw_polyline(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(-r * 0.25, r * 0.63),
				p + Vector2(r, -r * 0.7)]), warna, tebal, true)
		6:
			draw_line(p + Vector2(-r, -r), p + Vector2(r, r), warna, tebal, true)
			draw_line(p + Vector2(-r, r), p + Vector2(r, -r), warna, tebal, true)


func _teks(teks: String, posisi: Vector2, ukuran: int, warna: Color, tengah := false) -> void:
	var awal := posisi
	if tengah:
		awal.x -= FONT.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x / 2.0
	draw_string_outline(FONT, awal, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, 5, TINTA)
	draw_string(FONT, awal, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, warna)
