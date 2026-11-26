@tool
extends Area2D
## Tong meriam uap. Pemain yang menyentuh tong akan masuk ke dalamnya (tak terlihat & terkunci),
## tong berayun naik-turun, tekan LOMPAT untuk menembakkan pemain melintasi celah.
## Bila terlalu lama, tong menembak sendiri (batas_waktu). Setelah menembak, tong mengisi ulang sebentar.
##
## Posisi node = permukaan tanah tempat tong berdiri.
## Di editor tampak lintasan tembakan: oranye = sudut paling tegak, biru = paling landai, putih = tengah.
## Jangkauan ~ kecepatan_tembak^2 * sin(2 * sudut) / gravitasi (gravitasi proyek = 2000):
##   2100 px/s -> sudut 45 derajat ~2200 px, sudut 25 atau 65 derajat ~1700 px.

enum Status { SIAP, MEMBIDIK, ISI_ULANG }

const PANJANG_MUNCUNG: float = 90.0   # jarak poros -> moncong (tempat pemain keluar)

@export_group("Arah Tembak")
@export var menghadap_kiri: bool = false
@export_range(-89.0, 0.0, 0.5) var sudut_curam: float = -85.0   # sudut paling tegak (derajat, -90 = lurus ke atas)
@export_range(-89.0, 0.0, 0.5) var sudut_landai: float = -10.0  # sudut paling datar (0 = mendatar)
@export var kecepatan_ayun: float = 80.0                         # derajat per detik

@export_group("Tembakan")
@export var kecepatan_tembak: float = 2100.0   # px/detik
@export var batas_waktu: float = 5.0           # tembak otomatis setelah sekian detik (0 = tidak ada batas)
@export var jeda_ulang: float = 1.0            # lama tong mengisi ulang setelah menembak
@export var tinggi_poros: float = 110.0        # tinggi poros tong dari tanah

var _status: int = Status.SIAP
var _pemain: Node2D = null
var _waktu: float = 0.0
var _waktu_bidik: float = 0.0
var _jeda: float = 0.0
var _sudut: float = -45.0
var _sentak: float = 0.0   # 1 = sentakan penuh setelah menembak, memudar ke 0
var _pesan_tampil: bool = false
var _uap: CPUParticles2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	z_index = 1
	var bentuk := CollisionShape2D.new()
	var lingkaran := CircleShape2D.new()
	lingkaran.radius = 64.0
	bentuk.shape = lingkaran
	bentuk.position = Vector2(0.0, -tinggi_poros)
	add_child(bentuk)
	_sudut = (sudut_curam + sudut_landai) * 0.5
	if Engine.is_editor_hint():
		return
	_uap = _buat_uap()

func _process(delta: float) -> void:
	_waktu += delta
	_sentak = move_toward(_sentak, 0.0, delta * 3.0)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	match _status:
		Status.SIAP:
			_cari_pemain()
		Status.MEMBIDIK:
			_proses_bidik(delta)
		Status.ISI_ULANG:
			_jeda -= delta
			_sudut = lerpf(_sudut, (sudut_curam + sudut_landai) * 0.5, 0.06)
			if _jeda <= 0.0:
				_status = Status.SIAP

# ------------------------------------------------------------------ LOGIKA

func _cari_pemain() -> void:
	for body in get_overlapping_bodies():
		if not body.is_in_group("player") or not body.has_method("masuk_tong"):
			continue
		if body.is_dead or body.is_stunned or body.di_dalam_tong:
			continue
		_tangkap(body)
		return

func _tangkap(body: Node2D) -> void:
	_pemain = body
	_status = Status.MEMBIDIK
	_waktu_bidik = 0.0
	_sudut = minf(sudut_curam, sudut_landai)
	body.masuk_tong(_titik_poros())
	_sentak = 0.6
	AudioManager.play_sfx_at("mechanism_stop", global_position, -2.0, 2200.0, 0.1)
	if not _pesan_tampil:
		_pesan_tampil = true
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("tampilkan_pesan"):
			scene.tampilkan_pesan("Tekan %s untuk menembak" % _nama_tombol_lompat(), 2.6)

func _proses_bidik(delta: float) -> void:
	if not is_instance_valid(_pemain) or _pemain.is_dead:
		_pemain = null
		_mulai_isi_ulang()
		return
	_waktu_bidik += delta
	var batas_bawah := minf(sudut_curam, sudut_landai)
	var batas_atas := maxf(sudut_curam, sudut_landai)
	_sudut = batas_bawah + pingpong(_waktu_bidik * kecepatan_ayun, batas_atas - batas_bawah)
	var tekan := Input.is_action_just_pressed("lompat") and _waktu_bidik > 0.2
	var habis := batas_waktu > 0.0 and _waktu_bidik >= batas_waktu
	if tekan or habis:
		_tembak()

func _tembak() -> void:
	var arah := _arah_tembak()
	var muncung := _titik_muncung()
	if is_instance_valid(_pemain):
		_pemain.tembak_dari_tong(muncung, arah * kecepatan_tembak)
	_pemain = null
	_sentak = 1.0
	_mulai_isi_ulang()
	_uap.global_position = muncung
	_uap.direction = arah
	_uap.restart()
	_uap.emitting = true
	AudioManager.play_sfx_at("steam_cannon", global_position, -2.0, 2600.0)

func _mulai_isi_ulang() -> void:
	_status = Status.ISI_ULANG
	_jeda = jeda_ulang

func _arah_tembak() -> Vector2:
	var arah := Vector2.from_angle(deg_to_rad(_sudut))
	if menghadap_kiri:
		arah.x = -arah.x
	return arah

func _titik_poros() -> Vector2:
	return to_global(Vector2(0.0, -tinggi_poros))

func _titik_muncung() -> Vector2:
	return _titik_poros() + _arah_tembak() * PANJANG_MUNCUNG

func _nama_tombol_lompat() -> String:
	if InputMap.has_action("lompat"):
		for e in InputMap.action_get_events("lompat"):
			var ek := e as InputEventKey
			if ek != null:
				var kode: Key = ek.physical_keycode if ek.physical_keycode != KEY_NONE else ek.keycode
				return OS.get_keycode_string(kode)
	return "LOMPAT"

func _gravitasi() -> float:
	return float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))

# Lintasan pusat badan pemain (koordinat lokal node) untuk sudut tertentu.
func _lintasan(sudut_derajat: float, durasi: float, langkah: int) -> PackedVector2Array:
	var arah := Vector2.from_angle(deg_to_rad(sudut_derajat))
	if menghadap_kiri:
		arah.x = -arah.x
	var awal := Vector2(0.0, -tinggi_poros) + arah * PANJANG_MUNCUNG
	var kecepatan := arah * kecepatan_tembak
	var g := _gravitasi()
	var hasil := PackedVector2Array()
	for i in range(langkah + 1):
		var t := durasi * float(i) / float(langkah)
		hasil.append(awal + kecepatan * t + Vector2(0.0, 0.5 * g * t * t))
	return hasil

# ------------------------------------------------------------------ TAMPILAN

func _buat_uap() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 24
	p.lifetime = 0.8
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.95
	p.local_coords = false
	p.direction = Vector2.RIGHT
	p.spread = 28.0
	p.gravity = Vector2(0.0, -60.0)
	p.initial_velocity_min = 200.0
	p.initial_velocity_max = 520.0
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.4
	p.texture = _tekstur_kabut()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(0.92, 0.96, 1.0, 0.8), Color(1, 1, 1, 0.0)])
	p.color_ramp = g
	p.z_index = 2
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

func _draw() -> void:
	var kuningan := Color(0.82, 0.58, 0.22)
	var logam := Color(0.36, 0.3, 0.27)
	var gelap := Color(0.2, 0.17, 0.15)
	var poros := Vector2(0.0, -tinggi_poros)

	# Alas & kaki penyangga
	draw_rect(Rect2(-84.0, -14.0, 168.0, 14.0), gelap)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-72.0, -14.0), Vector2(72.0, -14.0),
		Vector2(30.0, poros.y + 10.0), Vector2(-30.0, poros.y + 10.0)]), logam)
	draw_rect(Rect2(-6.0, -14.0, 12.0, -(tinggi_poros - 24.0)), logam.lightened(0.15))

	# Cahaya saat membidik
	if _status == Status.MEMBIDIK:
		var denyut := 0.5 + 0.5 * sin(_waktu * 8.0)
		draw_circle(poros, 74.0 + 6.0 * denyut, Color(1.0, 0.8, 0.35, 0.10 + 0.08 * denyut))

	# Tong (digambar menghadap +x, lalu diputar mengikuti sudut)
	var rotasi := deg_to_rad(_sudut)
	var skala := Vector2.ONE
	if menghadap_kiri:
		rotasi = -rotasi
		skala = Vector2(-1.0, 1.0)
	var mundur := _arah_tembak() * (-16.0 * _sentak)
	draw_set_transform(poros + mundur, rotasi, skala)
	draw_rect(Rect2(-52.0, -46.0, 140.0, 92.0), Color(0.5, 0.34, 0.14))
	draw_rect(Rect2(-52.0, -46.0, 140.0, 14.0), Color(0.68, 0.48, 0.2))
	draw_rect(Rect2(-56.0, -50.0, 16.0, 100.0), kuningan)
	draw_rect(Rect2(10.0, -48.0, 12.0, 96.0), kuningan)
	draw_rect(Rect2(68.0, -52.0, 22.0, 104.0), kuningan.lightened(0.12))
	draw_rect(Rect2(84.0, -36.0, 8.0, 72.0), Color(0.05, 0.04, 0.04))
	for y in [-34.0, 34.0]:
		draw_circle(Vector2(-48.0, y), 4.0, gelap)
		draw_circle(Vector2(16.0, y), 4.0, gelap)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Poros
	draw_circle(poros, 26.0, gelap)
	draw_circle(poros, 16.0, kuningan)

	if Engine.is_editor_hint():
		draw_polyline(_lintasan(sudut_curam, 2.6, 40), Color(1.0, 0.6, 0.2, 0.55), 3.0)
		draw_polyline(_lintasan(sudut_landai, 2.6, 40), Color(0.4, 0.8, 1.0, 0.55), 3.0)
		draw_polyline(_lintasan((sudut_curam + sudut_landai) * 0.5, 2.6, 40), Color(1.0, 1.0, 1.0, 0.35), 2.0)
	elif _status == Status.MEMBIDIK:
		# Petunjuk bidik: titik-titik lintasan awal
		var titik := _lintasan(_sudut, 0.9, 9)
		for i in range(1, titik.size()):
			draw_circle(titik[i], maxf(9.0 - float(i), 3.0), Color(1.0, 0.9, 0.55, 0.85 - 0.08 * float(i)))
