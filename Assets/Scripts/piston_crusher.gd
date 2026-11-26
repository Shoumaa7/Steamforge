@tool
extends Area2D
## Piston penghancur: kepala logam menghantam turun dari atas secara berkala dan melukai yang ada di bawahnya.
## Siklus: terangkat (diam) -> peringatan (lampu merah, bergetar) -> hantam turun -> tertahan -> naik lagi.
## Posisi node = permukaan tanah tepat di bawah piston.

@export var tinggi_naik: float = 380.0     # jarak dasar kepala ke tanah saat terangkat
@export var lebar: float = 120.0
@export var tinggi_kepala: float = 90.0
@export var jeda: float = 2.0
@export var peringatan: float = 0.7
@export var waktu_turun: float = 0.1
@export var waktu_tahan: float = 0.45
@export var waktu_naik: float = 0.9
@export var fase: float = 0.0              # geser waktu agar beberapa piston tidak serempak
@export var damage: int = 1

var _waktu: float = 0.0
var _celah: float = 0.0   # jarak dasar kepala ke tanah saat ini
var _status: int = 0      # 0 terangkat, 1 peringatan, 2 menghantam, 3 tertahan, 4 naik
var _bentuk: CollisionShape2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	z_index = 1
	_celah = tinggi_naik
	_bentuk = CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(lebar, tinggi_kepala)
	_bentuk.shape = kotak
	_bentuk.position = Vector2(0.0, -(_celah + tinggi_kepala / 2.0))
	add_child(_bentuk)
	_waktu = fase

func _process(_delta: float) -> void:
	queue_redraw()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_waktu += delta
	var batas_peringatan: float = jeda + peringatan
	var batas_turun: float = batas_peringatan + waktu_turun
	var batas_tahan: float = batas_turun + waktu_tahan
	var siklus: float = batas_tahan + waktu_naik
	var t: float = fmod(_waktu, siklus)
	var baru: int = 0
	if t < jeda:
		_celah = tinggi_naik
	elif t < batas_peringatan:
		baru = 1
		_celah = tinggi_naik + randf_range(-3.0, 3.0)
	elif t < batas_turun:
		baru = 2
		var k: float = (t - batas_peringatan) / waktu_turun
		_celah = lerpf(tinggi_naik, 0.0, k * k)
	elif t < batas_tahan:
		baru = 3
		_celah = 0.0
	else:
		baru = 4
		var k2: float = (t - batas_tahan) / waktu_naik
		_celah = lerpf(0.0, tinggi_naik, smoothstep(0.0, 1.0, k2))
	if baru != _status:
		_status = baru
		if baru == 2:
			AudioManager.play_sfx_at("mechanism_stop", global_position, 0.0, 2200.0, 0.03)
	_bentuk.position = Vector2(0.0, -(_celah + tinggi_kepala / 2.0))
	if _status == 2 or _status == 3 or (_status == 4 and _celah < tinggi_kepala * 0.5):
		_lukai()

func _lukai() -> void:
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			var arah: float = signf(body.global_position.x - global_position.x)
			if arah == 0.0:
				arah = 1.0
			body.take_damage(damage, arah)

func _draw() -> void:
	var kuningan := Color(0.74, 0.5, 0.2)
	var logam := Color(0.2, 0.18, 0.17)
	var atas: float = -(_celah + tinggi_kepala)
	# Plat dasar di tanah
	draw_rect(Rect2(-lebar / 2.0 - 10.0, -8.0, lebar + 20.0, 8.0), logam)
	# Batang piston memanjang ke atas
	draw_rect(Rect2(-14.0, atas - 900.0, 28.0, 900.0), logam.lightened(0.12))
	# Kepala piston
	draw_rect(Rect2(-lebar / 2.0, atas, lebar, tinggi_kepala), logam)
	draw_rect(Rect2(-lebar / 2.0, atas, lebar, 10.0), kuningan)
	# Belang bahaya di dasar kepala
	var jumlah: int = int(lebar / 20.0)
	for i in jumlah:
		var warna := Color(0.95, 0.75, 0.15) if i % 2 == 0 else Color(0.1, 0.1, 0.1)
		draw_rect(Rect2(-lebar / 2.0 + i * 20.0, atas + tinggi_kepala - 14.0, 20.0, 14.0), warna)
	# Lampu peringatan
	var lampu := Color(1.0, 0.2, 0.1, 1.0 if _status == 1 else 0.25)
	draw_circle(Vector2(0.0, atas + tinggi_kepala * 0.45), 10.0, lampu)
	if _status == 1:
		draw_rect(Rect2(-lebar / 2.0, -4.0, lebar, 4.0), Color(1.0, 0.3, 0.1, 0.55))
	if Engine.is_editor_hint():
		draw_rect(Rect2(-lebar / 2.0, -(tinggi_naik + tinggi_kepala), lebar, tinggi_naik + tinggi_kepala), Color(1.0, 0.3, 0.2, 0.1))
