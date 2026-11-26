extends "res://Assets/Scripts/Prototipe/prototipe_dasar.gd"
## PROTOTIPE 1 - JEMBATAN RUSAK  (pilar: DEKOMPOSISI)
## Jembatan di ujung level kehilangan 4 panel. Tiap panel ada di ruang berbeda,
## dengan tantangan kecilnya sendiri:
##   Ruang 1 - melompat antar platform   | Ruang 2 - menghindari semburan uap
##   Ruang 3 - mengangkat balok (tombol F) untuk memanjat tembok | Ruang 4 - pelat tekan membuka gerbang
## Setiap panel yang didapat otomatis terpasang di jembatan.

const JUMLAH_PANEL := 4
const LEBAR_SLOT := 250.0
const X_JEMBATAN := 8500.0
const UKURAN_BALOK := 130.0

var _panel_terkumpul: int = 0
var _slot_terisi: int = 0
var _slot: Array[StaticBody2D] = []
var _hantu: Array[ColorRect] = []
var _balok: StaticBody2D
var _balok_dibawa: bool = false

func _bangun() -> void:
	judul = "PROTOTIPE 1 - JEMBATAN RUSAK  (Dekomposisi)"
	buat_lantai(-900.0, 1000.0)
	buat_lantai(3050.0, X_JEMBATAN)
	buat_lantai(X_JEMBATAN + JUMLAH_PANEL * LEBAR_SLOT, 10900.0)
	buat_checkpoint(800.0)
	buat_checkpoint(3250.0)
	buat_checkpoint(5250.0)
	buat_checkpoint(7000.0)

	buat_teks("Jembatan di ujung rusak: %d panel hilang.\nCari tiap panel di Ruang 1 sampai 4." % JUMLAH_PANEL, Vector2(-100.0, -150.0), 28, Color(0.95, 0.92, 0.8), 1000.0)
	buat_teks("RUANG 1 - LOMPAT", Vector2(2000.0, -150.0))
	buat_teks("RUANG 2 - HINDARI UAP", Vector2(4300.0, -150.0))
	buat_teks("RUANG 3 - ANGKAT BALOK", Vector2(6000.0, -150.0))
	buat_teks("RUANG 4 - PELAT & GERBANG", Vector2(7850.0, -150.0))

	_bangun_ruang1()
	_bangun_ruang2()
	_bangun_ruang3()
	_bangun_ruang4()
	_bangun_jembatan()
	_perbarui_status()

# ------------------------------------------------------------ RUANG-RUANG

func _bangun_ruang1() -> void:
	# platform melayang di atas jurang: (kiri, kanan, permukaan atas)
	for p: Vector3 in [Vector3(1250.0, 1450.0, 340.0), Vector3(1700.0, 1900.0, 260.0),
			Vector3(2150.0, 2350.0, 190.0), Vector3(2600.0, 2800.0, 260.0)]:
		buat_blok(p.x, p.y, p.z, p.z + 40.0)
	_buat_panel(Vector2(2250.0, 190.0 - 70.0))

func _bangun_ruang2() -> void:
	var uap := load("res://Assets/Scenes/Mekanik/steam_vent.tscn") as PackedScene
	for i in 3:
		var v := uap.instantiate() as Area2D
		v.position = Vector2(3700.0 + i * 450.0, LANTAI_Y)
		v.set("fase", i * 1.4)   # diselang agar tidak menyembur serempak
		add_child(v)
	_buat_panel(Vector2(4950.0, LANTAI_Y - 80.0))

func _bangun_ruang3() -> void:
	# Tembok setinggi 300 px (lompatan pemain hanya ~200 px): perlu balok sebagai tangga.
	buat_blok(6100.0, 6600.0, 100.0, LANTAI_Y + 100.0)
	_balok = buat_blok(5550.0 - UKURAN_BALOK / 2.0, 5550.0 + UKURAN_BALOK / 2.0,
			LANTAI_Y - UKURAN_BALOK, LANTAI_Y, Color(0.36, 0.24, 0.12))
	buat_teks("BALOK", Vector2(5550.0, LANTAI_Y - UKURAN_BALOK - 50.0), 24, Color(1.0, 0.82, 0.4), 200.0)
	_buat_panel(Vector2(6350.0, 100.0 - 70.0))

func _bangun_ruang4() -> void:
	buat_blok(7300.0, 7600.0, 260.0, LANTAI_Y)   # undakan untuk pelat tekan
	var pelat := Area2D.new()
	pelat.set_script(load("res://Assets/Scripts/pressure_plate.gd"))
	pelat.position = Vector2(7450.0, 260.0)
	pelat.set("gerbang", NodePath("../Gerbang"))
	add_child(pelat)
	var gerbang := StaticBody2D.new()
	gerbang.set_script(load("res://Assets/Scripts/gate.gd"))
	gerbang.name = "Gerbang"
	gerbang.position = Vector2(8000.0, LANTAI_Y)
	add_child(gerbang)
	_buat_panel(Vector2(8280.0, LANTAI_Y - 80.0))

# ------------------------------------------------------------ JEMBATAN & PANEL

func _bangun_jembatan() -> void:
	for i in JUMLAH_PANEL:
		var kiri := X_JEMBATAN + i * LEBAR_SLOT
		var slot := buat_blok(kiri, kiri + LEBAR_SLOT, LANTAI_Y, LANTAI_Y + 36.0, KUNINGAN.darkened(0.35))
		slot.visible = false
		(slot.get_child(0) as CollisionShape2D).set_deferred("disabled", true)
		_slot.append(slot)
		_hantu.append(buat_kotak(kiri + 8.0, kiri + LEBAR_SLOT - 8.0, LANTAI_Y, LANTAI_Y + 36.0, Color(1.0, 0.8, 0.4, 0.2)))
	buat_area(Vector2(X_JEMBATAN + JUMLAH_PANEL * LEBAR_SLOT + 500.0, LANTAI_Y - 300.0), Vector2(100.0, 700.0), func() -> void:
		tampilkan_pesan("Jembatan selesai! Masalah besar = 4 bagian kecil.", 5.0))
	buat_teks("SELESAI", Vector2(X_JEMBATAN + JUMLAH_PANEL * LEBAR_SLOT + 500.0, 120.0), 36, Color(0.5, 1.0, 0.8), 400.0)

func _buat_panel(pos: Vector2) -> void:
	var node := Node2D.new()
	node.position = pos
	var badan := ColorRect.new()
	badan.size = Vector2(110.0, 60.0)
	badan.position = -badan.size / 2.0
	badan.color = KUNINGAN
	badan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(badan)
	var kilap := ColorRect.new()
	kilap.size = Vector2(110.0, 10.0)
	kilap.position = badan.position
	kilap.color = KUNINGAN.lightened(0.4)
	kilap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(kilap)
	add_child(node)
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "position:y", pos.y - 14.0, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "position:y", pos.y, 0.7).set_trans(Tween.TRANS_SINE)
	buat_area(pos, Vector2(140.0, 140.0), _ambil_panel.bind(node))

func _ambil_panel(node: Node2D) -> void:
	if node.has_meta(&"diambil"):
		return
	node.set_meta(&"diambil", true)
	_panel_terkumpul += 1
	AudioManager.play_sfx("success", -7.0)
	tampilkan_pesan("Panel %d/%d didapat!" % [_panel_terkumpul, JUMLAH_PANEL])
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector2.ZERO, 0.25)
	tw.tween_callback(node.queue_free)
	_perbarui_status()
	_isi_jembatan()

func _isi_jembatan() -> void:
	var tunda := 0.0
	while _slot_terisi < mini(_panel_terkumpul, JUMLAH_PANEL):
		var slot := _slot[_slot_terisi]
		var hantu := _hantu[_slot_terisi]
		_slot_terisi += 1
		slot.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(tunda)
		tw.tween_callback(func() -> void:
			slot.visible = true
			hantu.visible = false
			(slot.get_child(0) as CollisionShape2D).set_deferred("disabled", false))
		tw.tween_property(slot, "modulate:a", 1.0, 0.25)
		tunda += 0.25

func _perbarui_status() -> void:
	atur_status("Panel jembatan terkumpul: %d / %d" % [_panel_terkumpul, JUMLAH_PANEL])

# ------------------------------------------------------------ BALOK (ANGKAT / TARUH)

func _proses_prototipe(_delta: float) -> void:
	var pusat := pusat_pemain()
	if _balok_dibawa:
		_balok.global_position = pusat + Vector2(0.0, -244.0)   # tepat di atas kepala
		atur_aksi("F: taruh balok")
	else:
		var selisih := _balok.global_position - pusat
		var dekat := absf(selisih.x) < 230.0 and absf(selisih.y) < 260.0
		atur_aksi("F: angkat balok" if dekat else "")
		if dekat and Input.is_action_just_pressed("interaksi"):
			_balok_dibawa = true
			(_balok.get_child(0) as CollisionShape2D).set_deferred("disabled", true)
		return
	if Input.is_action_just_pressed("interaksi"):
		_taruh_balok(pusat)

func _taruh_balok(pusat: Vector2) -> void:
	if not pemain.is_on_floor() or absf(kaki_pemain_y() - LANTAI_Y) > 6.0:
		tampilkan_pesan("Taruh balok di tanah, bukan di atas platform.")
		return
	var sprite := pemain.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var arah := -1.0 if sprite.flip_h else 1.0
	var target := Vector2(pusat.x + arah * (UKURAN_BALOK + 124.0) / 2.0, LANTAI_Y - UKURAN_BALOK / 2.0)
	if not _ruang_bebas(target):
		tampilkan_pesan("Tidak ada ruang untuk menaruh balok di sini.")
		return
	_balok.global_position = target
	(_balok.get_child(0) as CollisionShape2D).set_deferred("disabled", false)
	_balok_dibawa = false

func _ruang_bebas(pusat_blok: Vector2) -> bool:
	var bentuk := RectangleShape2D.new()
	bentuk.size = Vector2(UKURAN_BALOK - 6.0, UKURAN_BALOK - 6.0)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = bentuk
	q.transform = Transform2D(0.0, pusat_blok)
	q.collision_mask = 1
	q.exclude = [pemain.get_rid(), _balok.get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()
