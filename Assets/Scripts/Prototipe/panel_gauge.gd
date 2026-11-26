extends "res://Assets/Scripts/Prototipe/prototipe_dasar.gd"
## PROTOTIPE 2 - PANEL KONTROL PENUH GAUGE  (pilar: ABSTRAKSI)
## Banyak dial dan tuas, tapi pintu hanya terhubung ke 2 kontrol (ditulis di papan petunjuk).
## Pemain harus menyaring informasi: abaikan kontrol lain, fokus pada yang relevan.
## Kontrol yang relevan diacak setiap scene dimulai / diulang (tombol R).

const KONTROL := preload("res://Assets/Scripts/Prototipe/kontrol_gauge.gd")
const NAMA_DIAL: Array[String] = [
	"TEKANAN KETEL", "SUHU CEROBONG", "ALIRAN AIR", "PUTARAN GIR",
	"VOLTASE A", "VOLTASE B", "TEKANAN PIPA", "KELEMBABAN",
]
const NAMA_TUAS: Array[String] = [
	"KATUP UTAMA", "TUAS PENDINGIN", "RELAI CADANGAN", "REM DARURAT",
	"PENGUNCI", "SAKLAR LAMPU",
]
const X_PANEL := 700.0
const SPASI := 250.0
const Y_KONTROL := 150.0
const X_GERBANG := 4900.0

var _kontrol: Array[KONTROL] = []
var _dial_target: KONTROL
var _tuas_target: KONTROL
var _nilai_dial_target: int = 3
var _gerbang: StaticBody2D
var _terbuka: bool = false
var _dial_ok: bool = false
var _tuas_ok: bool = false

func _bangun() -> void:
	judul = "PROTOTIPE 2 - PANEL KONTROL  (Abstraksi)"
	buat_lantai(-900.0, 6200.0)
	buat_checkpoint(200.0)

	# --- pilih kontrol yang relevan secara acak ---
	var indeks_dial := randi() % NAMA_DIAL.size()
	var indeks_tuas := randi() % NAMA_TUAS.size()
	_nilai_dial_target = randi_range(1, 5)

	# --- susun semua kontrol dalam urutan acak ---
	var daftar: Array = []
	for i in NAMA_DIAL.size():
		daftar.append([KONTROL.Jenis.DIAL, i])
	for i in NAMA_TUAS.size():
		daftar.append([KONTROL.Jenis.TUAS, i])
	daftar.shuffle()

	var lebar_panel := daftar.size() * SPASI + 120.0
	buat_kotak(X_PANEL - 150.0, X_PANEL - 150.0 + lebar_panel, Y_KONTROL - 140.0, LANTAI_Y, Color(0.09, 0.1, 0.12))
	buat_kotak(X_PANEL - 150.0, X_PANEL - 150.0 + lebar_panel, Y_KONTROL - 140.0, Y_KONTROL - 128.0, KUNINGAN.darkened(0.3))

	for n in daftar.size():
		var jenis: int = daftar[n][0]
		var idx: int = daftar[n][1]
		var k := KONTROL.new()
		k.jenis = jenis
		k.position = Vector2(X_PANEL + n * SPASI, Y_KONTROL)
		if jenis == KONTROL.Jenis.DIAL:
			k.nama = NAMA_DIAL[idx]
			k.nilai = randi_range(0, k.maks)
			k.goyang = randf() < 0.4
			if idx == indeks_dial:
				_dial_target = k
				while k.nilai == _nilai_dial_target:
					k.nilai = randi_range(0, k.maks)
				k.goyang = false
		else:
			k.nama = NAMA_TUAS[idx]
			k.nilai = randi_range(0, 1)
			if idx == indeks_tuas:
				_tuas_target = k
				k.nilai = 0
		add_child(k)
		_kontrol.append(k)

	# --- papan petunjuk di dinding dekat awal ---
	buat_kotak(-360.0, 340.0, 30.0, 330.0, Color(0.16, 0.14, 0.1))
	buat_kotak(-360.0, 340.0, 30.0, 40.0, KUNINGAN)
	buat_teks("CATATAN TEKNISI", Vector2(-10.0, 60.0), 30, KUNINGAN, 680.0)
	buat_teks("Pintu hanya terhubung ke 2 kontrol:\n\n- Dial \"%s\"  =  %d\n- Tuas \"%s\"  =  HIDUP\n\nKontrol lain tidak ada hubungannya." % [
			_dial_target.nama, _nilai_dial_target, _tuas_target.nama],
		Vector2(-10.0, 110.0), 24, Color(0.95, 0.92, 0.8), 680.0)

	# --- gerbang & akhir ---
	_gerbang = StaticBody2D.new()
	_gerbang.set_script(load("res://Assets/Scripts/gate.gd"))
	_gerbang.position = Vector2(X_GERBANG, LANTAI_Y)
	add_child(_gerbang)
	buat_teks("PINTU", Vector2(X_GERBANG, -40.0), 28, KUNINGAN, 300.0)
	buat_area(Vector2(5700.0, LANTAI_Y - 300.0), Vector2(100.0, 700.0), func() -> void:
		tampilkan_pesan("Selesai! Kamu menyaring 2 kontrol penting dari %d." % _kontrol.size(), 4.0))
	buat_teks("SELESAI", Vector2(5700.0, 120.0), 36, Color(0.5, 1.0, 0.8), 400.0)

	atur_status("Baca catatan teknisi, lalu atur 2 kontrol yang relevan.")
	queue_redraw()

func _proses_prototipe(_delta: float) -> void:
	var pusat := pusat_pemain()
	var terdekat: KONTROL = null
	var jarak := 125.0
	for k in _kontrol:
		var d := absf(k.global_position.x - pusat.x)
		if d < jarak:
			jarak = d
			terdekat = k
	if terdekat != null:
		atur_aksi("F: ubah  %s" % terdekat.nama)
		if Input.is_action_just_pressed("interaksi"):
			terdekat.putar()
			_periksa()
	else:
		atur_aksi("")
	queue_redraw()

func _periksa() -> void:
	_dial_ok = _dial_target.nilai == _nilai_dial_target
	_tuas_ok = _tuas_target.nilai == 1
	if _dial_ok and _tuas_ok and not _terbuka:
		_terbuka = true
		_gerbang.call("buka")
		tampilkan_pesan("Kedua kontrol tepat! Pintu terbuka.", 3.0)
		atur_status("Pintu terbuka. Lanjut ke kanan.")

# Dua lampu indikator di dekat pintu: menyala hijau saat tiap kontrol relevan sudah benar.
func _draw() -> void:
	var font := ThemeDB.fallback_font
	var x := X_GERBANG - 260.0
	draw_circle(Vector2(x, 100.0), 18.0, Color(0.3, 0.9, 0.6) if _dial_ok else Color(0.3, 0.12, 0.1))
	draw_string(font, Vector2(x + 30.0, 108.0), "DIAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.9, 0.95, 1.0))
	draw_circle(Vector2(x, 160.0), 18.0, Color(0.3, 0.9, 0.6) if _tuas_ok else Color(0.3, 0.12, 0.1))
	draw_string(font, Vector2(x + 30.0, 168.0), "TUAS", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.9, 0.95, 1.0))
