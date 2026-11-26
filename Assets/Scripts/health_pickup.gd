@tool
extends Area2D
## Tabung uap penyembuh. Jika `rahasia` aktif, ini hadiah ruang rahasia (gigi emas, HP pulih penuh).

@export var jumlah: int = 3
@export var rahasia: bool = false

var _waktu: float = 0.0
var _diambil: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	var bentuk := CollisionShape2D.new()
	var lingkaran := CircleShape2D.new()
	lingkaran.radius = 70.0
	bentuk.shape = lingkaran
	add_child(bentuk)
	if Engine.is_editor_hint():
		return
	_waktu = randf() * TAU

func _process(delta: float) -> void:
	_waktu += delta
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _diambil:
		return
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("heal"):
			# Tabung biasa tidak diambil saat HP penuh.
			if not rahasia and body.current_hp >= body.max_hp:
				continue
			_ambil(body)
			return

func _ambil(pemain: Node) -> void:
	_diambil = true
	pemain.heal(jumlah)
	var scene := get_tree().current_scene
	if rahasia:
		AudioManager.play_sfx("success", 0.0)
		GameState.rahasia_ditemukan += 1
		if scene.has_method("tampilkan_pesan"):
			scene.tampilkan_pesan("RUANG RAHASIA DITEMUKAN!  HP pulih penuh", 3.2)
	else:
		AudioManager.play_sfx("success", -10.0)
		if scene.has_method("tampilkan_pesan"):
			scene.tampilkan_pesan("Uap penyembuh  +%d HP" % jumlah)
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "scale", Vector2(1.6, 1.6), 0.25)
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.chain().tween_callback(queue_free)

func _draw() -> void:
	var naik := sin(_waktu * 2.5) * 6.0
	if rahasia:
		_gambar_gigi(Vector2(0.0, naik))
		return
	var tengah := Vector2(0.0, naik)
	draw_circle(tengah, 54.0, Color(0.4, 1.0, 0.9, 0.12 + 0.05 * sin(_waktu * 3.0)))
	# Tabung
	draw_rect(Rect2(tengah.x - 18.0, tengah.y - 28.0, 36.0, 56.0), Color(0.18, 0.5, 0.5))
	draw_rect(Rect2(tengah.x - 14.0, tengah.y - 24.0, 28.0, 48.0), Color(0.35, 0.9, 0.85, 0.9))
	draw_rect(Rect2(tengah.x - 22.0, tengah.y - 34.0, 44.0, 8.0), Color(0.82, 0.58, 0.22))
	draw_rect(Rect2(tengah.x - 22.0, tengah.y + 26.0, 44.0, 8.0), Color(0.82, 0.58, 0.22))
	# Tanda tambah
	draw_rect(Rect2(tengah.x - 3.0, tengah.y - 14.0, 6.0, 28.0), Color.WHITE)
	draw_rect(Rect2(tengah.x - 14.0, tengah.y - 3.0, 28.0, 6.0), Color.WHITE)

func _gambar_gigi(tengah: Vector2) -> void:
	draw_circle(tengah, 90.0, Color(1.0, 0.8, 0.3, 0.14 + 0.06 * sin(_waktu * 3.0)))
	var titik := PackedVector2Array()
	var gigi := 12
	for i in gigi * 2:
		var sudut := TAU * float(i) / float(gigi * 2) + _waktu * 0.8
		var r := 54.0 if i % 2 == 0 else 40.0
		titik.append(tengah + Vector2(cos(sudut), sin(sudut)) * r)
	draw_colored_polygon(titik, Color(0.95, 0.72, 0.2))
	draw_circle(tengah, 26.0, Color(0.25, 0.18, 0.08))
	draw_circle(tengah, 16.0, Color(1.0, 0.9, 0.5))
