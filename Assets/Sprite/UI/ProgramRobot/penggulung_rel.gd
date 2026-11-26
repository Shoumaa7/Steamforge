extends Control
## Peta rel yang bisa digulir, tanpa tombol terpisah per petak.

signal posisi_berubah(posisi: float)

const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const MARGIN := 18.0
const LEBAR_PETAK := 104.0
const WARNA := {
	"Celah": Color("#e98a79"),
	"Balok": Color("#deb675"),
	"Kepiting": Color("#e7a086"),
	"Terminal Tujuan": Color("#94e7b4"),
}
const REDUP := Color("#8ba7a7")
const AKTIF := Color("#ebd2a4")
const JEJAK := Color("#385458")

var _jenis: Array[String]
var _nama: Array[String]
var _posisi := 0.0
var _tujuan := 0.0
var _animasi: Tween
var _tarik := false
var _tarik_kenop := false
var _geser_kenop := 0.0
var _terkunci := false


func atur_lintasan(jenis: Array[String]) -> void:
	_jenis = jenis.duplicate()
	_nama = jenis.duplicate()
	custom_minimum_size.y = 58
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	queue_redraw()


func atur_sasaran(indeks: int, nama: String, sisa: int) -> void:
	_nama[indeks] = "%s · %d tembakan" % [nama, sisa] if sisa > 0 else "%s · Hancur" % nama
	queue_redraw()


func nama_petak() -> String:
	var i := clampi(roundi(_posisi), 0, _nama.size() - 1)
	return "Petak %02d · %s" % [i + 1, _nama[i]]


func atur_kunci(terkunci: bool) -> void:
	_terkunci = terkunci
	if terkunci:
		_tarikan_selesai()
		_hentikan_gulir()
	mouse_default_cursor_shape = Control.CURSOR_ARROW if terkunci else Control.CURSOR_DRAG
	queue_redraw()


func fokus(indeks: int) -> void:
	_hentikan_gulir()
	_posisi = indeks
	_tujuan = _posisi
	queue_redraw()


func _hentikan_gulir() -> void:
	if _animasi and _animasi.is_valid():
		_animasi.kill()
	_tujuan = _posisi


func _tarikan_selesai() -> void:
	_tarik = false
	_tarik_kenop = false


func _gui_input(event: InputEvent) -> void:
	if _terkunci:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				grab_focus()
				_hentikan_gulir()
				_tarik = true
				_tarik_kenop = event.position.y >= 41.0
				if _tarik_kenop:
					var kenop := _area_kenop()
					_geser_kenop = event.position.x - kenop.get_center().x if kenop.grow(5.0).has_point(event.position) else 0.0
					_geser_ke_titik(event.position.x, true)
			else:
				_tarikan_selesai()
			accept_event()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT,
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var arah := -1.0 if event.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_UP] else 1.0
			_luncur(_tujuan + arah * maxf(event.factor, 1.0) * 1.2)
			accept_event()
	elif event is InputEventMouseMotion and _tarik:
		if _tarik_kenop:
			_geser_ke_titik(event.position.x)
		else:
			_terapkan_drag(_posisi - event.relative.x / LEBAR_PETAK)
		accept_event()
	elif event is InputEventPanGesture:
		var delta := (event as InputEventPanGesture).delta
		var sumbu := delta.x if absf(delta.x) > absf(delta.y) else delta.y
		_luncur(_tujuan + sumbu * 0.42)
		accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_luncur(_tujuan + (-1.0 if event.is_action_pressed("ui_left") else 1.0))
		accept_event()


func _geser_ke_titik(x: float, halus := false) -> void:
	var lebar := _area_kenop().size.x
	var kiri := MARGIN + lebar / 2.0
	var kanan := size.x - MARGIN - lebar / 2.0
	if kanan <= kiri:
		return
	var target := inverse_lerp(kiri, kanan, x - _geser_kenop) * (_jenis.size() - 1)
	if halus:
		_luncur(target)
	else:
		_hentikan_gulir()
		_terapkan_drag(target)


func _terapkan_drag(posisi: float) -> void:
	_terapkan_posisi(posisi)
	_tujuan = _posisi


func _luncur(posisi: float) -> void:
	if _animasi and _animasi.is_valid():
		_animasi.kill()
	_tujuan = clampf(posisi, 0.0, _jenis.size() - 1)
	_animasi = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_animasi.tween_method(_terapkan_posisi, _posisi, _tujuan, 0.24)


func _terapkan_posisi(posisi: float) -> void:
	_posisi = clampf(posisi, 0.0, _jenis.size() - 1)
	posisi_berubah.emit(_posisi)
	queue_redraw()


func _area_kenop() -> Rect2:
	var lebar := maxf(1.0, size.x - 2.0 * MARGIN)
	var lebar_kenop := lebar * minf(1.0, lebar / (_jenis.size() * LEBAR_PETAK))
	var posisi := MARGIN + (_posisi / maxf(1.0, _jenis.size() - 1.0)) * (lebar - lebar_kenop)
	return Rect2(posisi, 47.0, lebar_kenop, 7.0)


func _draw() -> void:
	if _jenis.is_empty() or size.x <= 2.0 * MARGIN:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b1a20"))
	draw_rect(Rect2(Vector2.ZERO, size), JEJAK, false, 1.0)
	draw_line(Vector2(MARGIN, 34), Vector2(size.x - MARGIN, 34), JEJAK, 1.0, true)
	var lebar := size.x - 2.0 * MARGIN
	var sisa := maxf(0.0, _jenis.size() * LEBAR_PETAK - lebar)
	var ofset := sisa * (_posisi / maxf(1.0, _jenis.size() - 1.0))
	var disorot := roundi(_posisi)
	for i in _jenis.size():
		var x := MARGIN + (i + 0.5) * LEBAR_PETAK - ofset
		if x < MARGIN + 13.0 or x > size.x - MARGIN - 13.0:
			continue
		var warna: Color = WARNA.get(_jenis[i], REDUP)
		if i == disorot:
			warna = AKTIF
			draw_rect(Rect2(x - 23, 6, 46, 24), Color("#283d3c"))
		var teks := "%02d" % (i + 1)
		var ukuran := 15 if disorot == i else 14
		var setengah := FONT.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x * 0.5
		draw_string(FONT, Vector2(x - setengah, 24), teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, warna)
		draw_circle(Vector2(x, 34), 3.0 if i == disorot else 2.0, warna, true, -1, true)
	var kenop := _area_kenop()
	draw_rect(Rect2(MARGIN, kenop.position.y, lebar, kenop.size.y), Color("#20353a"))
	draw_rect(kenop, Color("#636250") if _terkunci else Color("#b49a72"))
	draw_line(kenop.position, kenop.position + Vector2(kenop.size.x, 0), AKTIF, 1.0)
