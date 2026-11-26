@tool
extends Node2D
## Membangun bagian TAMBAHAN Area 1-1 dari kode memakai tileset area1.tres:
##   1. Jalur lanjutan (tile x=238..352) setelah gerbang lama.
##   2. Ruang rahasia di atas tebing kiri awal level.
## Satuan koordinat = tile (1 tile = 128 px). Ubah angka di _bangun_*() untuk mengubah bentuknya.

const TILESET: TileSet = preload("res://Assets/Sprite/TileSets/Area1/area1.tres")
const SRC_BESI := 0     # Riveted Iron Isles (padat)
const SRC_BOILER := 1   # Boiler Hull Blocks (dekor)
const SRC_RANGKA := 3   # Truss Girder Scaffold
const SRC_AIR := 4      # Air beranimasi
const FLIP_H := 4096
const FLIP_V := 8192

var _latar: TileMapLayer
var _dekor: TileMapLayer
var _tanah: TileMapLayer
var _dek: TileMapLayer
var _air: TileMapLayer

func _ready() -> void:
	# Bersihkan sisa lapisan (penting di editor saat skrip dimuat ulang).
	for anak in get_children():
		remove_child(anak)
		anak.queue_free()
	# Urutan = urutan gambar (semua z=0 kecuali dek & air, sama seperti layer lama).
	_latar = _buat_lapisan("Latar", 0, Vector2.ZERO, false)
	_dekor = _buat_lapisan("Dekor", 0, Vector2.ZERO, false)
	_tanah = _buat_lapisan("Tanah", 0, Vector2.ZERO, true)
	_dek = _buat_lapisan("Dek", 2, Vector2(0.0, 8.78), true)
	_air = _buat_lapisan("Air", 2, Vector2.ZERO, false)
	_bangun_lanjutan()
	_bangun_ruang_rahasia()

func _buat_lapisan(nama: String, z: int, offset: Vector2, tabrakan: bool) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = nama
	l.tile_set = TILESET
	l.z_index = z
	l.position = offset
	l.collision_enabled = tabrakan
	add_child(l)
	return l

# ------------------------------------------------------------------ BAGIAN 1
func _bangun_lanjutan() -> void:
	# Tanah padat (permukaan y=2, isi sampai baris 12). Kolom 238 = ujung tanah lama,
	# dilukis ulang sebagai bagian dalam supaya tidak ada sambungan tepi.
	var tanah := {}
	_persegi(tanah, 238, 250, 2, 12)   # plaza masuk
	_persegi(tanah, 273, 288, 2, 12)   # pulau 1 (uap)
	_persegi(tanah, 301, 318, 2, 12)   # pulau 2 (bounce pad + dek atas)
	_persegi(tanah, 329, 352, 2, 12)   # plaza akhir (gerbang + finish)
	_lukis_panel(_tanah, SRC_BESI, tanah, 238)

	# Air di bawah celah
	_lukis_air(251, 272)
	_lukis_air(289, 300)
	_lukis_air(319, 328)

	# Dek jembatan truss di atas pulau 2, dengan tiang penyangga
	_lukis_jembatan(305, 316, -2)
	_lukis_tiang(305, -1, 1)
	_lukis_tiang(316, -1, 1)

	# Dek logam kecil tempat pelat tekan
	_lukis_dek_logam(337, 341, -1)
	_lukis_tiang(337, 0, 1)
	_lukis_tiang(341, 0, 1)

# ------------------------------------------------------------------ BAGIAN 2
func _bangun_ruang_rahasia() -> void:
	# Ruang di atas tebing kiri (permukaan lantai = y=-10). Sisi kanan terbuka sebagai pintu masuk.
	var padat := {}
	_persegi(padat, -27, -17, -15, -14)   # langit-langit 2 tile
	_persegi(padat, -27, -26, -13, -11)   # dinding kiri
	_lukis_panel(_tanah, SRC_BESI, padat)

	# Latar dinding dalam ruangan (panel Boiler)
	var latar := {}
	_persegi(latar, -25, -17, -13, -11)
	_lukis_panel(_latar, SRC_BOILER, latar)

	# Tangki ketel 4x3 sebagai dekor tengah (pola "Ketel ganda")
	for baris in 3:
		for kolom in 4:
			_dekor.set_cell(Vector2i(-24 + kolom, -13 + baris), SRC_BOILER, Vector2i(3 + kolom, 5 + baris))

# ------------------------------------------------------------------ PELUKIS
func _persegi(sel: Dictionary, x0: int, x1: int, y0: int, y1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			sel[Vector2i(x, y)] = true

# Panel 3x3: pilih tile tepi/tengah berdasarkan ada-tidaknya tetangga.
func _lukis_panel(layer: TileMapLayer, src: int, sel: Dictionary, kolom_sambung: int = 1000000) -> void:
	for c in sel.keys():
		var kiri := not sel.has(c + Vector2i.LEFT)
		var kanan := not sel.has(c + Vector2i.RIGHT)
		var atas := not sel.has(c + Vector2i.UP)
		var bawah := not sel.has(c + Vector2i.DOWN)
		var ax := 0 if kiri else (2 if kanan else 1)
		var ay := 0 if atas else (2 if bawah else 1)
		if c.x == kolom_sambung:
			ax = 1
		layer.set_cell(c, src, Vector2i(ax, ay))

# Air: pola 4 tile berulang (permukaan + isi), meniru pola air di tileset.
func _lukis_air(x0: int, x1: int, y_atas: int = 5, y_bawah: int = 12) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y_atas, y_bawah + 1):
			var r := y - y_atas
			var m := posmod(x, 4)
			var ax := 0 if (m == 0 or m == 3) else 1
			var ay := 0 if r == 0 else 1
			var alt := 0
			if m >= 2:
				alt |= FLIP_H
			if r > 0 and r % 2 == 0:
				alt |= FLIP_V
			_air.set_cell(Vector2i(x, y), SRC_AIR, Vector2i(ax, ay), alt)

# Jembatan truss: ujung kiri (0,4), tengah (1,4), ujung kanan (2,4).
func _lukis_jembatan(x0: int, x1: int, y: int) -> void:
	for x in range(x0, x1 + 1):
		var ax := 0 if x == x0 else (2 if x == x1 else 1)
		_dek.set_cell(Vector2i(x, y), SRC_RANGKA, Vector2i(ax, 4))

# Dek logam "ventilasi": atas (0..3,4), bawah dekor (0..2,5).
func _lukis_dek_logam(x0: int, x1: int, y: int) -> void:
	for x in range(x0, x1 + 1):
		var i := x - x0
		var ax := 0 if i == 0 else (3 if x == x1 else (1 if i % 2 == 1 else 2))
		_dek.set_cell(Vector2i(x, y), SRC_BESI, Vector2i(ax, 4))
	for i in range(0, mini(3, x1 - x0 + 1)):
		_dek.set_cell(Vector2i(x0 + i, y + 1), SRC_BESI, Vector2i(i, 5))

# Tiang penyangga dekor: atas (7,4), tengah (7,5), bawah (7,6).
func _lukis_tiang(x: int, y0: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		var ay := 4 if y == y0 else (6 if y == y1 else 5)
		_dekor.set_cell(Vector2i(x, y), SRC_RANGKA, Vector2i(7, ay))
