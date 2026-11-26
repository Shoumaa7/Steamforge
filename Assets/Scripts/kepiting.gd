extends CharacterBody2D

const PICKUP_ITEM := preload("res://Assets/Item/Pickup/pickup_item.gd")

# Pilihan Mode dan Arah di Inspector
enum ModeKepiting { ROAMING, TOWER }
enum ArahTower { KIRI = -1, KANAN = 1 }

@export_group("Pengaturan Mode")
@export var mode: ModeKepiting = ModeKepiting.ROAMING # Default: Roaming
@export var arah_hadap_tower: ArahTower = ArahTower.KIRI # Arah hadap khusus Mode Tower
@export var tower_shoot_interval: float = 3.0 # Frekuensi menembak saat Mode Tower (detik)
@export var tower_butuh_deteksi_player: bool = false # Jika false, Tower menembak terus tanpa peduli ada Player atau tidak

@export_group("Status Musuh")
@export_range(1, 999) var max_hp: int = 3 # HP kepiting. Kalah saat HP habis (jumlah pukulan = HP / damage tombak player)

@export_group("Drop")
@export var drop_item_konsumsi := true
@export var drop_serpihan_kepiting := true

@export_group("Pergerakan & Fisik (Mode Roaming)")
@export var speed: float = 50.0
@export var patrol_distance: float = 400.0 # Jarak jalan ke kiri/kanan dari titik awal
@export var contact_damage: int = 1 # Damage saat Player menyentuh kepiting
@export var skala_tambahan: float = 1.2 # Pembesaran badan kepiting dari ukuran di scene
@export var offset_kaki_lokal: float = 106.0 # Jarak origin ke telapak kaki (unit lokal), agar tidak tenggelam saat diperbesar

@export_group("Menembak & Proyektil")
@export var projectile_scene: PackedScene # Drag & drop file projektil.tscn ke Inspector
@export var shoot_cooldown: float = 5.0 # Cooldown menembak saat Mode Roaming
@export var projectile_spawn_delay: float = 0.25 # Delay munculnya peluru menyesuaikan frame animasi
@export var kecepatan_proyektil_override: float = 0.0 # Isi lebih dari 0 jika ingin mengatur kecepatan peluru dari Inspector kepiting
@export var waktu_hidup_proyektil_override: float = 0.0 # Isi lebih dari 0 (detik) untuk mengatur berapa lama peluru bertahan sebelum hilang otomatis

@export_group("Animasi & Visual")
@export var anim_jalan: String = "jalan"
@export var anim_tembak: String = "tembak"
@export var anim_diam: String = "diam" # Opsional: jika tidak ada animasi "diam", otomatis frame pertama "jalan" di-pause
@export var anim_hit: String = "hit" # Animasi saat terkena serangan (spritesheet hit.png)
@export var anim_mati: String = "mati" # Animasi saat kalah (spritesheet mati.png)
@export var hit_menghentikan_gerak: bool = true # Kepiting berhenti sebentar selama animasi hit
@export var durasi_memudar: float = 0.5 # Lama memudar SETELAH animasi mati selesai (detik)
@export var sprite_asli_hadap_kanan: bool = true

var direction: float = -1.0 # -1.0 ke kiri, 1.0 ke kanan
var start_x: float = 0.0
var target_player: Node2D = null
var can_shoot: bool = true
var is_shooting: bool = false
var muzzle_offset_x: float = 40.0
var hp: int = 3
var mati: bool = false
var sedang_hit: bool = false
var shot_id: int = 0 # Penanda tembakan aktif, dinaikkan untuk membatalkan tembakan yang sedang berjalan

# Referensi node pendukung
@onready var hit_area: Area2D = $HitArea
@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var muzzle: Marker2D = $Muzzle
@onready var shoot_timer: Timer = $ShootTimer
@onready var detection_area: Area2D = $DetectionArea

func _ready() -> void:
	start_x = global_position.x
	
	# Pastikan scale root dan AnimatedSprite2D tidak negatif
	scale.x = abs(scale.x)
	anim_sprite.scale.x = abs(anim_sprite.scale.x)

	# Perbesar badan sedikit; naikkan posisi supaya kaki tetap di tanah
	hp = max_hp
	if skala_tambahan != 1.0:
		global_position.y -= offset_kaki_lokal * absf(scale.y) * (skala_tambahan - 1.0)
		scale *= skala_tambahan
	
	# Simpan jarak X dari Muzzle agar bisa dipindah kiri/kanan dengan akurat
	if muzzle != null and abs(muzzle.position.x) > 1.0:
		muzzle_offset_x = abs(muzzle.position.x)
		
	# Atur arah awal dan animasi berdasarkan mode yang dipilih
	if mode == ModeKepiting.TOWER:
		direction = float(arah_hadap_tower)
		perbarui_arah_visual()
		putar_animasi_diam()
	else:
		perbarui_arah_visual()
		if anim_sprite.sprite_frames.has_animation(anim_jalan):
			anim_sprite.play(anim_jalan)
	
	# Konfigurasi Timer secara otomatis
	shoot_timer.wait_time = get_waktu_cooldown()
	shoot_timer.one_shot = true
	shoot_timer.timeout.connect(_on_shoot_timer_timeout)
	
	# Hubungkan sinyal Area2D secara otomatis
	detection_area.body_entered.connect(_on_detection_area_body_entered)
	detection_area.body_exited.connect(_on_detection_area_body_exited)

	# Animasi hit & mati diputar sekali saja (tidak looping)
	for nama_anim: String in [anim_hit, anim_mati]:
		if anim_sprite.sprite_frames.has_animation(nama_anim):
			anim_sprite.sprite_frames.set_animation_loop(nama_anim, false)
	anim_sprite.animation_finished.connect(_on_animasi_selesai)

func _physics_process(delta: float) -> void:
	# Tambahkan gravitasi jika belum menyentuh lantai
	if not is_on_floor():
		velocity += get_gravity() * delta

	cek_sentuhan_player()

	# Selama animasi "hit", kepiting terhenti sebentar
	if sedang_hit and hit_menghentikan_gerak:
		velocity.x = 0.0
		move_and_slide()
		return

	# Jika sedang memutar animasi "tembak", kepiting berhenti di tempat
	if is_shooting:
		velocity.x = 0.0
		move_and_slide()
		return

	# Pisahkan logika berdasarkan Mode yang dipilih di Inspector
	if mode == ModeKepiting.TOWER:
		proses_mode_tower()
	else:
		proses_mode_roaming()

	move_and_slide()

# --- LOGIKA MODE TOWER (DIAM & MENEMBAK TERATUR) ---
func proses_mode_tower() -> void:
	velocity.x = 0.0
	direction = float(arah_hadap_tower)
	perbarui_arah_visual()
	
	# Cek apakah Tower langsung menembak terus atau harus menunggu Player masuk area deteksi
	var boleh_menembak: bool = true
	if tower_butuh_deteksi_player and target_player == null:
		boleh_menembak = false
		
	if can_shoot and boleh_menembak:
		tembak()
	else:
		putar_animasi_diam()

# --- LOGIKA MODE ROAMING (BAWAAN AWAL) ---
func proses_mode_roaming() -> void:
	if target_player != null:
		# 1. Jika Player di belakang kepiting, balik arah menghadap Player
		var selisih_x: float = target_player.global_position.x - global_position.x
		if selisih_x > 10.0 and direction < 0.0:
			direction = 1.0
		elif selisih_x < -10.0 and direction > 0.0:
			direction = -1.0
		
		# 2. Tembak proyektil jika cooldown selesai
		if can_shoot:
			perbarui_arah_visual()
			tembak()
			velocity.x = 0.0
			return
			
		# 3. Selama menunggu cooldown, tetap berjalan ke arah Player
		velocity.x = direction * speed
		if anim_sprite.animation != anim_jalan and anim_sprite.sprite_frames.has_animation(anim_jalan):
			anim_sprite.play(anim_jalan)
	else:
		patroli_normal()

	perbarui_arah_visual()

func patroli_normal() -> void:
	if direction > 0.0 and global_position.x >= start_x + patrol_distance:
		direction = -1.0
	elif direction < 0.0 and global_position.x <= start_x - patrol_distance:
		direction = 1.0
		
	velocity.x = direction * speed
	
	if anim_sprite.animation != anim_jalan and anim_sprite.sprite_frames.has_animation(anim_jalan):
		anim_sprite.play(anim_jalan)

func balik_arah() -> void:
	if mode == ModeKepiting.TOWER:
		return # Mode Tower tidak bisa balik arah
	direction *= -1.0
	perbarui_arah_visual()

func perbarui_arah_visual() -> void:
	if sprite_asli_hadap_kanan:
		anim_sprite.flip_h = (direction < 0.0)
	else:
		anim_sprite.flip_h = (direction > 0.0)
		
	if muzzle != null:
		muzzle.position.x = direction * muzzle_offset_x

func putar_animasi_diam() -> void:
	# Jika punya animasi "diam", putar animasi tersebut
	if anim_sprite.sprite_frames.has_animation(anim_diam):
		if anim_sprite.animation != anim_diam or not anim_sprite.is_playing():
			anim_sprite.play(anim_diam)
	# Jika tidak punya animasi "diam", hentikan animasi "jalan" di frame 0 agar terlihat diam
	elif anim_sprite.sprite_frames.has_animation(anim_jalan):
		anim_sprite.animation = anim_jalan
		anim_sprite.stop()
		anim_sprite.frame = 0

func get_waktu_cooldown() -> float:
	if mode == ModeKepiting.TOWER:
		return tower_shoot_interval
	return shoot_cooldown

func tembak() -> void:
	if projectile_scene == null:
		push_warning("Projectile Scene belum dimasukkan di Inspector!")
		return
		
	can_shoot = false
	is_shooting = true
	shot_id += 1
	var id_tembakan: int = shot_id
	velocity.x = 0.0
	
	# Gunakan waktu frekuensi sesuai mode yang aktif
	shoot_timer.start(get_waktu_cooldown())
	
	# 1. Putar animasi "tembak"
	if anim_sprite.sprite_frames.has_animation(anim_tembak):
		anim_sprite.sprite_frames.set_animation_loop(anim_tembak, false)
		anim_sprite.play(anim_tembak)
	
	# 2. Tunggu delay spawn peluru sesuai frame animasi
	if projectile_spawn_delay > 0.0:
		await get_tree().create_timer(projectile_spawn_delay).timeout
		
	if not is_inside_tree() or mati or id_tembakan != shot_id:
		return
		
	# 3. Munculkan peluru
	AudioManager.play_sfx_at("steam_cannon", global_position, -2.0, 2600.0)
	munculkan_peluru()
	
	# 4. Tunggu sisa animasi "tembak" selesai
	if anim_sprite.is_playing() and anim_sprite.animation == anim_tembak:
		await anim_sprite.animation_finished

	# Batal jika kepiting terkena hit / mati saat animasi tembak
	if not is_inside_tree() or mati or id_tembakan != shot_id:
		return
		
	# 5. Kembali ke status normal sesuai mode masing-masing
	is_shooting = false
	if mode == ModeKepiting.TOWER:
		putar_animasi_diam()
	else:
		if anim_sprite.sprite_frames.has_animation(anim_jalan):
			anim_sprite.play(anim_jalan)

func munculkan_peluru() -> void:
	var peluru: Node2D = projectile_scene.instantiate()
	
	# Atur arah peluru
	if "direction" in peluru:
		peluru.direction = direction
		
	# Opsional: Mengatur kecepatan peluru langsung dari Inspector kepiting
	if kecepatan_proyektil_override > 0.0 and "speed" in peluru:
		peluru.speed = kecepatan_proyektil_override
		
	# Opsional: Mengatur waktu hidup peluru sebelum menghilang otomatis dari Inspector kepiting
	if waktu_hidup_proyektil_override > 0.0 and "lifetime" in peluru:
		peluru.lifetime = waktu_hidup_proyektil_override
		
	# Tambahkan ke scene setelah properti diatur agar _ready() pada peluru membaca lifetime terbaru
	get_tree().current_scene.add_child(peluru)
	
	if muzzle != null:
		peluru.global_position = muzzle.global_position
	else:
		peluru.global_position = global_position

func _on_shoot_timer_timeout() -> void:
	can_shoot = true

# Dipanggil serangan tombak player.
func terima_damage(damage: int, arah_dorong: float = 0.0) -> void:
	if mati:
		return
	hp -= damage
	AudioManager.play_sfx_at("projectile_impact", global_position, 0.0, 2400.0)
	# Dorongan kecil
	global_position.x += arah_dorong * 14.0
	if hp <= 0:
		_kalah()
		return
	_mainkan_hit()

func _mainkan_hit() -> void:
	if not anim_sprite.sprite_frames.has_animation(anim_hit):
		return
	# Batalkan tembakan yang sedang berjalan, lalu putar animasi hit dari awal
	shot_id += 1
	is_shooting = false
	sedang_hit = true
	anim_sprite.stop()
	anim_sprite.play(anim_hit)

func _on_animasi_selesai() -> void:
	if mati or not sedang_hit or anim_sprite.animation != anim_hit:
		return
	sedang_hit = false
	if mode == ModeKepiting.TOWER:
		putar_animasi_diam()
	elif anim_sprite.sprite_frames.has_animation(anim_jalan):
		anim_sprite.play(anim_jalan)

func _kalah() -> void:
	mati = true
	shoot_timer.stop()
	hit_area.set_deferred("monitoring", false)
	detection_area.set_deferred("monitoring", false)
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	AudioManager.play_sfx_at("failure", global_position, -6.0, 2400.0)
	is_shooting = false
	sedang_hit = false
	shot_id += 1

	_jatuhkan_item()

	# Putar animasi mati sampai selesai, baru memudar
	if anim_sprite.sprite_frames.has_animation(anim_mati):
		anim_sprite.stop()
		anim_sprite.play(anim_mati)
		await anim_sprite.animation_finished
	if not is_inside_tree():
		return
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, durasi_memudar)
	t.tween_callback(queue_free)

func _jatuhkan_item() -> void:
	var level := get_tree().current_scene as Node2D
	if level == null:
		return
	if drop_item_konsumsi:
		var id := &"pemulih_hp" if randf() < 0.5 else &"bebas_cooldown"
		var offset_x := -48.0 if drop_serpihan_kepiting else 0.0
		PICKUP_ITEM.jatuhkan(level, id, global_position + Vector2(offset_x, -18.0))
	if drop_serpihan_kepiting:
		var offset_x := 48.0 if drop_item_konsumsi else 0.0
		PICKUP_ITEM.jatuhkan(level, &"serpihan_kepiting", global_position + Vector2(offset_x, -18.0))


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player" or body.name == "player":
		target_player = body

func _on_detection_area_body_exited(body: Node2D) -> void:
	if body == target_player:
		target_player = null

func cek_sentuhan_player() -> void:
	for body in hit_area.get_overlapping_bodies():
		if body.is_in_group("player") or body.name == "Player" or body.name == "player":
			if body.has_method("take_damage"):
				var arah_pental: float = signf(body.global_position.x - global_position.x)
				if arah_pental == 0.0:
					arah_pental = direction
				body.take_damage(contact_damage, arah_pental)
