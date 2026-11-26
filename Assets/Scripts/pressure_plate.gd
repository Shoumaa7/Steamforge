@tool
extends Area2D
## Pelat tekan: diinjak sekali untuk membuka gerbang.
## `gerbang` = path ke node gate.gd utama; `gerbang_tambahan` = gerbang lain yang ikut terbuka bersamaan.
## Posisi node = permukaan tempat pelat menempel.

@export var gerbang: NodePath
@export var gerbang_tambahan: Array[NodePath] = []

var _ditekan: bool = false
var _turun: float = 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	var bentuk := CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(120.0, 34.0)
	bentuk.shape = kotak
	bentuk.position = Vector2(0.0, -17.0)
	add_child(bentuk)
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _ditekan or not body.is_in_group("player"):
		return
	_ditekan = true
	AudioManager.play_sfx("mechanism_stop", 0.0, 0.05)
	var t := create_tween()
	t.tween_method(_atur_turun, 0.0, 10.0, 0.2)
	var daftar_gerbang: Array[NodePath] = [gerbang]
	daftar_gerbang.append_array(gerbang_tambahan)
	var jumlah_terbuka: int = 0
	for jalur in daftar_gerbang:
		if jalur.is_empty():
			continue
		var target := get_node_or_null(jalur)
		if target and target.has_method("buka"):
			target.buka()
			jumlah_terbuka += 1
	var scene := get_tree().current_scene
	if scene.has_method("tampilkan_pesan"):
		if jumlah_terbuka > 1:
			scene.tampilkan_pesan("Pelat tertekan, %d gerbang terbuka!" % jumlah_terbuka)
		else:
			scene.tampilkan_pesan("Pelat tertekan, gerbang terbuka!")

func _atur_turun(nilai: float) -> void:
	_turun = nilai
	queue_redraw()

func _draw() -> void:
	var kuningan := Color(0.82, 0.58, 0.22)
	draw_rect(Rect2(-64.0, -10.0, 128.0, 10.0), Color(0.2, 0.17, 0.15))
	var warna := Color(0.3, 0.9, 0.6) if _ditekan else kuningan
	draw_rect(Rect2(-52.0, -22.0 + _turun, 104.0, 12.0), warna)
	draw_rect(Rect2(-52.0, -22.0 + _turun, 104.0, 4.0), warna.lightened(0.3))
