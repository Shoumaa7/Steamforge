extends Area2D
## Ventilasi uap berpola. `pola` adalah deret langkah: "1" = menyembur, "0" = diam.
## Tiap langkah yang menyembur: peringatan (aman) -> semburan (melukai) -> jeda (aman).
## Semua ventilasi memakai `mulai_ms` yang sama supaya polanya serempak.
## Posisi node = permukaan tanah tempat ventilasi menempel.

@export var pola: String = "100"
@export var durasi_langkah: float = 1.6
@export var peringatan: float = 0.5
@export var semburan: float = 0.6
@export var tinggi: float = 260.0
@export var lebar_zona: float = 96.0
@export var damage: int = 1
@export var mulai_ms: int = 0
@export var skala: float = 0.7

const TEX_PELONTAR := "res://Assets/Sprite/Objek/pelontar-uap.png"
const PUNCAK_PELONTAR := 36.0

var _status: int = 0   # 0 diam, 1 peringatan, 2 semprot
var _sprite: Sprite2D
var _uap_kecil: CPUParticles2D
var _uap_besar: CPUParticles2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	z_index = 1
	_pasang_sprite()
	var bentuk := CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(lebar_zona, tinggi)
	bentuk.shape = kotak
	bentuk.position = Vector2(0.0, -tinggi / 2.0)
	add_child(bentuk)
	_uap_kecil = _buat_partikel(8, 120.0, 0.5, 0.7)
	_uap_besar = _buat_partikel(28, tinggi / 0.55, 0.6, 1.5)

func _pasang_sprite() -> void:
	if not ResourceLoader.exists(TEX_PELONTAR):
		return
	var tex := load(TEX_PELONTAR) as Texture2D
	if tex == null:
		return
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.centered = false
	_sprite.offset = Vector2(-80.0, -92.0)
	_sprite.scale = Vector2.ONE * skala
	add_child(_sprite)

func _physics_process(_delta: float) -> void:
	var t := float(Time.get_ticks_msec() - mulai_ms) / 1000.0
	var panjang := maxi(pola.length(), 1)
	var langkah := int(floor(t / durasi_langkah))
	var detik_langkah := fposmod(t, durasi_langkah)
	var baru := 0
	if pola.substr(langkah % panjang, 1) == "1":
		if detik_langkah < peringatan:
			baru = 1
		elif detik_langkah < peringatan + semburan:
			baru = 2
	if baru != _status:
		_ganti_status(baru)
	if _status == 2:
		_lukai()

func _ganti_status(baru: int) -> void:
	_status = baru
	if _sprite:
		_sprite.modulate = Color(1.3, 0.85, 0.65) if baru == 1 else Color.WHITE
	_uap_kecil.emitting = (baru == 1)
	_uap_besar.emitting = (baru == 2)
	if baru == 2:
		AudioManager.play_sfx_at("steam_cannon", global_position, -9.0, 1800.0)
	queue_redraw()

func _lukai() -> void:
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			var arah := signf(body.global_position.x - global_position.x)
			if arah == 0.0:
				arah = 1.0
			body.take_damage(damage, arah)

func _buat_partikel(jumlah: int, kecepatan: float, umur: float, ukuran: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = jumlah
	p.lifetime = umur
	p.emitting = false
	p.direction = Vector2.UP
	p.spread = 12.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = kecepatan * 0.8
	p.initial_velocity_max = kecepatan
	p.scale_amount_min = ukuran * 0.6
	p.scale_amount_max = ukuran
	p.position = Vector2(0.0, -PUNCAK_PELONTAR if _sprite else -30.0)
	p.texture = _tekstur_kabut()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(0.92, 0.96, 1.0, 0.7), Color(1, 1, 1, 0.0)])
	p.color_ramp = g
	add_child(p)
	return p

func _tekstur_kabut() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t

func _draw() -> void:
	if _sprite:
		if _status == 1:
			draw_circle(Vector2(0.0, -PUNCAK_PELONTAR - 6.0), 20.0, Color(1.0, 0.5, 0.15, 0.45))
	else:
		var kuningan := Color(0.74, 0.5, 0.2)
		draw_rect(Rect2(-42.0, -10.0, 84.0, 10.0), Color(0.2, 0.17, 0.15))
		draw_rect(Rect2(-28.0, -26.0, 56.0, 18.0), kuningan)
		draw_rect(Rect2(-34.0, -32.0, 68.0, 8.0), kuningan.lightened(0.15))
		draw_rect(Rect2(-18.0, -34.0, 36.0, 4.0), Color(0.05, 0.05, 0.06))
		if _status == 1:
			draw_circle(Vector2(0.0, -32.0), 18.0, Color(1.0, 0.5, 0.15, 0.55))
