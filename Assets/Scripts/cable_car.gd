@tool
extends Area2D
## Kereta gantung uap. Troli bermesin uap tergantung di kabel baja antara dua menara.
## Pemain yang menyentuh troli akan berpegangan dan dibawa otomatis ke menara seberang
## (tekan LOMPAT di tengah jalan untuk melompat turun). Setelah itu troli kembali sendiri ke awal.
##
## Posisi node = permukaan tanah di kaki MENARA AWAL.
## `selisih` = posisi kaki menara akhir relatif terhadap node (y = beda tinggi tanah).
## Pemain tak bisa terluka selama bergantung. Node jangan diberi rotasi/skala.

enum Status { SIAP, MELUNCUR, KEMBALI }

const GANTUNG: float = 178.0          # jarak titik pegang troli -> pusat badan pemain
const JARI_JARI_TANGKAP: float = 100.0

@export var selisih: Vector2 = Vector2(3000.0, 0.0)
@export var tinggi_kabel: float = 320.0       # tinggi kabel dari tanah di kedua menara
@export var kendur: float = 40.0              # kabel melengkung ke bawah di tengah (px)
@export var kecepatan: float = 760.0          # px/detik
@export var percepatan: float = 1000.0
@export var boleh_turun_sendiri: bool = true  # tekan lompat untuk melompat turun di tengah jalan

var _status: int = Status.SIAP
var _t: float = 0.0              # posisi troli di kabel: 0 = menara awal, 1 = menara akhir
var _laju: float = 0.0
var _pemain: Node2D = null
var _waktu: float = 0.0
var _waktu_naik: float = 0.0
var _pesan_tampil: bool = false
var _bentuk: CollisionShape2D
var _uap: CPUParticles2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	_bentuk = CollisionShape2D.new()
	var lingkaran := CircleShape2D.new()
	lingkaran.radius = JARI_JARI_TANGKAP
	_bentuk.shape = lingkaran
	_bentuk.position = _titik_kabel(0.0)
	add_child(_bentuk)
	if Engine.is_editor_hint():
		return
	_uap = _buat_uap()

func _process(delta: float) -> void:
	_waktu += delta
	if not Engine.is_editor_hint() and _uap != null:
		_uap.position = _titik_kabel(_t)
		_uap.emitting = (_status == Status.MELUNCUR)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	match _status:
		Status.SIAP:
			_cari_pemain()
		Status.MELUNCUR:
			_proses_luncur(delta)
		Status.KEMBALI:
			_t = maxf(_t - 1.25 * kecepatan * delta / _panjang(), 0.0)
			if _t <= 0.0:
				_status = Status.SIAP
	_bentuk.position = _titik_kabel(_t)

# ------------------------------------------------------------------ LOGIKA

func _panjang() -> float:
	return maxf(selisih.length(), 1.0)

func _arah_h() -> float:
	return -1.0 if selisih.x < 0.0 else 1.0

# Titik di kabel (koordinat lokal) untuk posisi t (0..1), termasuk lengkung kendur.
func _titik_kabel(t: float) -> Vector2:
	var awal := Vector2(0.0, -tinggi_kabel)
	var akhir := selisih + Vector2(0.0, -tinggi_kabel)
	return awal.lerp(akhir, t) + Vector2(0.0, kendur * 4.0 * t * (1.0 - t))

func _cari_pemain() -> void:
	for body in get_overlapping_bodies():
		if not body.is_in_group("player") or not body.has_method("gantung_pada"):
			continue
		if body.is_dead or body.is_stunned or body.di_dalam_tong or body.tergantung:
			continue
		_tangkap(body)
		return

func _tangkap(body: Node2D) -> void:
	_pemain = body
	_status = Status.MELUNCUR
	_laju = 0.0
	_waktu_naik = 0.0
	body.gantung_pada(to_global(_titik_kabel(_t)) + Vector2(0.0, GANTUNG), _arah_h() > 0.0)
	AudioManager.play_sfx_at("mechanism_stop", global_position + _titik_kabel(_t), -2.0, 2400.0, 0.1)
	if boleh_turun_sendiri and not _pesan_tampil:
		_pesan_tampil = true
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("tampilkan_pesan"):
			scene.tampilkan_pesan("Tekan %s untuk melompat turun" % _nama_tombol_lompat(), 2.6)

func _proses_luncur(delta: float) -> void:
	if not is_instance_valid(_pemain) or _pemain.is_dead or not _pemain.tergantung:
		_pemain = null
		_status = Status.KEMBALI
		return
	_waktu_naik += delta
	# Melambat halus saat mendekati menara akhir
	var sisa := (1.0 - _t) * _panjang()
	var target := kecepatan * clampf(sisa / 350.0, 0.3, 1.0)
	_laju = move_toward(_laju, target, percepatan * delta)
	_t = minf(_t + _laju * delta / _panjang(), 1.0)
	_pemain.geser_gantung(to_global(_titik_kabel(_t)) + Vector2(0.0, GANTUNG))
	if boleh_turun_sendiri and _waktu_naik > 0.4 and Input.is_action_just_pressed("lompat"):
		_lepas(Vector2(_arah_h() * _laju * 0.7, -650.0))
	elif _t >= 1.0:
		_lepas(Vector2(_arah_h() * 260.0, 0.0))

func _lepas(kecepatan_lepas: Vector2) -> void:
	if is_instance_valid(_pemain):
		_pemain.tembak_dari_tong(to_global(_titik_kabel(_t)) + Vector2(0.0, GANTUNG), kecepatan_lepas)
		AudioManager.play_sfx_at("steam_cannon", global_position + _titik_kabel(_t), -8.0, 2400.0)
	_pemain = null
	_status = Status.KEMBALI

func _nama_tombol_lompat() -> String:
	if InputMap.has_action("lompat"):
		for e in InputMap.action_get_events("lompat"):
			var ek := e as InputEventKey
			if ek != null:
				var kode: Key = ek.physical_keycode if ek.physical_keycode != KEY_NONE else ek.keycode
				return OS.get_keycode_string(kode)
	return "LOMPAT"

# ------------------------------------------------------------------ TAMPILAN

func _buat_uap() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 12
	p.lifetime = 0.7
	p.emitting = false
	p.local_coords = false
	p.direction = Vector2(-_arah_h(), -0.4).normalized()
	p.spread = 22.0
	p.gravity = Vector2(0.0, -40.0)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 160.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	p.texture = _tekstur_kabut()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(0.92, 0.96, 1.0, 0.6), Color(1, 1, 1, 0.0)])
	p.color_ramp = g
	p.z_index = 1
	add_child(p)
	return p

func _tekstur_kabut() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t

func _gambar_menara(kaki: Vector2) -> void:
	var tinggi := tinggi_kabel + 70.0
	var logam := Color(0.36, 0.3, 0.27)
	var gelap := Color(0.2, 0.17, 0.15)
	var kuningan := Color(0.82, 0.58, 0.22)
	var lebar_bawah := 44.0
	var lebar_atas := 16.0
	var n := 5
	# Kaki menara
	draw_line(kaki + Vector2(-lebar_bawah, 0.0), kaki + Vector2(-lebar_atas, -tinggi), logam, 8.0)
	draw_line(kaki + Vector2(lebar_bawah, 0.0), kaki + Vector2(lebar_atas, -tinggi), logam, 8.0)
	# Rangka silang
	for i in n:
		var y0 := -tinggi * float(i) / float(n)
		var y1 := -tinggi * float(i + 1) / float(n)
		var x0 := lerpf(lebar_bawah, lebar_atas, float(i) / float(n))
		var x1 := lerpf(lebar_bawah, lebar_atas, float(i + 1) / float(n))
		draw_line(kaki + Vector2(-x0, y0), kaki + Vector2(x1, y1), logam.darkened(0.15), 4.0)
		draw_line(kaki + Vector2(x0, y0), kaki + Vector2(-x1, y1), logam.darkened(0.15), 4.0)
		draw_line(kaki + Vector2(-x1, y1), kaki + Vector2(x1, y1), logam, 5.0)
	# Alas, kepala menara, dan penggantung kabel
	draw_rect(Rect2(kaki.x - 64.0, kaki.y - 12.0, 128.0, 12.0), gelap)
	draw_rect(Rect2(kaki.x - 36.0, kaki.y - tinggi - 14.0, 72.0, 18.0), kuningan)
	draw_line(kaki + Vector2(0.0, -tinggi), kaki + Vector2(0.0, -tinggi_kabel), logam, 6.0)
	draw_circle(kaki + Vector2(0.0, -tinggi_kabel), 18.0, gelap)
	draw_circle(kaki + Vector2(0.0, -tinggi_kabel), 9.0, kuningan)

func _draw() -> void:
	var logam := Color(0.36, 0.3, 0.27)
	var gelap := Color(0.2, 0.17, 0.15)
	var kuningan := Color(0.82, 0.58, 0.22)

	_gambar_menara(Vector2.ZERO)
	_gambar_menara(selisih)

	# Kabel baja
	var titik := PackedVector2Array()
	for i in range(41):
		titik.append(_titik_kabel(float(i) / 40.0))
	draw_polyline(titik, Color(0.22, 0.2, 0.19), 5.0)
	draw_polyline(titik, Color(0.62, 0.58, 0.52, 0.6), 1.5)

	# Troli
	var p := _titik_kabel(_t)
	draw_rect(Rect2(p + Vector2(-30.0, -14.0), Vector2(60.0, 28.0)), kuningan)
	draw_rect(Rect2(p + Vector2(-30.0, -14.0), Vector2(60.0, 6.0)), kuningan.lightened(0.25))
	draw_circle(p + Vector2(-18.0, -16.0), 9.0, gelap)
	draw_circle(p + Vector2(18.0, -16.0), 9.0, gelap)
	draw_line(p + Vector2(0.0, 14.0), p + Vector2(0.0, 64.0), logam, 7.0)
	draw_rect(Rect2(p + Vector2(-34.0, 60.0), Vector2(68.0, 10.0)), kuningan)

	# Lingkaran petunjuk: troli siap dipegang
	if _status == Status.SIAP and not Engine.is_editor_hint():
		var denyut := 0.5 + 0.5 * sin(_waktu * 4.0)
		draw_arc(p + Vector2(0.0, 40.0), 64.0 + 6.0 * denyut, 0.0, TAU, 40, Color(1.0, 0.85, 0.4, 0.35 + 0.25 * denyut), 3.0)

	if Engine.is_editor_hint():
		draw_arc(p, JARI_JARI_TANGKAP, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.25), 2.0)
