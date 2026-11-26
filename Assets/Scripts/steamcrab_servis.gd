@tool
extends Node2D
## Visual Steamcrab servis. Bagian yang bermasalah punya gerak dan efek masing-masing.

const SHEET := preload("res://Assets/Sprite/Objek/BedahSteamcrab/steamcrab-servis.png")
const KUNCI := preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-dekomposisi.png")
const UKURAN := Vector2(256, 224)
const TUAS := Vector2(84, -109)
const BOCOR := Vector2(-60, -123)

var kaki_pulih := false
var capit_pulih := false
var boiler_pulih := false
var berjalan := false
var jangkauan := 0.0
var membawa_kunci := false
var _waktu := 0.0


func atur_perbaikan(mask: int) -> void:
	kaki_pulih = (mask & 1) != 0
	capit_pulih = (mask & 2) != 0
	boiler_pulih = (mask & 4) != 0
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	_waktu += delta
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		_gambar_badan(0, 0.0, 0.0)
		return

	var fase := fmod(_waktu, 2.0)
	var frame := int(_waktu * 16.0) % 12 if berjalan else 0
	if not kaki_pulih and fase < 0.45:
		frame = int(fase * 15.0)
	var hentak := sin(fase * TAU / 0.48) * (1.0 - smoothstep(0.0, 0.65, fase))
	var sudut := 0.0 if kaki_pulih else -0.065 + hentak * 0.07
	if not capit_pulih:
		sudut += sin(_waktu * 31.0) * (0.014 if fase > 1.5 else 0.0)
	draw_set_transform(Vector2(0, -4), 0.0, Vector2(1, 0.13))
	draw_circle(Vector2.ZERO, 90.0, Color(0.035, 0.065, 0.07, 0.48))
	_gambar_badan(frame, sudut, jangkauan)
	if membawa_kunci:
		draw_texture_rect(KUNCI, Rect2(Vector2(78 + jangkauan * 23, -117), Vector2(63, 36)), false)
	if not capit_pulih and fase > 1.5:
		var kilat := fmod(_waktu * 11.0, 1.0)
		draw_line(TUAS, TUAS + Vector2(7, -13) * kilat, Color("#ffbe6b"), 2.0, true)
		draw_line(TUAS, TUAS + Vector2(-9, -7) * kilat, Color("#ffe6b6"), 2.0, true)
	if not boiler_pulih:
		for i in 5:
			var umur := fmod(_waktu * 0.85 + i * 0.2, 1.0)
			var pusat := BOCOR + Vector2(-38.0 * umur, -64.0 * umur + sin(umur * 10.0) * 3.0)
			draw_circle(pusat, 3.0 + umur * 10.0, Color(0.77, 0.91, 0.89, (1.0 - umur) * 0.62), true, -1.0, true)


func _gambar_badan(frame: int, sudut: float, raih: float) -> void:
	var sumber := Vector2((frame % 6) * UKURAN.x, floorf(frame / 6.0) * UKURAN.y)
	var tujuan := Rect2(Vector2(-128, -211), UKURAN)
	draw_set_transform(Vector2(raih * 19.0, 0), sudut + raih * 0.10)
	draw_texture_rect_region(SHEET, tujuan, Rect2(sumber, UKURAN))
