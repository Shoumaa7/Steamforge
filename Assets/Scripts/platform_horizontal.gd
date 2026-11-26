extends AnimatableBody2D

const MODE_PATROLI: int = 0
const MODE_INJAK: int = 1

@export_enum("Bolak-balik (Patroli)", "Saat Diinjak") var mode_gerak: int = MODE_PATROLI

@export_group("Pengaturan Gerak")
@export var kecepatan: float = 150.0 # Kecepatan gerak platform (piksel per detik)
@export_enum("Kiri:-1", "Kanan:1") var arah_awal: int = 1 # 1 = Kanan, -1 = Kiri
@export var waktu_jeda: float = 0.5 # Waktu tunggu berhenti sebelum berbalik arah (detik) - hanya mode Patroli

@export_group("Mode Saat Diinjak")
## Jika aktif, platform terus berjalan sampai menabrak walau pemain sudah turun.
## Jika mati, platform hanya berjalan selama pemain masih berdiri di atasnya.
@export var lanjut_setelah_turun: bool = false

@export_group("Batas Jarak (Isi 0 untuk otomatis mantul di Collision)")
@export var jarak_kiri: float = 0.0 # Jarak maksimal ke kiri dari titik awal (piksel)
@export var jarak_kanan: float = 0.0 # Jarak maksimal ke kanan dari titik awal (piksel)

var arah: int = 1
var sedang_jeda: bool = false
var posisi_awal_x: float = 0.0

# --- Mode Saat Diinjak ---
var _jumlah_injak: int = 0          # berapa banyak pemain yang sedang berdiri di platform
var _terpicu: bool = false          # pernah diinjak (dipakai jika lanjut_setelah_turun aktif)
var _sedang_terhenti: bool = false  # sudah berhenti karena menabrak / mencapai batas

func _ready() -> void:
	arah = arah_awal
	posisi_awal_x = global_position.x
	# Matikan sync_to_physics agar tidak bentrok dengan move_and_collide
	sync_to_physics = false
	if mode_gerak == MODE_INJAK:
		_buat_pendeteksi_injak()

func _physics_process(delta: float) -> void:
	if mode_gerak == MODE_INJAK:
		_proses_mode_injak(delta)
		return

	if sedang_jeda:
		return
	
	# Cek batas jarak kiri & kanan (hanya aktif jika nilainya diatur lebih dari 0 di Inspector)
	if arah == -1 and jarak_kiri > 0.0 and global_position.x <= posisi_awal_x - jarak_kiri:
		global_position.x = posisi_awal_x - jarak_kiri
		putar_balik()
		return
	elif arah == 1 and jarak_kanan > 0.0 and global_position.x >= posisi_awal_x + jarak_kanan:
		global_position.x = posisi_awal_x + jarak_kanan
		putar_balik()
		return
	
	# Hitung jarak gerak horizontal (sumbu X) di frame ini
	var gerakan = Vector2(arah * kecepatan * delta, 0)
	
	# Gerakkan platform dan cek apakah menabrak sesuatu
	var tabrakan = move_and_collide(gerakan)
	
	if tabrakan:
		var objek = tabrakan.get_collider()
		
		# Hanya balik arah jika menabrak Tileset / StaticBody2D (bukan Player, Musuh, atau Proyektil)
		if objek is TileMap or objek.is_class("TileMapLayer") or objek is StaticBody2D:
			# Pastikan tabrakan berasal dari sisi samping kiri/kanan (normal X)
			if abs(tabrakan.get_normal().x) > 0.5:
				putar_balik()
		else:
			# Jika menyentuh Player/Musuh dari samping, tetap lanjutkan sisa gerakan agar tidak macet
			global_position += tabrakan.get_remainder()

func putar_balik() -> void:
	sedang_jeda = true
	AudioManager.play_sfx_at("mechanism_stop", global_position, -8.0, 1600.0, 0.03)
	if waktu_jeda > 0.0:
		await get_tree().create_timer(waktu_jeda).timeout
	arah *= -1 # Balik arah (1 jadi -1, atau sebaliknya)
	sedang_jeda = false

# =====================================================================
# MODE "SAAT DIINJAK": diam sampai pemain berdiri di atasnya, lalu jalan
# ke arah_awal (kiri/kanan) dan berhenti saat menabrak collision tileset.
# =====================================================================

func _proses_mode_injak(delta: float) -> void:
	var boleh_jalan: bool = _jumlah_injak > 0 or (lanjut_setelah_turun and _terpicu)
	if not boleh_jalan:
		_sedang_terhenti = false
		_terpicu = false
		return

	# Batas jarak (opsional): berhenti, tidak berbalik
	if arah == -1 and jarak_kiri > 0.0 and global_position.x <= posisi_awal_x - jarak_kiri:
		global_position.x = posisi_awal_x - jarak_kiri
		_berhenti_di_ujung()
		return
	elif arah == 1 and jarak_kanan > 0.0 and global_position.x >= posisi_awal_x + jarak_kanan:
		global_position.x = posisi_awal_x + jarak_kanan
		_berhenti_di_ujung()
		return

	var tabrakan = move_and_collide(Vector2(arah * kecepatan * delta, 0.0))
	if tabrakan:
		var objek = tabrakan.get_collider()
		if objek is TileMap or objek.is_class("TileMapLayer") or objek is StaticBody2D:
			if abs(tabrakan.get_normal().x) > 0.5:
				_berhenti_di_ujung()
				return
		else:
			# Menyentuh Player/Musuh dari samping: lanjutkan sisa gerakan agar tidak macet
			global_position += tabrakan.get_remainder()
	_sedang_terhenti = false

func _berhenti_di_ujung() -> void:
	if not _sedang_terhenti:
		_sedang_terhenti = true
		AudioManager.play_sfx_at("mechanism_stop", global_position, -8.0, 1600.0, 0.03)
	# Sudah mentok: tidak perlu terus mencoba jalan bila pemain sudah turun
	if _jumlah_injak <= 0:
		_terpicu = false

# Area tipis tepat di permukaan atas platform untuk mendeteksi pemain yang berdiri di atasnya.
func _buat_pendeteksi_injak() -> void:
	var lebar: float = 300.0
	var tengah_x: float = 0.0
	var atas_y: float = -45.0
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is RectangleShape2D:
		var bentuk_asli := cs.shape as RectangleShape2D
		lebar = maxf(bentuk_asli.size.x - 8.0, 8.0)
		tengah_x = cs.position.x
		atas_y = cs.position.y - bentuk_asli.size.y * 0.5

	var area := Area2D.new()
	area.name = "DeteksiInjak"
	area.monitoring = true
	area.monitorable = false
	area.collision_layer = 0
	area.collision_mask = 0xFFFFFFFF
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(lebar, 14.0)
	var bentuk := CollisionShape2D.new()
	bentuk.shape = kotak
	bentuk.position = Vector2(tengah_x, atas_y - 3.0) # menutupi sekitar 10 px di atas s.d. 4 px di bawah permukaan
	area.add_child(bentuk)
	add_child(area)
	area.body_entered.connect(_on_injak_masuk)
	area.body_exited.connect(_on_injak_keluar)

func _on_injak_masuk(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_jumlah_injak += 1
	_terpicu = true

func _on_injak_keluar(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_jumlah_injak = maxi(_jumlah_injak - 1, 0)
