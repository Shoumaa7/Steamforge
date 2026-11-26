extends Node2D

const PEMAIN := preload("res://Assets/Scripts/player.gd")
const GERBANG := preload("res://Assets/Scripts/gerbang_berkunci.gd")
const HUD := preload("res://Assets/Sprite/UI/HUDKontrol/hud_kontrol.gd")
const SHADER_PARALAKS := preload("res://Assets/Scenes/Level/area_bk_paralaks.gdshader")
const TEKSTUR_PARALAKS := {
	"langitAtas": [
		preload("res://Assets/Sprite/Background/Area1/Siang/Paralaks/00-Langit-Atas.png"),
		preload("res://Assets/Sprite/Background/Area1/Sore/parallax/00-Langit-Atas.png"),
	],
	"langit": [
		preload("res://Assets/Sprite/Background/Area1/Siang/Paralaks/01-Langit.png"),
		preload("res://Assets/Sprite/Background/Area1/Sore/parallax/01-Langit.png"),
	],
	"horizon": [
		preload("res://Assets/Sprite/Background/Area1/Siang/Paralaks/02-Horizon-dan-laut.png"),
		preload("res://Assets/Sprite/Background/Area1/Sore/parallax/02-Horizon-dan-laut.png"),
	],
	"mesin": [
		preload("res://Assets/Sprite/Background/Area1/Siang/Paralaks/03-Mesin-dan-pabrik.png"),
		preload("res://Assets/Sprite/Background/Area1/Sore/parallax/03-Mesin-dan-pabrik.png"),
	],
	"dermaga": [
		preload("res://Assets/Sprite/Background/Area1/Siang/Paralaks/04-Dermaga-dan-ombak.png"),
		preload("res://Assets/Sprite/Background/Area1/Sore/parallax/04-Dermaga-dan-ombak.png"),
	],
}

const DURASI_SUASANA := 1.25
const SUASANA := [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1)]
const UKURAN_RUANG_ABSTRAKSI := Vector2(3400, 1580)
const JARAK_BAUR_KAMERA := 480.0

@export_group("Kamera Abstraksi")
## Batas aktif kamera dalam koordinat lokal AreaBK.
@export var zona_kamera_abstraksi := Rect2(16640, -2000, 4050, 2290)
## Bidang yang harus terlihat seluruhnya saat kamera menyorot rak.
@export var bingkai_kamera_abstraksi := Rect2(16900, -1770, 3440, 1960)
@export_range(0.1, 2.0, 0.05, "suffix:s") var durasi_fokus_abstraksi := 0.7

@onready var _pemain := get_tree().get_first_node_in_group(&"player") as PEMAIN
@onready var _kamera_intro := get_node_or_null("KameraIntro") as Camera2D
@onready var _fokus_steamcrab := get_node_or_null("FokusSteamcrab") as Marker2D
@onready var _fokus_abstraksi := get_node_or_null("FokusAbstraksi") as Marker2D
@onready var _panel_abstraksi := get_node_or_null("TantanganAbstraksi/Panel") as Node2D
@onready var _lapisan_suasana := get_node_or_null("Latar/Suasana") as ColorRect
@onready var _latar_paralaks := get_node_or_null("bg") as Node2D
@onready var _gerbang_dekomposisi := get_node_or_null("GerbangDekomposisi") as GERBANG
@onready var _gerbang_abstraksi := get_node_or_null("GerbangAbstraksi") as GERBANG
@onready var _finish_ui := get_node_or_null("FinishUI") as CanvasLayer
@onready var _ulangi := get_node_or_null("FinishUI/Center/Panel/Margin/Column/Ulangi") as Button

var _kamera: Camera2D
var _posisi_kamera_awal := Vector2.ZERO
var _zoom_awal := 1.0
var _batas_bawah_awal := 800
var _drag_horizontal_awal := false
var _drag_vertikal_awal := false
var _kamera_menyorot_abstraksi := false
var _waktu_fokus_abstraksi := INF
var _pusat_sebelum_fokus := Vector2.ZERO
var _zoom_sebelum_fokus := Vector2.ONE
var _posisi_masuk := Vector2.ZERO
var _latar: ShaderMaterial
var _material_paralaks: Array[ShaderMaterial] = []
var _gerbang: Array[GERBANG] = []
var _hud: HUD
var _slot_hud: Control

var _bagian := 0
var _bagian_terjauh := 0
var _intro_dimulai := false
var _selesai := false
var _suasana := 0
var _baur_suasana: Tween
var _bobot_suasana := Vector4(1, 0, 0, 0)


func _ready() -> void:
	if _pemain == null:
		set_process(false)
		set_physics_process(false)
		push_warning("Area BK memerlukan satu node dari scene Player.")
		return

	_kamera = _pemain.get_node_or_null("Camera2D") as Camera2D
	_hud = _pemain.get_node_or_null("CanvasLayer/HUDKontrol") as HUD
	_slot_hud = _pemain.get_node_or_null("CanvasLayer/HUDKontrol/Serangan") as Control
	if _kamera:
		_posisi_kamera_awal = _kamera.position
		_zoom_awal = _kamera.zoom.x
		_batas_bawah_awal = _kamera.limit_bottom
		_drag_horizontal_awal = _kamera.drag_horizontal_enabled
		_drag_vertikal_awal = _kamera.drag_vertical_enabled
	if _lapisan_suasana:
		_latar = _lapisan_suasana.material as ShaderMaterial

	AudioManager.play_musik("level")
	AudioManager.play_ambience("harbor", -14.0)
	if _ulangi:
		AudioManager.pasang_tombol(_ulangi)
	_gerbang = _daftar_gerbang_pilar()
	if not _gerbang.is_empty():
		GameState.item_berubah.connect(_buka_gerbang)
		_buka_gerbang()
	if GameState.punya_checkpoint(scene_file_path):
		_pemain.pindah_ke(GameState.posisi_respawn)
		_intro_dimulai = true
	_posisi_masuk = _pemain.global_position
	_bagian = _bagian_pada(_kaki().x)
	_bagian_terjauh = _bagian
	if _slot_hud:
		_slot_hud.visible = _bagian != 1
	_siapkan_paralaks()
	_suasana = _suasana_pada(_kaki().x)
	_atur_suasana(SUASANA[_suasana])
	if _kamera:
		_kamera.force_update_scroll()
	_perbarui_latar()
	set_process(_latar != null or _fokus_abstraksi != null or _panel_abstraksi != null)


func _daftar_gerbang_pilar() -> Array[GERBANG]:
	var daftar: Array[GERBANG] = []
	for nama in ["Dekomposisi", "Abstraksi", "PengenalanPola", "Algoritma"]:
		var gerbang := get_node_or_null("Gerbang/" + nama) as GERBANG
		if gerbang == null:
			return []
		daftar.append(gerbang)
	return daftar


func _physics_process(_delta: float) -> void:
	if _selesai or _pemain.is_dead:
		return
	var kaki := _kaki()
	var bagian_baru := _bagian_pada(kaki.x)
	if bagian_baru != _bagian:
		_bagian = bagian_baru
		if _slot_hud:
			_slot_hud.visible = _bagian != 1 and not _kamera_menyorot_abstraksi
	var suasana_baru := _suasana_pada(kaki.x)
	if suasana_baru != _suasana:
		_suasana = suasana_baru
		if _baur_suasana:
			_baur_suasana.kill()
		_baur_suasana = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_baur_suasana.tween_method(_atur_suasana, _bobot_suasana, SUASANA[_suasana], DURASI_SUASANA)
	if _bagian > _bagian_terjauh:
		_bagian_terjauh = _bagian
		var gerbang := _gerbang[_bagian - 1]
		GameState.simpan_checkpoint(scene_file_path, str(gerbang.name), Vector2(gerbang.position.x + 225.0, 0.0))
	if kaki.y > 950.0:
		if _pemain.game_over_ui:
			_pemain.set_player_hp(0)
			_pemain.die()
		else:
			_pemain.pindah_ke(_posisi_masuk)


func _process(delta: float) -> void:
	if _kamera and _kamera.is_current():
		if _fokus_abstraksi and not _gerbang.is_empty():
			_bingkai_abstraksi()
		elif _panel_abstraksi:
			_perbarui_fokus_abstraksi(delta)
	_perbarui_latar()


func _kaki() -> Vector2:
	return _pemain.global_position + GameState.OFFSET_PEMAIN


func _bagian_pada(x: float) -> int:
	var bagian := 0
	for i in range(_gerbang.size() - 1):
		if x <= _gerbang[i].global_position.x:
			break
		bagian += 1
	return bagian


func _buka_gerbang() -> void:
	for gerbang in _gerbang:
		if GameState.jumlah_bahan_inventori(gerbang.id_kunci) > 0:
			gerbang.buka()


func _bingkai_abstraksi() -> void:
	var x := _kaki().x
	var jarak := minf(x - _gerbang[0].global_position.x, _gerbang[1].global_position.x - x)
	var baur := smoothstep(0.0, JARAK_BAUR_KAMERA, jarak)
	var layar := get_viewport_rect().size
	var zoom_ruang := minf(_zoom_awal, minf(layar.x / UKURAN_RUANG_ABSTRAKSI.x, layar.y / UKURAN_RUANG_ABSTRAKSI.y))
	_kamera.zoom = Vector2.ONE * lerpf(_zoom_awal, zoom_ruang, baur)
	_kamera.position = _posisi_kamera_awal.lerp(_pemain.to_local(_fokus_abstraksi.global_position), baur)
	_kamera.force_update_scroll()


func _perbarui_fokus_abstraksi(delta: float) -> void:
	var pusat_pemain := _pemain.global_position + PEMAIN.PUSAT_BADAN
	var dalam_zona := bingkai_kamera_abstraksi.has_area() and zona_kamera_abstraksi.has_point(to_local(pusat_pemain))
	if dalam_zona != _kamera_menyorot_abstraksi:
		_kamera_menyorot_abstraksi = dalam_zona
		_waktu_fokus_abstraksi = 0.0
		_pusat_sebelum_fokus = _kamera.get_screen_center_position()
		_zoom_sebelum_fokus = _kamera.zoom
		_kamera.limit_bottom = 10000000
		_kamera.drag_horizontal_enabled = false
		_kamera.drag_vertical_enabled = false
		if dalam_zona and _slot_hud:
			_slot_hud.hide()
	elif not dalam_zona and _waktu_fokus_abstraksi >= durasi_fokus_abstraksi:
		return

	var layar := get_viewport_rect().size
	var pusat_tujuan := _pemain.to_global(_posisi_kamera_awal)
	var zoom_tujuan := _zoom_awal
	if dalam_zona:
		pusat_tujuan = to_global(bingkai_kamera_abstraksi.get_center())
		zoom_tujuan = minf(layar.x / bingkai_kamera_abstraksi.size.x, layar.y / bingkai_kamera_abstraksi.size.y)
	else:
		pusat_tujuan.y = minf(pusat_tujuan.y, _batas_bawah_awal - layar.y / (2.0 * _zoom_awal))

	_waktu_fokus_abstraksi += delta
	var baur := smoothstep(0.0, durasi_fokus_abstraksi, _waktu_fokus_abstraksi)
	_kamera.global_position = _pusat_sebelum_fokus.lerp(pusat_tujuan, baur)
	_kamera.zoom = _zoom_sebelum_fokus.lerp(Vector2.ONE * zoom_tujuan, baur)
	if not dalam_zona and baur >= 1.0:
		_kamera.position = _posisi_kamera_awal
		_kamera.limit_bottom = _batas_bawah_awal
		_kamera.drag_horizontal_enabled = _drag_horizontal_awal
		_kamera.drag_vertical_enabled = _drag_vertikal_awal
		if _slot_hud:
			_slot_hud.visible = _bagian != 1
	_kamera.force_update_scroll()


func _siapkan_paralaks() -> void:
	if _latar_paralaks == null or _gerbang_dekomposisi == null or _gerbang_abstraksi == null:
		return

	for nama in TEKSTUR_PARALAKS:
		var lapisan := _latar_paralaks.get_node_or_null(nama) as Parallax2D
		if lapisan == null:
			continue
		var tekstur: Array = TEKSTUR_PARALAKS[nama]
		var material := ShaderMaterial.new()
		material.shader = SHADER_PARALAKS
		material.set_shader_parameter("siang", tekstur[0])
		material.set_shader_parameter("sore", tekstur[1])
		for gambar in lapisan.get_children():
			if gambar is Sprite2D:
				gambar.material = material
		_material_paralaks.append(material)


func _suasana_pada(x: float) -> int:
	if _material_paralaks.is_empty():
		return _bagian
	var x_abstraksi := _gerbang_abstraksi.global_position.x
	var tengah_ruang := lerpf(_gerbang_dekomposisi.global_position.x, x_abstraksi, 0.5)
	if x > x_abstraksi + _gerbang_abstraksi.lebar * 0.5:
		return 2
	if x >= tengah_ruang:
		return 1
	return 0


func _atur_suasana(bobot: Vector4) -> void:
	_bobot_suasana = bobot
	for material in _material_paralaks:
		material.set_shader_parameter("bobot", bobot)
	if _latar:
		_latar.set_shader_parameter("bobot", bobot)


func _perbarui_latar() -> void:
	var kamera := get_viewport().get_camera_2d()
	if _latar == null or kamera == null:
		return
	_latar.set_shader_parameter("pusat_kamera", kamera.get_screen_center_position())
	_latar.set_shader_parameter("ukuran_dunia", get_viewport_rect().size / kamera.zoom)


func _on_papan_disentuh(body: Node2D) -> void:
	if body != _pemain or _intro_dimulai or _pemain.is_dead:
		return
	if _kamera == null or _kamera_intro == null or _fokus_steamcrab == null:
		return
	_intro_dimulai = true
	_kamera_intro.zoom = _kamera.zoom
	_kamera_intro.global_position = _kamera.get_screen_center_position()
	_kamera_intro.enabled = true
	_kamera_intro.make_current()
	var animasi := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	animasi.tween_property(_kamera_intro, "global_position", _fokus_steamcrab.global_position, 0.8)
	animasi.tween_interval(0.4)
	var titik_balik := _fokus_steamcrab.global_position
	animasi.tween_method(
		func(baur: float) -> void:
			_kamera_intro.global_position = titik_balik.lerp(_kamera.global_position, baur),
		0.0, 1.0, 0.5
	)
	animasi.tween_callback(func() -> void:
		_kamera.make_current()
		_kamera_intro.enabled = false
		_kamera.force_update_scroll()
	)


func _on_finish_body_entered(body: Node2D) -> void:
	if _selesai or body != _pemain or _pemain.is_dead or _finish_ui == null:
		return
	_selesai = true
	AudioManager.play_sfx("success")
	_finish_ui.show()
	if _ulangi:
		_ulangi.grab_focus()
	get_tree().paused = true


func _on_ulangi_pressed() -> void:
	GameState.reset_permainan()
	get_tree().paused = false
	get_tree().reload_current_scene()


func tampilkan_pesan(teks: String, durasi := 2.2) -> void:
	if _hud:
		_hud.tampilkan_pesan(teks, durasi)
