extends Node2D
## Tiga pekerjaan fisik di dek servis dan penyerahan Kunci Dekomposisi.

const PEMAIN := preload("res://Assets/Scripts/player.gd")
const STASIUN := preload("res://Assets/Scripts/stasiun_dekomposisi.gd")
const TITIK := preload("res://Assets/Scripts/titik_servis_steamcrab.gd")
const SIRKUIT := preload("res://Assets/Scripts/jalur_relai_steamcrab.gd")
const ROBOT := preload("res://Assets/Scripts/steamcrab_servis.gd")
const HUD := preload("res://Assets/Sprite/UI/HUDKontrol/hud_kontrol.gd")
const LAYAR := preload("res://Assets/Sprite/Objek/BedahSteamcrab/layar_terminal_steamcrab.gd")
const PANEL := preload("res://Assets/Sprite/UI/TerminalSteamcrab/panel_terminal_steamcrab.gd")
const ID_KUNCI := &"kunci_dekomposisi"
const KAKI := 1
const CAPIT := 2
const BOILER := 4
const LENGKAP := KAKI | CAPIT | BOILER
const SUPLAI := [0, 2, 4, 6]
const BUANG := [0, 1, 2]
const SUPLAI_BANTU := [0, 3, 6]
const PORT := ["I", "II", "III"]
const TARGET_TEKANAN := 3
const TARGET_BANTU := 2
const KECEPATAN_STEAMCRAB := 250.0
const OFFSET_TANAH := Vector2(216, 418)

@export var pemain: PEMAIN
@export var konsol_tambahan: TITIK

@onready var _panel: PANEL = $HUDPengaktifan
@onready var _sendi: TITIK = $Sendi
@onready var _rak: TITIK = $Panggung/RakAtas/RakModul
@onready var _terminal: TITIK = $TerminalCapit
@onready var _katup_suplai: TITIK = $Suplai
@onready var _katup_buang: TITIK = $Buang
@onready var _katup_suplai_bantu: TITIK = $SuplaiBantu
@onready var _katup_buang_bantu: TITIK = $BuangBantu
@onready var _manometer: TITIK = $Manometer
@onready var _sirkuit: SIRKUIT = $JalurRelai
@onready var _kabinet: STASIUN = $KabinetKunci
@onready var _tujuan_steamcrab: Marker2D = $KabinetKunci/PosisiSteamcrab
@onready var _robot: ROBOT = $Steamcrab
@onready var _muatan: Sprite2D = $MuatanPemain
@onready var _titik: Array[Area2D] = [
	_sendi, _rak, _terminal, _katup_suplai, _katup_buang,
	_katup_suplai_bantu, _katup_buang_bantu, _manometer, _kabinet,
]

var _hud: HUD
var _dekat: Area2D
var _layar_terminal: Array[LAYAR] = []
var _membawa_modul := false
var _relai: Array[TITIK] = []
var _port_aktif := PackedInt32Array()
var _port_tujuan := PackedInt32Array()
var _suplai := 0
var _buang := 0
var _suplai_bantu := 0
var _buang_bantu := 0
var _siap_diambil := false
var _mengambil_kunci := false


func _ready() -> void:
	if pemain == null:
		pemain = get_tree().get_first_node_in_group("player") as PEMAIN
	if pemain != null:
		_hud = pemain.get_node("CanvasLayer/HUDKontrol") as HUD
		pemain.terkena_damage.connect(_jatuhkan_modul)
	_panel.saklar_diganti.connect(_ubah_saklar)
	_panel.jalankan_diminta.connect(_mulai_dari_terminal)
	set_physics_process(pemain != null)
	for anak in get_children():
		if anak is TITIK and anak.jenis == TITIK.Jenis.DIAGNOSIS:
			_daftarkan_konsol(anak)
	if konsol_tambahan != null:
		_daftarkan_konsol(konsol_tambahan)
	for node in _sirkuit.daftar_relai():
		var relai := node as TITIK
		_relai.append(relai)
		_titik.append(relai)
	_port_tujuan = _sirkuit.port_tujuan()
	_port_aktif.resize(_relai.size())
	if _pulih(CAPIT):
		_port_aktif = _port_tujuan.duplicate()
	if _pulih(BOILER):
		_suplai = SUPLAI.find(4)
		_buang = BUANG.find(1)
		_suplai_bantu = SUPLAI_BANTU.find(3)
		_buang_bantu = BUANG.find(1)
	if _sudah_dijalankan() and _pulih(LENGKAP):
		_robot.global_position = _tujuan_steamcrab.global_position
		_siap_diambil = true
	_perbarui_visual()


func _daftarkan_konsol(konsol: TITIK) -> void:
	if konsol in _titik:
		return
	_titik.append(konsol)
	var layar := konsol.get_node_or_null("LayarTerminal") as LAYAR
	if layar != null:
		_layar_terminal.append(layar)


func _physics_process(_delta: float) -> void:
	var posisi_kaki := pemain.global_position + OFFSET_TANAH
	if _membawa_modul:
		_muatan.global_position = posisi_kaki + Vector2(0, -333)
	_sorot_titik(_titik_terdekat(posisi_kaki))


func _unhandled_input(event: InputEvent) -> void:
	if pemain == null or pemain.is_dead or pemain.is_stunned or pemain.di_dalam_tong or pemain.tergantung:
		return
	if event.is_echo() or not event.is_action_pressed("interaksi") or _dekat == null:
		return
	if _petunjuk(_dekat).is_empty():
		return
	get_viewport().set_input_as_handled()
	if _dekat == _kabinet:
		_ambil_kunci()
		return
	_pakai(_dekat as TITIK)
	_perbarui_visual()


func _pakai(titik: TITIK) -> void:
	match titik.jenis:
		TITIK.Jenis.DIAGNOSIS:
			_panel.buka()
			AudioManager.play_sfx("ui_click")
		TITIK.Jenis.RAK:
			_membawa_modul = true
			_muatan.global_position = pemain.global_position + OFFSET_TANAH + Vector2(0, -333)
			AudioManager.play_sfx("mechanism_stop")
			_hud.tampilkan_pesan("Bawa modul ke Steamcrab. Jika terkena serangan, modul kembali ke rak.", 3.5)
		TITIK.Jenis.SENDI:
			if _membawa_modul:
				_membawa_modul = false
				_perbaiki(KAKI, "Kaki Steamcrab pulih.")
			else:
				_hud.tampilkan_pesan("Ambil modul kaki di atas panggung servis.")
		TITIK.Jenis.RELAI_A, TITIK.Jenis.RELAI_B, TITIK.Jenis.RELAI:
			var indeks := _relai.find(titik)
			_port_aktif[indeks] = (_port_aktif[indeks] + 1) % PORT.size()
			AudioManager.play_sfx("mechanism_stop")
		TITIK.Jenis.TERMINAL:
			if _arus_sampai():
				_perbaiki(CAPIT, "Capit Steamcrab kembali merespons.")
			else:
				_gagal_uji("Arus terputus di %s." % _relai[_relai_tersambung()].judul)
		TITIK.Jenis.SUPLAI:
			_suplai = (_suplai + 1) % SUPLAI.size()
			AudioManager.play_sfx("mechanism_stop")
		TITIK.Jenis.BUANG:
			_buang = (_buang + 1) % BUANG.size()
			AudioManager.play_sfx("mechanism_stop")
		TITIK.Jenis.SUPLAI_BANTU:
			_suplai_bantu = (_suplai_bantu + 1) % SUPLAI_BANTU.size()
			AudioManager.play_sfx("mechanism_stop")
		TITIK.Jenis.BUANG_BANTU:
			_buang_bantu = (_buang_bantu + 1) % BUANG.size()
			AudioManager.play_sfx("mechanism_stop")
		TITIK.Jenis.MANOMETER:
			if _tekanan() == TARGET_TEKANAN and _tekanan_bantu() == TARGET_BANTU:
				_perbaiki(BOILER, "Kedua sirkuit stabil. Kebocoran tertutup.")
			else:
				_gagal_uji("Setel jalur utama ke %d bar dan jalur bantu ke %d bar." % [TARGET_TEKANAN, TARGET_BANTU])


func _perbaiki(bagian: int, pesan: String) -> void:
	GameState.dekomposisi_perbaikan |= bagian
	AudioManager.play_sfx("success", -7.0)
	if _pulih(LENGKAP):
		_hud.tampilkan_pesan("Semua subsistem aman. Aktifkan Steamcrab di terminal.", 4.0)
	else:
		_hud.tampilkan_pesan("%s  ·  %d/3" % [pesan, _jumlah_pulih()])


func _gagal_uji(pesan: String) -> void:
	AudioManager.play_sfx("failure", -8.0)
	_hud.tampilkan_pesan(pesan, 3.2)


func _jatuhkan_modul() -> void:
	if not _membawa_modul:
		return
	_membawa_modul = false
	_perbarui_visual()
	_hud.tampilkan_pesan("Modul terlepas dan kembali ke rak.")


func _ubah_saklar(bagian: int, nyala: bool) -> void:
	if not _panel.visible or _sudah_dijalankan() or not _pulih(bagian):
		return
	if nyala:
		GameState.dekomposisi_aktif |= bagian
	else:
		GameState.dekomposisi_aktif &= ~bagian
	AudioManager.play_sfx("mechanism_stop", -4.0)
	_perbarui_visual()


func _mulai_dari_terminal() -> void:
	if not _panel.visible or _sudah_dijalankan() or _mask_aktif() != LENGKAP:
		return
	GameState.dekomposisi_dijalankan = true
	_panel.tutup()
	_jalankan_steamcrab()
	_perbarui_visual()


func _jalankan_steamcrab() -> void:
	_mengambil_kunci = true
	_robot.berjalan = true
	_hud.tampilkan_pesan("Steamcrab menuju brankas.")
	var animasi := create_tween()
	var tujuan := _tujuan_steamcrab.global_position
	var durasi := maxf(0.3, _robot.global_position.distance_to(tujuan) / KECEPATAN_STEAMCRAB)
	animasi.tween_property(_robot, "global_position", tujuan, durasi)
	animasi.tween_callback(func() -> void: _robot.berjalan = false)
	animasi.tween_property(_robot, "jangkauan", 1.0, 0.38)
	animasi.tween_callback(_serahkan_kunci)
	animasi.tween_property(_robot, "jangkauan", 0.0, 0.32)


func _serahkan_kunci() -> void:
	_siap_diambil = true
	_mengambil_kunci = false
	_perbarui_visual()
	AudioManager.play_sfx_at("mechanism_stop", _kabinet.global_position, -2.0)
	_hud.tampilkan_pesan("Dekati brankas dan tekan F untuk menerima kunci.")


func _ambil_kunci() -> void:
	if not _siap_diambil:
		_hud.tampilkan_pesan("Jalankan Steamcrab dari terminal." if _pulih(LENGKAP)
			else "Pulihkan kaki, capit, dan boiler Steamcrab.")
		return
	if not GameState.tambah_item(ID_KUNCI):
		_hud.tampilkan_pesan("Inventori penuh. Kosongkan satu slot.")
		return
	AudioManager.play_sfx("success")
	_hud.tampilkan_pesan("Kunci Dekomposisi diperoleh")
	_perbarui_visual()


func _perbarui_visual() -> void:
	var kaki := _pulih(KAKI)
	var capit := _pulih(CAPIT)
	var boiler := _pulih(BOILER)
	_sendi.atur("Terpasang" if kaki else "Modul kaki", _warna(kaki), kaki)
	var modul_ada := not kaki and not _membawa_modul
	_rak.atur("Modul siap" if modul_ada else "Rak kosong", _warna(modul_ada), modul_ada)
	var tersambung := _relai_tersambung()
	for i in _relai.size():
		_relai[i].atur("Port " + PORT[_port_aktif[i]], _warna(i < tersambung))
	_terminal.atur("%d / %d relai" % [tersambung, _relai.size()], _warna(tersambung == _relai.size()))
	_sirkuit.atur(_port_aktif)
	_katup_suplai.atur("Utama  +%d bar" % SUPLAI[_suplai], _warna(boiler))
	_katup_buang.atur("Utama  −%d bar" % BUANG[_buang], _warna(boiler))
	_katup_suplai_bantu.atur("Bantu  +%d bar" % SUPLAI_BANTU[_suplai_bantu], _warna(boiler))
	_katup_buang_bantu.atur("Bantu  −%d bar" % BUANG[_buang_bantu], _warna(boiler))
	var stabil := _tekanan() == TARGET_TEKANAN and _tekanan_bantu() == TARGET_BANTU
	_manometer.atur("Utama %d/%d bar  ·  Bantu %d/%d bar" % [
		_tekanan(), TARGET_TEKANAN, _tekanan_bantu(), TARGET_BANTU,
	], _warna(stabil))
	if boiler:
		for ventilasi in $VentilasiBoiler.get_children():
			ventilasi.hide()
			ventilasi.set_physics_process(false)

	var mask := _mask_aman()
	var aktif := _mask_aktif()
	for layar in _layar_terminal:
		layar.atur(mask, aktif, _sudah_dijalankan())
	if _panel.visible:
		_panel.tampilkan(mask, aktif, _sudah_dijalankan())
	_robot.atur_perbaikan(mask)
	_robot.membawa_kunci = _siap_diambil and not _punya_kunci()
	_muatan.visible = _membawa_modul
	_kabinet.progres = _jumlah_pulih() + int(_siap_diambil)
	_kabinet.atur(_siap_diambil, _siap_diambil)
	_sorot_titik(_dekat)


func _titik_terdekat(posisi_kaki: Vector2) -> Area2D:
	var pilihan: Area2D
	var jarak := INF
	for area in _titik:
		if not area.overlaps_body(pemain):
			continue
		var beda := posisi_kaki.distance_squared_to(area.global_position)
		if beda < jarak:
			jarak = beda
			pilihan = area
	return pilihan


func _sorot_titik(area: Area2D) -> void:
	if _dekat != area and _dekat != null:
		_dekat.sorot("")
	_dekat = area
	if area != null:
		var petunjuk := _petunjuk(area)
		if area != _kabinet or (_kabinet.petunjuk != petunjuk):
			area.sorot(petunjuk)


func _petunjuk(area: Area2D) -> String:
	if pemain == null or pemain.is_dead:
		return ""
	if area == _kabinet:
		if _punya_kunci() or _mengambil_kunci:
			return ""
		return "F · Terima kunci" if _siap_diambil else "F · Periksa brankas"
	var titik := area as TITIK
	match titik.jenis:
		TITIK.Jenis.DIAGNOSIS:
			return "" if _mengambil_kunci else "F · Buka terminal"
		TITIK.Jenis.SENDI:
			return "" if _pulih(KAKI) else ("F · Pasang modul" if _membawa_modul else "F · Periksa sendi")
		TITIK.Jenis.RAK:
			var di_panggung := pemain.is_on_floor() and pemain.global_position.y + OFFSET_TANAH.y <= _rak.global_position.y + 8.0
			return "F · Ambil modul" if di_panggung and not _pulih(KAKI) and not _membawa_modul else ""
		TITIK.Jenis.RELAI_A, TITIK.Jenis.RELAI_B, TITIK.Jenis.RELAI:
			return "" if _pulih(CAPIT) else "F · Pindah port"
		TITIK.Jenis.TERMINAL:
			return "" if _pulih(CAPIT) else "F · Uji arus"
		TITIK.Jenis.SUPLAI, TITIK.Jenis.BUANG, TITIK.Jenis.SUPLAI_BANTU, TITIK.Jenis.BUANG_BANTU:
			return "" if _pulih(BOILER) else "F · Putar katup"
		TITIK.Jenis.MANOMETER:
			return "" if _pulih(BOILER) else "F · Kunci tekanan"
	return ""


func _warna(lulus: bool) -> Color:
	return TITIK.TOSKA if lulus else TITIK.AMBER


func _arus_sampai() -> bool:
	return _relai_tersambung() == _relai.size()


func _relai_tersambung() -> int:
	for i in _port_aktif.size():
		if _port_aktif[i] != _port_tujuan[i]:
			return i
	return _port_aktif.size()


func _tekanan() -> int:
	return maxi(0, SUPLAI[_suplai] - BUANG[_buang])


func _tekanan_bantu() -> int:
	return maxi(0, SUPLAI_BANTU[_suplai_bantu] - BUANG[_buang_bantu])


func _pulih(bagian: int) -> bool:
	return (GameState.dekomposisi_perbaikan & bagian) == bagian or _punya_kunci()


func _mask_aman() -> int:
	return LENGKAP if _punya_kunci() else GameState.dekomposisi_perbaikan & LENGKAP


func _mask_aktif() -> int:
	return LENGKAP if _punya_kunci() else GameState.dekomposisi_aktif & _mask_aman()


func _sudah_dijalankan() -> bool:
	return GameState.dekomposisi_dijalankan or _punya_kunci()


func _jumlah_pulih() -> int:
	return int(_pulih(KAKI)) + int(_pulih(CAPIT)) + int(_pulih(BOILER))


func _punya_kunci() -> bool:
	return GameState.jumlah_bahan_inventori(ID_KUNCI) > 0
