extends Node2D
## Satu kontrol pada panel: dial (nilai 0..maks) atau tuas (0 = MATI, 1 = HIDUP).
## Seluruhnya digambar lewat kode. Dipakai prototipe "Panel Kontrol Penuh Gauge".

enum Jenis { DIAL, TUAS }

var jenis: Jenis = Jenis.DIAL
var nama: String = ""
var nilai: int = 0
var maks: int = 5
var goyang: bool = false     # jarum dial bergetar (pengecoh visual)

var _t: float = 0.0
var _fase: float = 0.0
var _frek_led: float = 1.0

func _ready() -> void:
	_fase = randf() * TAU
	_frek_led = randf_range(1.5, 5.0)

func putar() -> void:
	nilai = nilai_berikutnya(jenis, nilai, maks)
	queue_redraw()

static func nilai_berikutnya(jenis_kontrol: Jenis, saat_ini: int, batas: int) -> int:
	return (saat_ini + 1) % (batas + 1) if jenis_kontrol == Jenis.DIAL else 1 - saat_ini

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var kuningan := Color(0.82, 0.58, 0.22)
	var gelap := Color(0.1, 0.1, 0.11)
	var font := ThemeDB.fallback_font
	# Kotak dasar tiap kontrol
	draw_rect(Rect2(-100.0, -100.0, 200.0, 250.0), Color(0.13, 0.14, 0.16), true)
	draw_rect(Rect2(-100.0, -100.0, 200.0, 250.0), kuningan.darkened(0.45), false, 3.0)
	# LED berkedip (hiasan)
	var led_nyala := sin(_t * _frek_led + _fase) > 0.0
	draw_circle(Vector2(78.0, -78.0), 8.0, Color(1.0, 0.35, 0.2) if led_nyala else Color(0.25, 0.1, 0.08))
	if jenis == Jenis.DIAL:
		draw_circle(Vector2.ZERO, 74.0, kuningan)
		draw_circle(Vector2.ZERO, 66.0, gelap)
		for v in range(maks + 1):
			var a_tick := deg_to_rad(135.0 + 270.0 * float(v) / float(maks))
			var arah_tick := Vector2(cos(a_tick), sin(a_tick))
			draw_line(arah_tick * 52.0, arah_tick * 64.0, Color(0.9, 0.9, 0.9), 3.0)
		var a := deg_to_rad(135.0 + 270.0 * float(nilai) / float(maks))
		if goyang:
			a += sin(_t * 9.0 + _fase) * 0.07
		var arah := Vector2(cos(a), sin(a))
		draw_line(Vector2.ZERO, arah * 56.0, Color(1.0, 0.45, 0.25), 6.0)
		draw_circle(Vector2.ZERO, 9.0, kuningan)
		draw_string(font, Vector2(-30.0, 100.0), "%d" % nilai, HORIZONTAL_ALIGNMENT_CENTER, 60.0, 26, Color(0.9, 0.95, 1.0))
	else:
		draw_rect(Rect2(-60.0, 10.0, 120.0, 44.0), gelap)
		draw_rect(Rect2(-60.0, 10.0, 120.0, 44.0), kuningan, false, 4.0)
		var hidup := nilai == 1
		var sudut := deg_to_rad(-62.0) if hidup else deg_to_rad(-118.0)
		var ujung := Vector2(cos(sudut), sin(sudut)) * 90.0 + Vector2(0.0, 30.0)
		draw_line(Vector2(0.0, 30.0), ujung, Color(0.7, 0.72, 0.75), 12.0)
		draw_circle(ujung, 17.0, Color(0.3, 0.9, 0.6) if hidup else Color(0.85, 0.3, 0.25))
		draw_circle(Vector2(0.0, 30.0), 12.0, kuningan)
		draw_string(font, Vector2(-40.0, 100.0), "HIDUP" if hidup else "MATI", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 24, Color(0.9, 0.95, 1.0))
	draw_string(font, Vector2(-98.0, 136.0), nama, HORIZONTAL_ALIGNMENT_CENTER, 196.0, 19, Color(1.0, 0.82, 0.4))
