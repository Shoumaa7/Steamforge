@tool
extends Node2D
## Titik asal berada di tengah kaki papan. Arah panah dapat diubah di Inspector.

enum Pilar { DEKOMPOSISI, PENGENALAN_POLA, ABSTRAKSI, ALGORITMA }
enum Arah { KANAN, BAWAH, KIRI, ATAS }

const DESAIN := {
	Pilar.DEKOMPOSISI: {
		"papan": preload("papan-dekomposisi.png"),
		"ikon": preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-dekomposisi.png"),
		"warna": Color("#8beedc"),
	},
	Pilar.PENGENALAN_POLA: {
		"papan": preload("papan-pengenalan-pola.png"),
		"ikon": preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-pengenalan-pola.png"),
		"warna": Color("#ffd189"),
	},
	Pilar.ABSTRAKSI: {
		"papan": preload("papan-abstraksi.png"),
		"ikon": preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-abstraksi.png"),
		"warna": Color("#d7aaff"),
	},
	Pilar.ALGORITMA: {
		"papan": preload("papan-algoritma.png"),
		"ikon": preload("res://Assets/Sprite/Objek/GerbangEmpatPilar/kunci-algoritma.png"),
		"warna": Color("#c8eea4"),
	},
}

@export var pilar: Pilar = Pilar.DEKOMPOSISI:
	set(nilai):
		pilar = nilai
		if is_node_ready():
			_atur_pilar()

@export var arah: Arah = Arah.KANAN:
	set(nilai):
		arah = nilai
		if is_node_ready():
			_tata_papan()

@export var kunci_tambahan: Texture2D:
	set(nilai):
		kunci_tambahan = nilai
		if is_node_ready():
			_tata_papan()


func _ready() -> void:
	_atur_pilar()
	_tata_papan()


func _atur_pilar() -> void:
	var desain: Dictionary = DESAIN[pilar]
	$Papan.texture = desain["papan"]
	$IkonKunci.texture = desain["ikon"]
	$Panah/Isi.color = desain["warna"]


func _tata_papan() -> void:
	var dua_kunci := kunci_tambahan != null
	var sisi_panah := -1.0 if arah == Arah.KIRI else 1.0
	var pusat_kunci := -38.0 * sisi_panah
	var jarak_dari_pusat := 70.0 if dua_kunci else 0.0

	$Papan.scale.x = 0.39 if dua_kunci else 0.28
	var ikon: TextureRect = $IkonKunci
	var ikon_tambahan: TextureRect = $IkonKunciTambahan
	ikon.position.x = pusat_kunci - jarak_dari_pusat - ikon.size.x * 0.5
	ikon_tambahan.position.x = pusat_kunci + jarak_dari_pusat - ikon_tambahan.size.x * 0.5
	ikon_tambahan.texture = kunci_tambahan
	ikon_tambahan.visible = dua_kunci
	$Panah.position.x = sisi_panah * (154.0 if dua_kunci else 101.0)
	$Panah.rotation_degrees = float(arah) * 90.0
