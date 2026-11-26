extends Node2D
## Dasar semua scene prototipe rintangan 4 pilar berpikir komputasional.
## Menyediakan: lantai/tembok dari kode, pesan HUD, checkpoint, respawn saat jatuh,
## ulang scene (tombol R) dan aksi input "interaksi" (tombol F, dibuat saat runtime).
## Scene turunan cukup meng-override `_bangun()` dan (opsional) `_proses_prototipe()`.

const LANTAI_Y := 400.0                      # permukaan tanah utama (px)
const BATAS_JATUH := 1400.0
const PUSAT_BADAN := Vector2(216.0, 297.0)   # sama dengan Player.PUSAT_BADAN
const KAKI_DARI_ORIGIN := 418.0              # origin Player -> telapak kaki
const FONT_PATH := "res://Assets/Font/CakraFetch/ChakraPetch-SemiBold.ttf"
const KUNINGAN := Color(0.82, 0.58, 0.22)
const BESI := Color(0.16, 0.14, 0.14)
const KONTROL_DASAR := "A/D gerak  |  Spasi/W lompat  |  F interaksi  |  R ulang scene"

var judul: String = "Prototipe"
var pemain: CharacterBody2D

var _font: Font
var _label_info: Label
var _label_pesan: Label
var _label_aksi: Label
var _tween_pesan: Tween
var _respawn_x: float = 0.0
var _waktu_mati: float = 0.0
var _status: String = ""

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.06, 0.07, 0.09))
	_pasang_input()
	_font = load(FONT_PATH) as Font
	pemain = get_node("Player") as CharacterBody2D
	_respawn_x = pemain.global_position.x + PUSAT_BADAN.x
	_buat_hud()
	_bangun()
	atur_status(_status)
	# Pemain digambar paling akhir supaya tidak tertutup lantai/objek.
	move_child(pemain, get_child_count() - 1)
	var kamera := pemain.get_node_or_null("Camera2D") as Camera2D
	if kamera:
		kamera.reset_smoothing()

## Override di scene turunan: bangun lantai, rintangan, dsb.
func _bangun() -> void:
	pass

## Override di scene turunan: dipanggil tiap physics frame (pemain masih hidup).
func _proses_prototipe(_delta: float) -> void:
	pass

func _physics_process(delta: float) -> void:
	if pemain.is_dead:
		_waktu_mati += delta
		if _waktu_mati > 1.8:
			get_tree().reload_current_scene()
		return
	if pemain.global_position.y > BATAS_JATUH:
		_ke_respawn()
		tampilkan_pesan("Jatuh! Kembali ke checkpoint.")
	_proses_prototipe(delta)

func _unhandled_input(event: InputEvent) -> void:
	var tombol := event as InputEventKey
	if tombol and tombol.pressed and not tombol.echo and tombol.physical_keycode == KEY_R:
		get_tree().reload_current_scene()

func _pasang_input() -> void:
	if InputMap.has_action("interaksi"):
		return
	InputMap.add_action("interaksi")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F
	InputMap.action_add_event("interaksi", ev)

# ------------------------------------------------------------ POSISI PEMAIN

func pusat_pemain() -> Vector2:
	return pemain.global_position + PUSAT_BADAN

func kaki_pemain_y() -> float:
	return pemain.global_position.y + KAKI_DARI_ORIGIN

func titik_player(x_pusat: float, y_kaki: float = LANTAI_Y) -> Vector2:
	return Vector2(x_pusat - PUSAT_BADAN.x, y_kaki - KAKI_DARI_ORIGIN - 4.0)

func _ke_respawn() -> void:
	pemain.pindah_ke(titik_player(_respawn_x))
	var kamera := pemain.get_node_or_null("Camera2D") as Camera2D
	if kamera:
		kamera.reset_smoothing()

# ------------------------------------------------------------ PEMBANGUN DUNIA

## Blok padat (StaticBody2D) dengan tampilan kotak. Anak pertama = CollisionShape2D.
func buat_blok(kiri: float, kanan: float, atas: float, bawah: float, warna: Color = BESI) -> StaticBody2D:
	var ukuran := Vector2(kanan - kiri, bawah - atas)
	var badan := StaticBody2D.new()
	badan.position = Vector2((kiri + kanan) / 2.0, (atas + bawah) / 2.0)
	var bentuk := CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = ukuran
	bentuk.shape = kotak
	badan.add_child(bentuk)
	var isi := ColorRect.new()
	isi.size = ukuran
	isi.position = -ukuran / 2.0
	isi.color = warna
	isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badan.add_child(isi)
	var tepi := ColorRect.new()
	tepi.size = Vector2(ukuran.x, minf(8.0, ukuran.y))
	tepi.position = Vector2(-ukuran.x / 2.0, -ukuran.y / 2.0)
	tepi.color = KUNINGAN
	tepi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badan.add_child(tepi)
	add_child(badan)
	return badan

func buat_lantai(kiri: float, kanan: float) -> StaticBody2D:
	return buat_blok(kiri, kanan, LANTAI_Y, LANTAI_Y + 700.0)

## Kotak hiasan tanpa tabrakan.
func buat_kotak(kiri: float, kanan: float, atas: float, bawah: float, warna: Color) -> ColorRect:
	var k := ColorRect.new()
	k.position = Vector2(kiri, atas)
	k.size = Vector2(kanan - kiri, bawah - atas)
	k.color = warna
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(k)
	return k

## Teks di dunia. `pos` = titik tengah-atas teks.
func buat_teks(teks: String, pos: Vector2, ukuran: int = 32, warna: Color = Color(1.0, 0.82, 0.4), lebar: float = 900.0) -> Label:
	var l := Label.new()
	l.text = teks
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(lebar, ukuran * 1.6)
	l.position = pos - Vector2(lebar / 2.0, 0.0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.08))
	l.add_theme_constant_override("outline_size", 8)
	if _font:
		l.add_theme_font_override("font", _font)
	add_child(l)
	return l

## Area pemicu (hanya mendeteksi pemain).
func buat_area(pos: Vector2, ukuran: Vector2, saat_masuk: Callable) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 1
	a.monitorable = false
	a.position = pos
	var bentuk := CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = ukuran
	bentuk.shape = kotak
	a.add_child(bentuk)
	a.body_entered.connect(func(body: Node2D) -> void:
		if body == pemain:
			saat_masuk.call())
	add_child(a)
	return a

## Checkpoint di permukaan tanah: respawn setelah jatuh/mati mulai dari sini.
func buat_checkpoint(x_pusat: float) -> void:
	buat_kotak(x_pusat - 5.0, x_pusat + 5.0, LANTAI_Y - 150.0, LANTAI_Y, KUNINGAN.darkened(0.2))
	buat_kotak(x_pusat + 5.0, x_pusat + 55.0, LANTAI_Y - 150.0, LANTAI_Y - 110.0, Color(0.3, 0.9, 0.6))
	buat_area(Vector2(x_pusat, LANTAI_Y - 300.0), Vector2(80.0, 700.0), func() -> void:
		if x_pusat > _respawn_x:
			_respawn_x = x_pusat
			tampilkan_pesan("Checkpoint!", 1.4))

# ------------------------------------------------------------ HUD

func _buat_hud() -> void:
	var lapisan := CanvasLayer.new()
	lapisan.layer = 8
	add_child(lapisan)
	_label_info = _label_hud(lapisan, 8.0, 100.0, 22, Color(0.85, 0.92, 1.0))
	_label_pesan = _label_hud(lapisan, 112.0, 160.0, 30, Color(1.0, 0.82, 0.4))
	_label_pesan.modulate.a = 0.0
	_label_aksi = _label_hud(lapisan, 170.0, 216.0, 26, Color(0.5, 1.0, 0.8))

func _label_hud(lapisan: CanvasLayer, atas: float, bawah: float, ukuran: int, warna: Color) -> Label:
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = atas
	l.offset_bottom = bawah
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.08))
	l.add_theme_constant_override("outline_size", 8)
	if _font:
		l.add_theme_font_override("font", _font)
	lapisan.add_child(l)
	return l

func atur_status(teks: String) -> void:
	_status = teks
	if _label_info:
		_label_info.text = "%s\n%s\n%s" % [judul, teks, KONTROL_DASAR]

func atur_aksi(teks: String) -> void:
	if _label_aksi:
		_label_aksi.text = teks

func tampilkan_pesan(teks: String, durasi: float = 2.2) -> void:
	if _label_pesan == null:
		return
	_label_pesan.text = teks
	if _tween_pesan and _tween_pesan.is_valid():
		_tween_pesan.kill()
	_tween_pesan = create_tween()
	_tween_pesan.tween_property(_label_pesan, "modulate:a", 1.0, 0.2)
	_tween_pesan.tween_interval(durasi)
	_tween_pesan.tween_property(_label_pesan, "modulate:a", 0.0, 0.5)
