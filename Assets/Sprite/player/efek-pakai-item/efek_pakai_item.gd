extends Node2D

const DURASI_PEMULIHAN := 0.85
const HIJAU := Color("#4afa92")
const HIJAU_TERANG := Color("#d4ffe0")
const SIAN := Color("#4bdbff")
const SIAN_TERANG := Color("#ccf9ff")
const TITIK_PLUS := [
	Vector2(-76.0, 66.0), Vector2(82.0, 82.0), Vector2(-106.0, 40.0),
	Vector2(104.0, 44.0), Vector2(-57.0, 20.0), Vector2(56.0, 9.0),
]

var _fase_pemulihan := 1.0
var _sisa_tempo := 0.0
var _durasi_tempo := 0.0


func _ready() -> void:
	set_process(false)


func mainkan_pemulihan() -> void:
	_fase_pemulihan = 0.0
	set_process(true)
	queue_redraw()


func atur_waktu_tempo(sisa: float, durasi: float) -> void:
	_sisa_tempo = sisa
	_durasi_tempo = durasi
	queue_redraw()


func hentikan() -> void:
	_fase_pemulihan = 1.0
	_sisa_tempo = 0.0
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_fase_pemulihan = minf(1.0, _fase_pemulihan + delta / DURASI_PEMULIHAN)
	if _fase_pemulihan >= 1.0:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if _sisa_tempo > 0.0:
		_gambar_tempo()
	if _fase_pemulihan < 1.0:
		_gambar_pemulihan()


func _gambar_pemulihan() -> void:
	# Gelombang naik dari kaki dan melebar di sekitar badan.
	var fase := _fase_pemulihan
	var pijar := 1.0 - smoothstep(0.08, 0.69, fase)
	if pijar > 0.0:
		var pusat := Vector2(0.0, lerpf(103.0, -57.0, fase))
		var radius := Vector2(lerpf(46.0, 115.0, ease(fase, 0.55)), lerpf(10.0, 25.0, fase))
		_gambar_busur(pusat, radius, PI, TAU, Color(HIJAU, pijar * 0.24), 2.0)
		_gambar_busur(pusat, radius, 0.0, PI, Color(HIJAU, pijar * 0.18), 10.0)
		_gambar_busur(pusat, radius, 0.0, PI, Color(HIJAU_TERANG, pijar * 0.82), 3.0)

	for i in TITIK_PLUS.size():
		var umur := clampf((fase - float(i) * 0.048) / 0.75, 0.0, 1.0)
		var terang := smoothstep(0.0, 0.15, umur) * (1.0 - smoothstep(0.54, 1.0, umur))
		if terang <= 0.0:
			continue
		var asal: Vector2 = TITIK_PLUS[i]
		var titik := asal + Vector2(signf(asal.x) * 18.0, -164.0) * umur
		var lengan := lerpf(9.5 - float(i % 3), 5.0, umur)
		for sumbu: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			var bentang := sumbu * lengan
			draw_line(titik - bentang, titik + bentang, Color(HIJAU, terang * 0.35), 10.0, true)
			draw_line(titik - bentang, titik + bentang, Color(HIJAU_TERANG, terang), 4.5, true)
		var ekor := titik + Vector2(-signf(asal.x) * 9.0, 25.0)
		draw_circle(ekor, 2.4, Color(HIJAU, terang * 0.75), true, -1.0, true)


func _gambar_tempo() -> void:
	var usia := _durasi_tempo - _sisa_tempo
	var pijar := 1.0 - smoothstep(0.0, 0.43, usia)
	var terang := smoothstep(0.0, 0.32, _sisa_tempo)
	var pusat := Vector2(0.0, -14.0)
	var radius := Vector2(103.0, 121.0)
	var sudut := usia * TAU / 1.9 - PI * 0.5

	if pijar > 0.0:
		var gelombang := radius * lerpf(1.0, 1.42, ease(clampf(usia / 0.43, 0.0, 1.0), 0.62))
		_gambar_busur(pusat, gelombang, 0.0, TAU, Color(SIAN, pijar * 0.65), 3.0)

	# Tanda jam menetap. Busur dan titik terang bergerak mengitari pemain.
	_gambar_busur(pusat, radius, 0.0, TAU, Color(SIAN, terang * 0.34), 2.0)
	for i in 12:
		var arah := Vector2.from_angle(float(i) * TAU / 12.0)
		var titik := pusat + (radius + Vector2(5.0, 5.0)) * arah
		var panjang := 12.0 if i % 3 == 0 else 6.0
		draw_line(titik, titik + arah * panjang, Color(SIAN, terang * 0.63), 2.2, true)
	_gambar_busur(pusat, radius, sudut - 1.42, sudut, Color(SIAN, terang * 0.21), 12.0)
	_gambar_busur(pusat, radius, sudut - 1.21, sudut, Color(SIAN_TERANG, terang * 0.89), 3.6)
	_gambar_busur(pusat, radius, sudut + PI - 0.62, sudut + PI, Color(SIAN, terang * 0.72), 3.2)

	var pijar_jam := pusat + radius * Vector2.from_angle(sudut)
	draw_circle(pijar_jam, 10.0, Color(SIAN, terang * 0.25), true, -1.0, true)
	draw_circle(pijar_jam, 4.8, Color(SIAN_TERANG, terang), true, -1.0, true)


func _gambar_busur(pusat: Vector2, radius: Vector2, awal: float, akhir: float, warna: Color, lebar: float) -> void:
	var segmen := maxi(4, ceili(absf(akhir - awal) * 8.0))
	var titik := PackedVector2Array()
	titik.resize(segmen + 1)
	for i in range(segmen + 1):
		var arah := Vector2.from_angle(lerpf(awal, akhir, float(i) / segmen))
		titik[i] = pusat + radius * arah
	draw_polyline(titik, warna, lebar, true)
