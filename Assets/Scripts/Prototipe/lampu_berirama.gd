extends "res://Assets/Scripts/Prototipe/prototipe_dasar.gd"
## PROTOTIPE 3 - LAMPU BERIRAMA  (pilar: PENGENALAN POLA)
## 5 level berurutan. Tiap level punya lampu yang menyala berulang dengan pola warna tertentu
## dan deretan plat warna di lantai. Pemain mengamati polanya, lalu menginjak plat sesuai urutan.
## Urutan benar sampai habis -> gerbang terbuka. Salah injak -> urutan diulang dari awal.
## Level makin sulit: jumlah warna bertambah (2 -> 6) dan pola makin panjang.

const WARNA: Array[Color] = [
	Color(0.92, 0.26, 0.26),  # merah
	Color(0.27, 0.52, 0.96),  # biru
	Color(0.30, 0.85, 0.42),  # hijau
	Color(0.98, 0.86, 0.25),  # kuning
	Color(1.00, 0.55, 0.15),  # jingga
	Color(0.72, 0.42, 0.92),  # ungu
]
const NAMA_WARNA: Array[String] = ["Merah", "Biru", "Hijau", "Kuning", "Jingga", "Ungu"]

## "warna" = jumlah warna (pakai WARNA[0..warna-1]). "urutan" = indeks warna yang harus diinjak.
## Sengaja tidak ada warna yang sama berurutan (injakan harus keluar-masuk plat).
const LEVEL: Array[Dictionary] = [
	{"warna": 2, "urutan": [0, 1, 0, 1]},          # ABAB
	{"warna": 3, "urutan": [0, 1, 2, 0, 1, 2]},    # ABCABC (siklus)
	{"warna": 4, "urutan": [0, 1, 2, 3, 2, 1]},    # bolak-balik
	{"warna": 5, "urutan": [0, 2, 4, 1, 3, 0]},    # lompat satu warna
	{"warna": 6, "urutan": [0, 5, 1, 4, 2, 3]},    # zig-zag dari tepi ke tengah
]

const DURASI_NYALA := 0.7      # lama satu warna menyala
const DURASI_JEDA := 0.3       # jeda antar warna
const JEDA_ULANG := 1.6        # jeda panjang antar pengulangan pola (lampu menampilkan cincin putih)
const LEBAR_PLAT := 80.0
const JARAK_PLAT := 190.0      # jarak antar pusat plat; celahnya harus bisa dilompati
const TINGGI_PLAT := 14.0
const Y_LAMPU := -140.0        # tinggi pusat lampu (sama dengan papan prototipe sebelumnya)
const WAKTU_CAHAYA := 0.35
const WAKTU_SALAH := 0.7

var _mulai_ms: int = 0
var _stasiun: Array[Dictionary] = []

func _bangun() -> void:
	judul = "PROTOTIPE 3 - LAMPU BERIRAMA  (Pengenalan Pola)"
	_mulai_ms = Time.get_ticks_msec()

	var x := 1000.0
	for i in LEVEL.size():
		var n: int = LEVEL[i]["warna"]
		buat_checkpoint(x)

		var plat_awal := x + 450.0
		var lebar_baris := (n - 1) * JARAK_PLAT + LEBAR_PLAT
		var pusat_x := plat_awal + lebar_baris / 2.0
		var gerbang_x := plat_awal + lebar_baris + 350.0

		var rect_plat: Array[Rect2] = []
		var cahaya: Array = []
		for j in n:
			var cx := plat_awal + LEBAR_PLAT / 2.0 + j * JARAK_PLAT
			rect_plat.append(Rect2(cx - LEBAR_PLAT / 2.0, LANTAI_Y - TINGGI_PLAT, LEBAR_PLAT, TINGGI_PLAT))
			cahaya.append(0.0)
			buat_area(Vector2(cx, LANTAI_Y - 16.0), Vector2(LEBAR_PLAT, 40.0), func() -> void:
				_injak(i, j))

		var gerbang := buat_blok(gerbang_x, gerbang_x + 36.0, LANTAI_Y - 520.0, LANTAI_Y, BESI.lightened(0.1))
		buat_teks("LEVEL %d  -  %d WARNA" % [i + 1, n], Vector2(pusat_x, -330.0), 30, KUNINGAN, 600.0)

		_stasiun.append({
			"n": n,
			"urutan": LEVEL[i]["urutan"],
			"pusat_x": pusat_x,
			"rect_plat": rect_plat,
			"plat_cahaya": cahaya,
			"progres": 0,
			"selesai": false,
			"kilat_salah": 0.0,
			"gerbang": gerbang,
		})
		x = gerbang_x + 450.0

	buat_lantai(-900.0, x + 800.0)
	buat_teks("Perhatikan urutan nyala lampu,\nlalu injak plat warna yang sama sesuai urutannya.", Vector2(150.0, -120.0), 28, Color(0.95, 0.92, 0.8), 900.0)
	buat_area(Vector2(x + 300.0, LANTAI_Y - 300.0), Vector2(100.0, 700.0), func() -> void:
		tampilkan_pesan("Selesai! Kelima pola lampu berhasil dipecahkan.", 5.0))
	buat_teks("SELESAI", Vector2(x + 300.0, 120.0), 36, Color(0.5, 1.0, 0.8), 400.0)
	atur_status("Amati pola lampu, lalu injak plat warna sesuai urutan. Salah injak = ulang.")

# ------------------------------------------------------------ LOGIKA

func _injak(i: int, j: int) -> void:
	var s := _stasiun[i]
	if s["selesai"]:
		return
	var urutan: Array = s["urutan"]
	var progres: int = s["progres"]
	var cahaya: Array = s["plat_cahaya"]
	cahaya[j] = WAKTU_CAHAYA
	if int(urutan[progres]) == j:
		progres += 1
		s["progres"] = progres
		if progres >= urutan.size():
			_selesai_level(i)
		else:
			tampilkan_pesan("Benar! %s  (%d/%d)" % [NAMA_WARNA[j], progres, urutan.size()], 1.2)
	else:
		s["progres"] = 0
		s["kilat_salah"] = WAKTU_SALAH
		tampilkan_pesan("Salah! Urutan diulang dari awal.", 1.6)

func _selesai_level(i: int) -> void:
	var s := _stasiun[i]
	s["selesai"] = true
	_buka_gerbang(s)
	if i == LEVEL.size() - 1:
		tampilkan_pesan("Level terakhir selesai! Gerbang terbuka.", 3.0)
	else:
		tampilkan_pesan("Level %d selesai! Gerbang terbuka." % (i + 1), 3.0)

func _buka_gerbang(s: Dictionary) -> void:
	var g := s["gerbang"] as StaticBody2D
	(g.get_child(0) as CollisionShape2D).set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(g, "position:y", g.position.y - 520.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(g, "modulate:a", 0.0, 0.8)
	tw.tween_callback(g.queue_free)

func _proses_prototipe(delta: float) -> void:
	for s in _stasiun:
		s["kilat_salah"] = maxf(float(s["kilat_salah"]) - delta, 0.0)
		var cahaya: Array = s["plat_cahaya"]
		for j in cahaya.size():
			cahaya[j] = maxf(float(cahaya[j]) - delta, 0.0)
	queue_redraw()

## Warna lampu pada waktu t: indeks warna (>= 0), -1 = jeda singkat, -2 = jeda ulang (akhir pola).
func _warna_lampu(urutan: Array, t: float) -> int:
	var langkah := DURASI_NYALA + DURASI_JEDA
	var siklus := langkah * urutan.size() + JEDA_ULANG
	var w := fposmod(t, siklus)
	var k := int(floor(w / langkah))
	if k >= urutan.size():
		return -2
	if fposmod(w, langkah) < DURASI_NYALA:
		return int(urutan[k])
	return -1

# ------------------------------------------------------------ GAMBAR

func _draw() -> void:
	var sekarang := float(Time.get_ticks_msec() - _mulai_ms) / 1000.0
	for s in _stasiun:
		_gambar_stasiun(s, sekarang)

func _gambar_stasiun(s: Dictionary, sekarang: float) -> void:
	var n: int = s["n"]
	var urutan: Array = s["urutan"]
	var selesai: bool = s["selesai"]
	var progres: int = s["progres"]
	var pusat := Vector2(float(s["pusat_x"]), Y_LAMPU)
	var aktif := _warna_lampu(urutan, sekarang)

	# Rumah lampu
	var papan := Rect2(pusat.x - 70.0, pusat.y - 70.0, 140.0, 140.0)
	draw_rect(papan, Color(0.1, 0.11, 0.13, 0.92))
	var tepi := KUNINGAN
	if float(s["kilat_salah"]) > 0.0:
		tepi = Color(1.0, 0.25, 0.25)
	elif selesai:
		tepi = Color(0.4, 1.0, 0.7)
	draw_rect(papan, tepi, false, 4.0)

	# Lampu
	var warna_lampu := Color(0.22, 0.24, 0.27)
	if selesai:
		warna_lampu = Color(0.4, 1.0, 0.7)
	elif aktif >= 0:
		warna_lampu = WARNA[aktif]
		draw_circle(pusat, 58.0, Color(warna_lampu, 0.25))
	draw_circle(pusat, 44.0, warna_lampu)
	if aktif == -2 and not selesai:
		draw_arc(pusat, 50.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.8), 4.0)

	# Titik progres: jumlah titik = panjang pola
	var total := urutan.size()
	var x_awal := pusat.x - (total - 1) * 14.0
	for k in total:
		var p := Vector2(x_awal + k * 28.0, pusat.y + 96.0)
		if selesai or k < progres:
			draw_circle(p, 9.0, Color(0.4, 1.0, 0.7))
		else:
			draw_arc(p, 8.0, 0.0, TAU, 20, Color(0.5, 0.55, 0.6), 3.0)

	# Plat warna di lantai
	var rect_plat: Array = s["rect_plat"]
	var cahaya: Array = s["plat_cahaya"]
	for j in n:
		var r: Rect2 = rect_plat[j]
		var terang := clampf(float(cahaya[j]) / WAKTU_CAHAYA, 0.0, 1.0)
		var turun := 6.0 * terang
		draw_rect(r, Color(0.08, 0.08, 0.09))
		var isi := Rect2(r.position.x, r.position.y + turun, r.size.x, r.size.y - turun)
		draw_rect(isi, WARNA[j].lerp(Color.WHITE, 0.55 * terang))
		draw_rect(r, KUNINGAN.darkened(0.3), false, 2.0)
