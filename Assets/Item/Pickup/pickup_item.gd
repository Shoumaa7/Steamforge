@tool
extends Area2D

const TEKSTUR := {
	"pemulih_hp": preload("tabung-pemulih.png"),
	"bebas_cooldown": preload("regulator-tempo.png"),
	"serpihan_kepiting": preload("serpihan-kepiting.png"),
	"tombak": preload("res://Assets/Sprite/UI/IkonSenjata/ikon-tombak-rongsok.png"),
	"capit": preload("res://Assets/Sprite/UI/IkonSenjata/ikon-capit-hologram.png"),
}
const UKURAN := 96.0
const JARAK_AMAN_BUANG := 112.0
const DURASI_LUNCUR := 0.36
const DURASI_PIJAR := 0.16
const BIRU_KLAIM := Color("#58e7ff")
const PUTIH_PIJAR := Color("#d7faff")

@export_enum("pemulih_hp", "bebas_cooldown", "serpihan_kepiting", "tombak", "capit")
var item: String = "pemulih_hp":
	set(nilai):
		item = nilai
		if is_node_ready():
			_perbarui_gambar()
@export_range(1, 999) var jumlah: int = 1

var _waktu := 0.0
var _sumber_buang: Node2D
var _origin_buang := Vector2.ZERO
var _sedang_klaim := false
var _pemain_klaim: Node2D
var _waktu_klaim := 0.0
var _asal_klaim := Vector2.ZERO
var _tujuan_klaim := Vector2.ZERO
var _skala_klaim := Vector2.ONE
var _tinggi_luncur := 0.0

@onready var _gambar: Sprite2D = $Sprite2D


static func jatuhkan(induk: Node2D, id: StringName, titik: Vector2, sumber: Node2D = null) -> void:
	var scene: PackedScene = load("res://Assets/Item/Pickup/pickup_item.tscn")
	var pickup := scene.instantiate()
	pickup.item = String(id)
	pickup.position = induk.to_local(titik)
	if sumber != null:
		pickup._sumber_buang = sumber
		pickup._origin_buang = sumber.global_position
	induk.add_child.call_deferred(pickup)


func _ready() -> void:
	_perbarui_gambar()
	if not Engine.is_editor_hint():
		_waktu = randf() * TAU


func _perbarui_gambar() -> void:
	_gambar.texture = TEKSTUR.get(item)
	if _gambar.texture:
		var ukuran_tekstur := _gambar.texture.get_size()
		_gambar.scale = Vector2.ONE * UKURAN / maxf(ukuran_tekstur.x, ukuran_tekstur.y)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _sedang_klaim:
		_proses_klaim(delta)
		return
	_waktu += delta
	_gambar.position.y = sin(_waktu * 3.6) * 10.0


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if is_instance_valid(_sumber_buang) \
			and _sumber_buang.global_position.distance_squared_to(_origin_buang) >= JARAK_AMAN_BUANG * JARAK_AMAN_BUANG:
		_sumber_buang = null
	for badan in get_overlapping_bodies():
		if badan == _sumber_buang or not badan.is_in_group("player") or badan.is_dead:
			continue
		if GameState.tambah_item(StringName(item), jumlah):
			_mulai_klaim(badan)
		return


func _mulai_klaim(pemain: Node2D) -> void:
	set_physics_process(false)
	set_deferred("monitoring", false)
	_sedang_klaim = true
	_pemain_klaim = pemain
	_asal_klaim = _gambar.global_position
	_tujuan_klaim = pemain.posisi_klaim_item()
	_skala_klaim = _gambar.scale
	_tinggi_luncur = clampf(_asal_klaim.distance_to(_tujuan_klaim) * 0.38, 24.0, 54.0)
	AudioManager.play_sfx("success", -12.0)


func _proses_klaim(delta: float) -> void:
	_waktu_klaim += delta
	if not is_instance_valid(_pemain_klaim) or _pemain_klaim.is_dead \
			or _pemain_klaim.di_dalam_tong or _waktu_klaim >= DURASI_LUNCUR + DURASI_PIJAR:
		queue_free()
		return

	# Baca ulang pose dan arah hadap, termasuk selama pijar di sarung tangan.
	_tujuan_klaim = _pemain_klaim.posisi_klaim_item()
	if _waktu_klaim < DURASI_LUNCUR:
		var fase := _fase_luncur()
		_gambar.global_position = _posisi_luncur(fase)
		_gambar.scale = _skala_klaim * lerpf(1.0, 0.06, smoothstep(0.08, 1.0, fase))
		_gambar.modulate = Color.WHITE.lerp(BIRU_KLAIM, smoothstep(0.35, 1.0, fase))
	else:
		_gambar.global_position = _tujuan_klaim
		_gambar.hide()
	queue_redraw()


func _fase_luncur() -> float:
	return ease(clampf(_waktu_klaim / DURASI_LUNCUR, 0.0, 1.0), 0.7)


func _posisi_luncur(fase: float) -> Vector2:
	var lengkung := 4.0 * fase * (1.0 - fase) * _tinggi_luncur
	return _asal_klaim.lerp(_tujuan_klaim, fase) - Vector2(0.0, lengkung)


func _draw() -> void:
	if _waktu_klaim <= 0.0 or is_queued_for_deletion():
		return
	if _waktu_klaim < DURASI_LUNCUR:
		_gambar_jejak()
	else:
		_gambar_pijar()


func _gambar_jejak() -> void:
	const SEGMEN := 6
	var akhir := _fase_luncur()
	var awal := maxf(0.0, akhir - 0.28)
	var titik := to_local(_posisi_luncur(awal))
	for i in range(1, SEGMEN + 1):
		var bobot := float(i) / SEGMEN
		var ujung := to_local(_posisi_luncur(lerpf(awal, akhir, bobot)))
		draw_line(titik, ujung, Color(BIRU_KLAIM, bobot * 0.32), 9.0 * bobot, true)
		draw_line(titik, ujung, Color(BIRU_KLAIM, bobot * 0.85), 3.0 * bobot, true)
		titik = ujung


func _gambar_pijar() -> void:
	var pusat := to_local(_tujuan_klaim)
	var fase := clampf((_waktu_klaim - DURASI_LUNCUR) / DURASI_PIJAR, 0.0, 1.0)
	var terang := 1.0 - fase
	var radius := lerpf(7.0, 22.0, fase)
	draw_circle(pusat, 10.0 * terang, Color(PUTIH_PIJAR, terang * 0.76), true, -1.0, true)
	draw_arc(pusat, radius, 0.0, TAU, 24, Color(BIRU_KLAIM, terang), 1.8, true)
	for i in 5:
		var arah := Vector2.from_angle(TAU * i / 5.0 + 0.35)
		var awal := pusat + arah * (radius + 3.0)
		draw_line(awal, awal + arah * (8.0 * terang), Color(BIRU_KLAIM, terang), 2.0, true)
