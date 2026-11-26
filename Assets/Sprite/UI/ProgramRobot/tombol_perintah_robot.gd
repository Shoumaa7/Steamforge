extends Button
## Pelat perintah khusus Robot Dermaga.

const KONSOL := preload("res://Assets/Scripts/panel_robot_dermaga.gd")
const RINCIAN := ["Satu petak", "Lewati satu petak", "Sasar petak di depan"]
const KULIT := Color("#10282e")
const KULIT_HOVER := Color("#1c3439")
const KULIT_TEKAN := Color("#284447")
const DASAR := Color("#0a171b")

var indeks := 0


func atur(nomor: int) -> void:
	indeks = nomor
	custom_minimum_size = Vector2(116, 48)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var kosong := StyleBoxEmpty.new()
	for tipe in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(tipe, kosong)
	tooltip_text = KONSOL.PERINTAH[indeks] + " · " + RINCIAN[indeks]


func _draw() -> void:
	var mode := get_draw_mode()
	var warna := KONSOL.WARNA[indeks]
	var isi := KULIT
	if disabled:
		warna = warna.lerp(Color("#53686a"), 0.52)
	elif mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED:
		isi = KULIT_TEKAN
	elif mode == DRAW_HOVER:
		isi = KULIT_HOVER
	var w := size.x
	var h := size.y
	var bentuk := PackedVector2Array([Vector2(0, 0), Vector2(w - 11, 0), Vector2(w, 11),
		Vector2(w, h), Vector2(10, h), Vector2(0, h - 10)])
	draw_colored_polygon(bentuk, isi)
	var garis := bentuk.duplicate()
	garis.append(bentuk[0])
	draw_polyline(garis, warna if has_focus() or mode == DRAW_HOVER else warna.darkened(0.50), 1.0, true)
	draw_line(Vector2(1, 1), Vector2(47, 1), warna, 2.0, true)
	draw_rect(Rect2(9, 8, 35, h - 16), DASAR)
	draw_line(Vector2(53, 11), Vector2(53, h - 11), Color("#496165"), 1.0, true)
	var pusat := Vector2(26, h * 0.5)
	match indeks:
		0:
			_garis(pusat, [Vector2(-8, 0), Vector2(10, 0), Vector2(3, -6), Vector2(10, 0), Vector2(3, 6)], warna)
		1:
			_garis(pusat, [Vector2(-10, 7), Vector2(-5, -2), Vector2(0, -7), Vector2(5, -4),
				Vector2(10, 3), Vector2(10, -3), Vector2(10, 3), Vector2(4, 3)], warna)
		2:
			draw_arc(pusat, 8.0, 0.0, TAU, 22, warna, 1.6, true)
			for arah in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(pusat + arah * 7, pusat + arah * 12, warna, 1.6, true)
			draw_circle(pusat, 2.0, warna, true, -1, true)
	draw_string(KONSOL.FONT, Vector2(63, h * 0.5 - 1), KONSOL.PERINTAH[indeks],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 19, warna)
	draw_string(KONSOL.FONT, Vector2(63, h * 0.5 + 14), RINCIAN[indeks],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#8baaaa"))


func _garis(pusat: Vector2, titik: PackedVector2Array, warna: Color) -> void:
	var garis := PackedVector2Array()
	for p in titik:
		garis.append(pusat + p)
	draw_polyline(garis, warna, 2.0, true)
