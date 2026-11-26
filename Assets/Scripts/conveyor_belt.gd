@tool
extends StaticBody2D
## Sabuk berjalan: pemain yang berdiri di atasnya ikut terdorong searah sabuk.
## Posisi node = permukaan tanah tempat sabuk menempel (titik tengah sabuk).

@export var lebar: float = 600.0
@export var kecepatan: float = 120.0   # positif = ke kanan, negatif = ke kiri (piksel per detik)
@export var tebal: float = 24.0        # tinggi sabuk dari tanah; ujungnya landai agar bisa dinaiki

var _geser: float = 0.0

func _ready() -> void:
	z_index = 1
	constant_linear_velocity = Vector2(kecepatan, 0.0)
	var poligon := CollisionPolygon2D.new()
	poligon.polygon = _bentuk_badan()
	add_child(poligon)

func _bentuk_badan() -> PackedVector2Array:
	var landai: float = tebal * 2.0
	return PackedVector2Array([
		Vector2(-lebar / 2.0, 0.0),
		Vector2(-lebar / 2.0 + landai, -tebal),
		Vector2(lebar / 2.0 - landai, -tebal),
		Vector2(lebar / 2.0, 0.0)])

func _process(delta: float) -> void:
	_geser = fposmod(_geser + kecepatan * delta, 36.0)
	queue_redraw()

func _draw() -> void:
	var kuningan := Color(0.82, 0.58, 0.22)
	var landai: float = tebal * 2.0
	draw_colored_polygon(_bentuk_badan(), Color(0.13, 0.12, 0.12))
	draw_line(Vector2(-lebar / 2.0 + landai, -tebal), Vector2(lebar / 2.0 - landai, -tebal), kuningan, 4.0)
	# Roda penggerak di kedua ujung
	for sisi in [-1.0, 1.0]:
		var pusat := Vector2(sisi * (lebar / 2.0 - landai * 0.5), -tebal * 0.5)
		draw_circle(pusat, tebal * 0.5, kuningan.darkened(0.35))
		draw_circle(pusat, tebal * 0.18, Color(0.1, 0.09, 0.09))
	# Tanda panah yang bergeser searah sabuk
	var arah: float = signf(kecepatan)
	if arah == 0.0:
		arah = 1.0
	var x_awal: float = -lebar / 2.0 + landai
	var x_akhir: float = lebar / 2.0 - landai
	var x: float = x_awal + _geser
	while x < x_akhir - 8.0:
		var garis := PackedVector2Array([
			Vector2(x - 6.0 * arah, -tebal + 5.0),
			Vector2(x, -tebal * 0.5),
			Vector2(x - 6.0 * arah, -5.0)])
		draw_polyline(garis, kuningan.lightened(0.2), 3.0)
		x += 36.0
