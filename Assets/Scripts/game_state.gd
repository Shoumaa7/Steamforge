extends Node
## Status permainan yang bertahan antar-scene.

signal item_berubah

const INVENTORI_AWAL := preload("res://Assets/Item/inventori-awal.tres")

const OFFSET_PEMAIN := Vector2(216.0, 420.0)
const JUMLAH_SLOT_INVENTORI := 36
const SLOT_KIRI_A := JUMLAH_SLOT_INVENTORI + 1
const SLOT_KIRI_B := JUMLAH_SLOT_INVENTORI + 2
const SLOT_KANAN_A := JUMLAH_SLOT_INVENTORI + 5
const SLOT_KANAN_B := JUMLAH_SLOT_INVENTORI + 6
const SLOT_KONSUMSI := [SLOT_KANAN_A, SLOT_KANAN_B]
const JUMLAH_SLOT := JUMLAH_SLOT_INVENTORI + 8
const PEMULIHAN_HP := 3
const DURASI_BEBAS_COOLDOWN := 5
const ITEM := {
	&"tombak": {
		"nama": "Tombak Rongsok",
		"jenis": &"senjata",
		"deskripsi": "Tombak rakitan untuk menusuk musuh di depan pemain.",
		"animasi": &"tombak",
		"damage": 1,
		"cooldown": 1.0,
		"ikon": preload("res://Assets/Sprite/UI/IkonSenjata/ikon-tombak-rongsok.png"),
		"skill": preload("res://Assets/Sprite/UI/IkonSkill/skill-tusukan-tombak.png"),
	},
	&"capit": {
		"nama": "Capit Hologram",
		"jenis": &"senjata",
		"deskripsi": "Capit rakitan yang menembakkan proyektil energi ke depan.",
		"animasi": &"tembak",
		"damage": 1,
		"cooldown": 2.5,
		"ikon": preload("res://Assets/Sprite/UI/IkonSenjata/ikon-capit-hologram.png"),
		"skill": preload("res://Assets/Sprite/UI/IkonSkill/skill-tembakan-capit.png"),
	},
	&"pemulih_hp": {
		"nama": "Tabung Pemulih",
		"jenis": &"konsumsi",
		"deskripsi": "Tabung obat yang bisa dipakai saat HP berkurang.",
		"efek": "Memulihkan hingga %d HP." % PEMULIHAN_HP,
		"ikon": preload("res://Assets/Sprite/UI/IkonItem/pemulih-hp.tres"),
		"skill": preload("res://Assets/Sprite/UI/IkonSkill/skill-pemulih-hp.png"),
	},
	&"bebas_cooldown": {
		"nama": "Regulator Tempo",
		"jenis": &"konsumsi",
		"deskripsi": "Alat pengatur tempo untuk menyerang lebih sering.",
		"efek": "Reset cooldown yang berjalan. Serangan bebas cooldown selama %d detik." % DURASI_BEBAS_COOLDOWN,
		"ikon": preload("res://Assets/Sprite/UI/IkonItem/bebas-cooldown.tres"),
		"skill": preload("res://Assets/Sprite/UI/IkonSkill/skill-bebas-cooldown.png"),
	},
	&"kunci_dekomposisi": {
		"nama": "Kunci Dekomposisi",
		"jenis": &"kunci",
		"deskripsi": "Kunci dari tantangan Dekomposisi, salah satu dari empat kunci pilar.",
		"kegunaan": "Membuka gerbang Dekomposisi saat pemain mendekat.",
		"ikon": preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-dekomposisi.png"),
	},
	&"kunci_pengenalan_pola": {
		"nama": "Kunci Pengenalan Pola",
		"jenis": &"kunci",
		"deskripsi": "Salah satu dari empat kunci pilar.",
		"kegunaan": "Membuka gerbang Pengenalan Pola saat pemain mendekat.",
		"ikon": preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-pengenalan-pola.png"),
	},
	&"kunci_abstraksi": {
		"nama": "Kunci Abstraksi",
		"jenis": &"kunci",
		"deskripsi": "Salah satu dari empat kunci pilar.",
		"kegunaan": "Membuka gerbang Abstraksi saat pemain mendekat.",
		"ikon": preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-abstraksi.png"),
	},
	&"kunci_algoritma": {
		"nama": "Kunci Algoritma",
		"jenis": &"kunci",
		"deskripsi": "Salah satu dari empat kunci pilar.",
		"kegunaan": "Membuka gerbang Algoritma saat pemain mendekat.",
		"ikon": preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-algoritma.png"),
	},
	&"serpihan_kepiting": {
		"nama": "Serpihan Kepiting",
		"jenis": &"bahan",
		"deskripsi": "Komponen logam yang dijatuhkan kepiting mekanik.",
		"ikon": preload("res://Assets/Sprite/UI/IkonItem/serpihan-kepiting.tres"),
	},
}

var _isi_slot: Array[StringName] = []
var _jumlah_slot: Array[int] = []
var ada_checkpoint: bool = false
var id_checkpoint: String = ""
var scene_checkpoint: String = ""
var posisi_respawn: Vector2 = Vector2.ZERO
var rahasia_ditemukan: int = 0
var tutorial_gerak_dilihat := false
var dekomposisi_perbaikan: int = 0
var dekomposisi_aktif: int = 0
var dekomposisi_dijalankan := false
var pola_stasiun_selesai: Array[StringName] = []
var abstraksi_nilai: Dictionary[StringName, int] = {}
var abstraksi_dial: StringName = &""
var abstraksi_tuas: StringName = &""
var abstraksi_target := 0
var abstraksi_selesai := false
var algoritma_selesai := false


func _ready() -> void:
	_reset_item()


func reset_permainan() -> void:
	ada_checkpoint = false
	id_checkpoint = ""
	scene_checkpoint = ""
	posisi_respawn = Vector2.ZERO
	rahasia_ditemukan = 0
	tutorial_gerak_dilihat = false
	dekomposisi_perbaikan = 0
	dekomposisi_aktif = 0
	dekomposisi_dijalankan = false
	pola_stasiun_selesai.clear()
	abstraksi_nilai.clear()
	abstraksi_dial = &""
	abstraksi_tuas = &""
	abstraksi_target = 0
	abstraksi_selesai = false
	algoritma_selesai = false
	_reset_item()


## Posisi tanah adalah titik di permukaan tanah tempat checkpoint berdiri.
func simpan_checkpoint(path_scene: String, id: String, posisi_tanah: Vector2) -> void:
	ada_checkpoint = true
	scene_checkpoint = path_scene
	id_checkpoint = id
	posisi_respawn = posisi_tanah - OFFSET_PEMAIN


func punya_checkpoint(path_scene: String) -> bool:
	return ada_checkpoint and scene_checkpoint == path_scene


func _reset_item() -> void:
	_isi_slot.resize(JUMLAH_SLOT)
	_jumlah_slot.resize(JUMLAH_SLOT)
	_isi_slot.fill(&"")
	_jumlah_slot.fill(0)
	var jumlah_item: Dictionary[StringName, int] = INVENTORI_AWAL.get("jumlah_item")
	for id: StringName in jumlah_item:
		_masukkan_item(id, jumlah_item[id])
	item_berubah.emit()


func item_di_slot(indeks: int) -> StringName:
	return _isi_slot[indeks] if indeks >= 0 and indeks < _isi_slot.size() else &""


func jumlah_di_slot(indeks: int) -> int:
	return _jumlah_slot[indeks] if indeks >= 0 and indeks < _jumlah_slot.size() else 0


func info_item(id: StringName) -> Dictionary:
	return ITEM.get(id, {})


func tambah_item(id: StringName, jumlah: int = 1) -> bool:
	if not _masukkan_item(id, jumlah):
		return false
	item_berubah.emit()
	return true


func _masukkan_item(id: StringName, jumlah: int) -> bool:
	if not ITEM.has(id) or jumlah <= 0:
		return false
	var tujuan := _tujuan_item_baru(id)
	if tujuan < 0:
		return false
	_atur_slot(tujuan, id, _jumlah_slot[tujuan] + jumlah)
	return true


func _tujuan_item_baru(id: StringName) -> int:
	var jenis: StringName = ITEM[id]["jenis"]
	if jenis == &"konsumsi":
		var terpasang := -1
		for slot: int in SLOT_KONSUMSI:
			if _isi_slot[slot] != id:
				continue
			if _jumlah_slot[slot] == 0:
				return slot
			if terpasang < 0:
				terpasang = slot
		if terpasang >= 0:
			return terpasang
	if jenis != &"senjata":
		var tumpukan := _isi_slot.find(id)
		if slot_inventori(tumpukan):
			return tumpukan
	var kosong := _isi_slot.find(&"")
	return kosong if slot_inventori(kosong) else -1


func ambil_dari_slot(indeks: int) -> StringName:
	if jumlah_di_slot(indeks) == 0:
		return &""
	var id := item_di_slot(indeks)
	_kurangi_slot(indeks, 1)
	item_berubah.emit()
	return id


func _kurangi_slot(indeks: int, jumlah: int) -> void:
	_atur_slot(indeks, _isi_slot[indeks], _jumlah_slot[indeks] - jumlah)


func _atur_slot(indeks: int, id: StringName, jumlah: int) -> void:
	# Slot E/Q menyimpan jenis item yang terpasang meski stoknya nol.
	_isi_slot[indeks] = &"" if jumlah == 0 and indeks not in SLOT_KONSUMSI else id
	_jumlah_slot[indeks] = jumlah


func jumlah_item_inventori() -> int:
	var jumlah := 0
	for i in JUMLAH_SLOT_INVENTORI:
		if _isi_slot[i] != &"":
			jumlah += 1
	return jumlah


func jumlah_bahan_inventori(id: StringName) -> int:
	var jumlah := 0
	for i in JUMLAH_SLOT_INVENTORI:
		if _isi_slot[i] == id:
			jumlah += _jumlah_slot[i]
	return jumlah


func slot_inventori(indeks: int) -> bool:
	return indeks >= 0 and indeks < JUMLAH_SLOT_INVENTORI


func slot_menerima_senjata(indeks: int) -> bool:
	return slot_inventori(indeks) or indeks == SLOT_KIRI_A or indeks == SLOT_KIRI_B


func slot_menerima_konsumsi(indeks: int) -> bool:
	return slot_inventori(indeks) or indeks in SLOT_KONSUMSI


func _slot_cocok(indeks: int, id: StringName) -> bool:
	if slot_inventori(indeks):
		return true
	match info_item(id).get("jenis"):
		&"senjata":
			return slot_menerima_senjata(indeks)
		&"konsumsi":
			return slot_menerima_konsumsi(indeks)
	return false


func boleh_pindah_item(dari: int, ke: int) -> bool:
	var sumber := item_di_slot(dari)
	var tujuan := item_di_slot(ke)
	return dari != ke and sumber != &"" and _slot_cocok(ke, sumber) \
		and (tujuan == &"" or _slot_cocok(dari, tujuan))


func pindah_item(dari: int, ke: int) -> bool:
	if not boleh_pindah_item(dari, ke):
		return false
	var id := _isi_slot[dari]
	var jumlah := _jumlah_slot[dari]
	if id == _isi_slot[ke] and ITEM[id]["jenis"] != &"senjata":
		_atur_slot(ke, id, _jumlah_slot[ke] + jumlah)
		_atur_slot(dari, &"", 0)
	else:
		_atur_slot(dari, _isi_slot[ke], _jumlah_slot[ke])
		_atur_slot(ke, id, jumlah)
	item_berubah.emit()
	return true


func alasan_craft(resep: ResepCrafting) -> String:
	if resep == null or not ITEM.has(resep.bahan) or not ITEM.has(resep.hasil) \
			or resep.jumlah_bahan < 1:
		return "Resep belum lengkap"
	for i in _isi_slot.size():
		if _isi_slot[i] == resep.hasil and _jumlah_slot[i] > 0:
			return "Sudah memiliki %s" % ITEM[resep.hasil]["nama"]
	if jumlah_bahan_inventori(resep.bahan) < resep.jumlah_bahan:
		return "Bahan belum cukup"
	if _slot_hasil_craft(resep) < 0:
		return "Inventori penuh"
	return ""


func craft(resep: ResepCrafting) -> bool:
	if not alasan_craft(resep).is_empty():
		return false
	var tujuan := _slot_hasil_craft(resep)
	var perlu := resep.jumlah_bahan
	for i in JUMLAH_SLOT_INVENTORI:
		if _isi_slot[i] == resep.bahan:
			var diambil := mini(perlu, _jumlah_slot[i])
			_kurangi_slot(i, diambil)
			perlu -= diambil
			if perlu == 0:
				break
	_atur_slot(tujuan, resep.hasil, 1)
	item_berubah.emit()
	return true


func _slot_hasil_craft(resep: ResepCrafting) -> int:
	var kosong := _isi_slot.find(&"")
	if slot_inventori(kosong):
		return kosong
	for i in JUMLAH_SLOT_INVENTORI:
		if _isi_slot[i] == resep.bahan:
			return i if _jumlah_slot[i] <= resep.jumlah_bahan else -1
	return -1
