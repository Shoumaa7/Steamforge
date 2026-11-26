extends Control

@export var halaman: Array[Texture2D] = []

var _indeks := 0

@onready var _gambar: TextureRect = %Gambar
@onready var _nomor: Label = %Nomor
@onready var _sebelumnya: Button = %Sebelumnya
@onready var _berikutnya: Button = %Berikutnya


func _ready() -> void:
	_sebelumnya.pressed.connect(_ganti_halaman.bind(-1))
	_berikutnya.pressed.connect(_ganti_halaman.bind(1))
	_tampilkan_halaman()


func _ganti_halaman(langkah: int) -> void:
	_indeks = clampi(_indeks + langkah, 0, maxi(0, halaman.size() - 1))
	_tampilkan_halaman()


func _tampilkan_halaman() -> void:
	_gambar.texture = halaman[_indeks] if not halaman.is_empty() else null
	_nomor.text = "%d / %d" % [_indeks + 1, halaman.size()] if not halaman.is_empty() else ""
	_sebelumnya.disabled = _indeks == 0
	_berikutnya.disabled = _indeks >= halaman.size() - 1

