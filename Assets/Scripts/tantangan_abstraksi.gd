extends Node2D

const PEMAIN := preload("res://Assets/Scripts/player.gd")
const HUD := preload("res://Assets/Sprite/UI/HUDKontrol/hud_kontrol.gd")
const KONTROL := preload("res://Assets/Sprite/Objek/PanelAbstraksi/kontrol_abstraksi.gd")
const LAYAR := preload("res://Assets/Sprite/Objek/PanelAbstraksi/layar_abstraksi.gd")
const STASIUN := preload("res://Assets/Scripts/stasiun_dekomposisi.gd")
const KUNCI := &"kunci_abstraksi"
const OFFSET_KAKI := Vector2(216, 418)

@export var pemain: PEMAIN
@export var alur_ke_kanan := false

@onready var _layar: LAYAR = $LayarPetunjuk
@onready var _brankas: STASIUN = $BrankasKunci

var _hud: HUD
var _panel: Array[KONTROL] = []
var _dial: KONTROL
var _tuas: KONTROL
var _dekat: Area2D


func _ready() -> void:
	if pemain == null:
		pemain = get_tree().get_first_node_in_group(&"player") as PEMAIN
	if pemain != null:
		_hud = pemain.get_node_or_null("CanvasLayer/HUDKontrol") as HUD
	if _hud == null:
		set_physics_process(false)
		set_process_unhandled_input(false)
		push_warning("Tantangan Abstraksi memerlukan Player dengan HUDKontrol.")
		return

	_layar.alur_ke_kanan = alur_ke_kanan
	var dial: Array[KONTROL] = []
	var tuas: Array[KONTROL] = []
	for node in $Panel.get_children():
		var kontrol := node as KONTROL
		_panel.append(kontrol)
		if kontrol.jenis == KONTROL.PROTOTIPE.Jenis.DIAL:
			dial.append(kontrol)
			if kontrol.name == GameState.abstraksi_dial:
				_dial = kontrol
		else:
			tuas.append(kontrol)
			if kontrol.name == GameState.abstraksi_tuas:
				_tuas = kontrol
	if _dial == null or _tuas == null:
		_pilih_target(dial, tuas)
	_pulihkan_panel()
	if _punya_kunci():
		GameState.abstraksi_selesai = true
	_perbarui_tampilan()


func _pilih_target(dial: Array[KONTROL], tuas: Array[KONTROL]) -> void:
	_dial = dial.pick_random()
	_tuas = tuas.pick_random()
	GameState.abstraksi_dial = _dial.name
	GameState.abstraksi_tuas = _tuas.name
	GameState.abstraksi_target = randi_range(1, KONTROL.MAKS)
	GameState.abstraksi_nilai.clear()


func _pulihkan_panel() -> void:
	for kontrol in _panel:
		var id := kontrol.name
		var batas := 1 if kontrol.jenis == KONTROL.PROTOTIPE.Jenis.TUAS else KONTROL.MAKS
		if not GameState.abstraksi_nilai.has(id):
			var awal := randi_range(0, batas)
			if kontrol == _dial and awal == GameState.abstraksi_target:
				awal = (awal + 1) % (batas + 1)
			if kontrol == _tuas:
				awal = 0
			GameState.abstraksi_nilai[id] = awal
		kontrol.nilai = clampi(GameState.abstraksi_nilai[id], 0, batas)


func _physics_process(_delta: float) -> void:
	var kaki := pemain.global_position + OFFSET_KAKI
	var pilihan: Area2D
	var jarak := INF
	for kontrol in _panel:
		if kontrol.overlaps_body(pemain):
			var beda := kontrol.global_position.distance_squared_to(kaki)
			if beda < jarak:
				jarak = beda
				pilihan = kontrol
	if _brankas.overlaps_body(pemain):
		pilihan = _brankas
	_sorot(pilihan)


func _unhandled_input(event: InputEvent) -> void:
	if _dekat == null or pemain.is_dead or pemain.is_stunned or pemain.di_dalam_tong or pemain.tergantung:
		return
	if event.is_echo() or not event.is_action_pressed("interaksi"):
		return
	if _dekat == _brankas:
		if not _punya_kunci():
			get_viewport().set_input_as_handled()
			_ambil_kunci()
		return
	if GameState.abstraksi_selesai:
		return
	get_viewport().set_input_as_handled()
	var kontrol := _dekat as KONTROL
	kontrol.putar()
	GameState.abstraksi_nilai[kontrol.name] = kontrol.nilai
	if _dial.nilai == GameState.abstraksi_target and _tuas.nilai == 1:
		GameState.abstraksi_selesai = true
		AudioManager.play_sfx("success")
		var arah_brankas := "kanan" if alur_ke_kanan else "kiri"
		_hud.tampilkan_pesan("Kedua kontrol tepat. Ambil kunci di ujung %s." % arah_brankas, 3.4)
	else:
		AudioManager.play_sfx("mechanism_stop", -5.0)
	_perbarui_tampilan()


func _ambil_kunci() -> void:
	if not GameState.abstraksi_selesai:
		AudioManager.play_sfx("failure", -8.0)
		var petunjuk := "Baca papan petunjuk di sebelah kiri." if alur_ke_kanan else "Baca petunjuk di ujung kanan."
		_hud.tampilkan_pesan("Brankas terkunci. " + petunjuk)
		return
	if not GameState.tambah_item(KUNCI):
		_hud.tampilkan_pesan("Inventori penuh. Kosongkan satu slot.")
		return
	AudioManager.play_sfx("success")
	_hud.tampilkan_pesan("Kunci Abstraksi diperoleh.")
	_perbarui_tampilan()


func _perbarui_tampilan() -> void:
	var selesai := GameState.abstraksi_selesai
	_layar.atur(_dial.judul, _tuas.judul, GameState.abstraksi_target, selesai)
	_brankas.progres = 2 if selesai else int(_dial.nilai == GameState.abstraksi_target) + int(_tuas.nilai == 1)
	_brankas.atur(_punya_kunci(), selesai)
	_sorot(_dekat)


func _sorot(titik: Area2D) -> void:
	if _dekat != titik:
		if _dekat == _brankas:
			_brankas.sorot("")
		elif _dekat != null:
			(_dekat as KONTROL).sorot(false)
	_dekat = titik
	if _dekat == _brankas:
		var petunjuk := ""
		if not _punya_kunci() and not pemain.is_dead:
			petunjuk = "F · Ambil kunci" if GameState.abstraksi_selesai else "F · Periksa brankas"
		if _brankas.petunjuk != petunjuk:
			_brankas.sorot(petunjuk)
	elif _dekat != null:
		(_dekat as KONTROL).sorot(not GameState.abstraksi_selesai and not pemain.is_dead)


func _punya_kunci() -> bool:
	return GameState.jumlah_bahan_inventori(KUNCI) > 0
