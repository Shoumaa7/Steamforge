extends "res://Assets/Scripts/Prototipe/prototipe_dasar.gd"
## PROTOTIPE 3 - PIPA UAP BERIRAMA  (pilar: PENGENALAN POLA)
## Tiap stasiun punya sepasang pipa (kiri & kanan) yang menyembur dengan pola berulang.
## Stasiun 1 menampilkan papan pola sebagai latihan ("kiri-kiri-kanan").
## Stasiun 2 & 3 tanpa papan: pemain harus mengamati sendiri polanya.

const PIPA := preload("res://Assets/Scripts/Prototipe/pipa_berirama.gd")
const DURASI_LANGKAH := 1.6
const STASIUN: Array[Dictionary] = [
	{"kiri": 1500.0, "kanan": 2150.0, "pola_kiri": "110", "pola_kanan": "001", "papan": true},
	{"kiri": 3000.0, "kanan": 3650.0, "pola_kiri": "101", "pola_kanan": "010", "papan": false},
	{"kiri": 4500.0, "kanan": 5150.0, "pola_kiri": "100", "pola_kanan": "011", "papan": false},
]

var _mulai_ms: int = 0

func _bangun() -> void:
	judul = "PROTOTIPE 3 - PIPA UAP BERIRAMA  (Pengenalan Pola)"
	_mulai_ms = Time.get_ticks_msec()
	buat_lantai(-900.0, 6400.0)
	buat_checkpoint(1000.0)
	buat_checkpoint(2600.0)
	buat_checkpoint(4000.0)

	for i in STASIUN.size():
		var s := STASIUN[i]
		var kiri: float = s["kiri"]
		var kanan: float = s["kanan"]
		_buat_pipa(kiri, s["pola_kiri"])
		_buat_pipa(kanan, s["pola_kanan"])
		buat_teks("STASIUN %d" % (i + 1), Vector2((kiri + kanan) / 2.0, -330.0), 30, KUNINGAN, 500.0)

	buat_teks("Amati urutan semburan uap,\nlalu menyeberang saat pipa sedang jeda.", Vector2(150.0, -120.0), 28, Color(0.95, 0.92, 0.8), 900.0)
	buat_area(Vector2(5900.0, LANTAI_Y - 300.0), Vector2(100.0, 700.0), func() -> void:
		tampilkan_pesan("Selesai! Pola: kiri-kiri-kanan, kiri-kanan-kiri, kiri-kanan-kanan.", 5.0))
	buat_teks("SELESAI", Vector2(5900.0, 120.0), 36, Color(0.5, 1.0, 0.8), 400.0)
	atur_status("Perhatikan polanya, jangan menyeberang saat uap menyembur.")

func _buat_pipa(x: float, pola: String) -> void:
	var p := PIPA.new()
	p.pola = pola
	p.durasi_langkah = DURASI_LANGKAH
	p.mulai_ms = _mulai_ms
	p.position = Vector2(x, LANTAI_Y)
	add_child(p)

func _proses_prototipe(_delta: float) -> void:
	queue_redraw()

# Papan pola stasiun 1: baris KIRI & KANAN, lingkaran terisi = menyembur, sorotan = langkah sekarang.
func _draw() -> void:
	var s := STASIUN[0]
	var pola_kiri: String = s["pola_kiri"]
	var pola_kanan: String = s["pola_kanan"]
	var pusat_x: float = (float(s["kiri"]) + float(s["kanan"])) / 2.0
	var font := ThemeDB.fallback_font
	var n := pola_kiri.length()
	var langkah_ini := int(floor(float(Time.get_ticks_msec() - _mulai_ms) / 1000.0 / DURASI_LANGKAH)) % n
	var x0 := pusat_x - 90.0
	var y0 := -200.0
	draw_rect(Rect2(x0 - 150.0, y0 - 40.0, 420.0, 200.0), Color(0.1, 0.11, 0.13, 0.9))
	draw_rect(Rect2(x0 - 150.0, y0 - 40.0, 420.0, 200.0), KUNINGAN, false, 3.0)
	draw_string(font, Vector2(x0 - 140.0, y0 + 20.0), "KIRI", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.9, 0.95, 1.0))
	draw_string(font, Vector2(x0 - 140.0, y0 + 100.0), "KANAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.9, 0.95, 1.0))
	for i in n:
		var cx := x0 + 40.0 + i * 70.0
		_lingkaran_pola(Vector2(cx, y0 + 8.0), pola_kiri.substr(i, 1) == "1")
		_lingkaran_pola(Vector2(cx, y0 + 88.0), pola_kanan.substr(i, 1) == "1")
		if i == langkah_ini:
			draw_rect(Rect2(cx - 30.0, y0 - 28.0, 60.0, 176.0), Color(1.0, 0.9, 0.5), false, 4.0)

func _lingkaran_pola(pos: Vector2, menyembur: bool) -> void:
	if menyembur:
		draw_circle(pos, 20.0, Color(1.0, 0.55, 0.2))
	else:
		draw_arc(pos, 18.0, 0.0, TAU, 24, Color(0.5, 0.55, 0.6), 3.0)
