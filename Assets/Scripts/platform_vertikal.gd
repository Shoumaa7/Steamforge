extends AnimatableBody2D

@export var kecepatan: float = 150.0 # Kecepatan gerak platform (piksel per detik)
@export var arah_awal: int = -1 # -1 = Atas (Naik), 1 = Bawah (Turun)
@export var waktu_jeda: float = 0.5 # Jeda berhenti sebelum berbalik arah (detik)

@export_group("Batas Jarak (Isi 0 jika hanya ingin mantul di Tileset)")
@export var jarak_naik: float = 0.0 # Jarak maksimal naik dari posisi awal (piksel)
@export var jarak_turun: float = 0.0 # Jarak maksimal turun dari posisi awal (piksel)

var arah: int = -1
var sedang_jeda: bool = false
var posisi_awal_y: float = 0.0

func _ready() -> void:
	arah = arah_awal
	posisi_awal_y = global_position.y
	# Matikan sync_to_physics agar tidak bentrok dengan move_and_collide
	sync_to_physics = false

func _physics_process(delta: float) -> void:
	if sedang_jeda:
		return
	
	# Cek batas jarak naik & turun (hanya aktif jika nilainya diatur lebih dari 0)
	if arah == -1 and jarak_naik > 0.0 and global_position.y <= posisi_awal_y - jarak_naik:
		global_position.y = posisi_awal_y - jarak_naik
		putar_balik()
		return
	elif arah == 1 and jarak_turun > 0.0 and global_position.y >= posisi_awal_y + jarak_turun:
		global_position.y = posisi_awal_y + jarak_turun
		putar_balik()
		return
	
	# Hitung jarak gerak vertikal (sumbu Y) di frame ini
	var gerakan = Vector2(0, arah * kecepatan * delta)
	
	# Gerakkan platform dan cek apakah menabrak sesuatu
	var tabrakan = move_and_collide(gerakan)
	
	if tabrakan:
		var objek = tabrakan.get_collider()
		
		# Hanya balik arah jika yang ditabrak adalah Tileset (TileMap / TileMapLayer)
		if objek is TileMap or objek.is_class("TileMapLayer"):
			# Hanya balik arah jika menabrak dari sisi atas atau bawah (normal Y tidak nol)
			if abs(tabrakan.get_normal().y) > 0.5:
				putar_balik()
		else:
			# Jika menabrak Player, Musuh, atau Proyektil, tetap paksa bergerak 
			# agar platform tidak macet/berhenti saat ditumpangi Player
			global_position += tabrakan.get_remainder()

func putar_balik() -> void:
	sedang_jeda = true
	AudioManager.play_sfx_at("mechanism_stop", global_position, -8.0, 1600.0, 0.03)
	await get_tree().create_timer(waktu_jeda).timeout
	arah *= -1 # Balik arah (-1 jadi 1, atau sebaliknya)
	sedang_jeda = false
