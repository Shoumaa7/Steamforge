extends Node2D
## Menghubungkan stasiun Suar Pasang ke pemain, HUD, dan kunci Area 1-1.

const PEMAIN := preload("res://Assets/Scripts/player.gd")
const STASIUN := preload("res://Assets/Scripts/lampu_berirama_stasiun.gd")
const BRANKAS := preload("res://Assets/Scripts/stasiun_dekomposisi.gd")
const HUD := preload("res://Assets/Sprite/UI/HUDKontrol/hud_kontrol.gd")
const KUNCI := &"kunci_pengenalan_pola"

@export var pemain: PEMAIN
@export var brankas_di_kanan := false
@onready var _brankas: BRANKAS = $BrankasKunci
@onready var _hud := pemain.get_node("CanvasLayer/HUDKontrol") as HUD

var _stasiun: Array[STASIUN] = []


func _ready() -> void:
	for node in $Stasiun.get_children():
		var stasiun := node as STASIUN
		_stasiun.append(stasiun)
		stasiun.pulihkan(stasiun.name in GameState.pola_stasiun_selesai or _punya_kunci())
		stasiun.pola_selesai.connect(_catat_selesai.bind(stasiun))
	_perbarui_brankas()


func _physics_process(_delta: float) -> void:
	var kaki := pemain.global_position + GameState.OFFSET_PEMAIN
	var aktif := _bisa_interaksi()
	for stasiun in _stasiun:
		stasiun.sorot(kaki, aktif)
	var petunjuk := ""
	if aktif and not _punya_kunci() and _brankas.overlaps_body(pemain):
		petunjuk = "F · Ambil kunci" if _semua_selesai() else "F · Periksa brankas"
	if _brankas.petunjuk != petunjuk:
		_brankas.sorot(petunjuk)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_action_pressed("interaksi") or not _bisa_interaksi():
		return
	if _brankas.overlaps_body(pemain) and not _punya_kunci():
		get_viewport().set_input_as_handled()
		_ambil_kunci()
		return
	var kaki := pemain.global_position + GameState.OFFSET_PEMAIN
	for stasiun in _stasiun:
		stasiun.sorot(kaki, true)
		if stasiun.gunakan():
			get_viewport().set_input_as_handled()
			return


func _bisa_interaksi() -> bool:
	return pemain.is_on_floor() and not (pemain.is_dead or pemain.is_stunned or pemain.di_dalam_tong or pemain.tergantung)


func _catat_selesai(stasiun: STASIUN) -> void:
	GameState.pola_stasiun_selesai.append(stasiun.name)
	_perbarui_brankas()
	AudioManager.play_sfx("success")
	if _semua_selesai():
		var sisi := "kanan" if brankas_di_kanan else "kiri"
		_hud.tampilkan_pesan("Semua suar selaras. Ambil kunci di ujung %s jembatan." % sisi, 4.0)
	else:
		_hud.tampilkan_pesan("Suar selaras · %d/%d stasiun" % [GameState.pola_stasiun_selesai.size(), _stasiun.size()])


func _semua_selesai() -> bool:
	return GameState.pola_stasiun_selesai.size() == _stasiun.size()


func _punya_kunci() -> bool:
	return GameState.jumlah_bahan_inventori(KUNCI) > 0


func _ambil_kunci() -> void:
	if not _semua_selesai():
		AudioManager.play_sfx("failure", -7.0)
		_hud.tampilkan_pesan("Selaraskan kelima suar. Selesai %d/%d." % [
			GameState.pola_stasiun_selesai.size(), _stasiun.size()])
		return
	if not GameState.tambah_item(KUNCI):
		_hud.tampilkan_pesan("Inventori penuh. Kosongkan satu slot.")
		return
	AudioManager.play_sfx("success")
	_hud.tampilkan_pesan("Kunci Pengenalan Pola diperoleh.")
	_perbarui_brankas()


func _perbarui_brankas() -> void:
	var punya := _punya_kunci()
	_brankas.progres = _stasiun.size() if punya else GameState.pola_stasiun_selesai.size()
	_brankas.atur(punya, _semua_selesai() or punya)
