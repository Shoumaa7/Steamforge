extends CharacterBody2D

signal terkena_damage

const HUD_KONTROL := preload("res://Assets/Sprite/UI/HUDKontrol/hud_kontrol.gd")
const TITIK_SARUNG_TANGAN := preload("res://Assets/Sprite/player/normal/titik_sarung_tangan.gd")
const EFEK_PAKAI_ITEM := preload("res://Assets/Sprite/player/efek-pakai-item/efek_pakai_item.gd")
const SLOT_HUD := {
	GameState.SLOT_KIRI_A: HUD_KONTROL.Slot.KLIK_KIRI,
	GameState.SLOT_KIRI_B: HUD_KONTROL.Slot.KLIK_KANAN,
	GameState.SLOT_KANAN_A: HUD_KONTROL.Slot.E,
	GameState.SLOT_KANAN_B: HUD_KONTROL.Slot.Q,
}

var _cooldown_senjata: Dictionary[StringName, float] = {}
var _waktu_bebas_cooldown := 0.0

@onready var player: AnimatedSprite2D = $AnimatedSprite2D
@onready var _hud_kontrol := get_node_or_null("CanvasLayer/HUDKontrol") as HUD_KONTROL
@onready var _efek_item := EFEK_PAKAI_ITEM.new()

const SPEED = 700.0
const JUMP_VELOCITY = -900.0

# --- Pengaturan HP & Referensi UI ---
@export var max_hp: int = 10
var current_hp: int = 10

@export var health_bar: Control
@export var game_over_ui: CanvasLayer

# --- Pengaturan Knockback & Stun ---
@export var knockback_force_x: float = 350.0
@export var knockback_force_y: float = -300.0
@export var knockback_friction: float = 1200.0
@export var stun_duration: float = 2.0

var move_dir: float = 0.0
var is_stunned: bool = false
var stun_timer: float = 0.0
var is_attacking: bool = false
var is_dead: bool = false

# --- Urutan akhir level (titik victory): input terblokir, pemain berjalan sendiri & kebal ---
const SPEED_SELESAI: float = 450.0
var mode_selesai: bool = false
var arah_jalan_selesai: float = 1.0

# --- Tong meriam: terkunci di dalam tong / melesat balistik setelah ditembakkan ---
const PUSAT_BADAN: Vector2 = Vector2(216.0, 297.0) # pusat kapsul tabrakan relatif ke origin node Player
var di_dalam_tong: bool = false
var tergantung: bool = false          # berpegangan pada troli kereta gantung (terkunci, tetap terlihat)
var melesat_dari_tong: bool = false
var _waktu_melesat: float = 0.0

# --- Audio: pelacak mendarat & langkah kaki ---
const JARAK_LANGKAH: float = 0.30
var _di_lantai_sebelumnya: bool = true
var _timer_langkah: float = 0.0

# --- Serangan tombak: efek angin + area serang ---
const JARAK_ANGIN: float = 220.0     # panjang semburan angin (px dari badan)
const JARAK_SERANG: float = 280.0    # panjang area serang (dipendekkan, kira-kira sampai ujung semburan angin)
const TINGGI_SERANG: float = 160.0
@export_group("Serangan Tombak")
@export_range(1, 999) var damage_serang: int = GameState.ITEM[&"tombak"]["damage"]
var _angin: CPUParticles2D
var _tekstur_angin_kanan: ImageTexture
var _tekstur_angin_kiri: ImageTexture
var _angin_aktif: bool = false
var _sudah_dipukul: Array = []

# --- Tembakan proyektil, animasi "tembak" (48 frame) ---
const PROYEKTIL_PLAYER: PackedScene = preload("res://Assets/Scenes/proyektil_player.tscn")
const FRAME_TEMBAK_MUNCUL: int = 30                   # frame animasi "tembak" saat ledakan energi di moncong muncul
const MUZZLE_TEMBAK: Vector2 = Vector2(100.0, 45.0)   # posisi moncong relatif ke titik tengah sprite (menghadap kanan)
@export_group("Tembakan Proyektil")
@export_range(1, 999) var damage_proyektil: int = GameState.ITEM[&"capit"]["damage"]
var anim_serang: StringName = &""
var _slot_serang := -1
var _senjata_serang: StringName
var _peluru_sudah_muncul: bool = false

# --- Waktu & posisi serangan pada animasi "tombak" (48 frame) ---
const UJUNG_TOMBAK: Vector2 = Vector2(133.0, 22.0) # ujung tombak saat terjulur, relatif ke titik tengah sprite (menghadap kanan)
const FRAME_SERANG_MULAI: int = 22   # tombak mulai menusuk ke depan
const FRAME_ANGIN_MUNCUL: int = 25   # tombak hampir terjulur penuh, angin keluar dari ujungnya
const FRAME_SERANG_AKHIR: int = 36   # tombak mulai ditarik kembali

# --- Tampilan angin: chevron ">" runcing berlapis, membentuk segitiga dari ujung tombak ---
const WAKTU_ANGIN: float = 0.4      # umur tiap chevron (detik)
const JUMLAH_CAKRAM: int = 5        # jumlah chevron (makin banyak = makin rapat)
const LEBAR_FRAME: int = 128        # lebar tekstur satu chevron (puncak tepat di tengah, sisi kanan dikosongkan)
const TINGGI_FRAME: int = 128       # tinggi tekstur satu chevron
const SKALA_AWAL: float = 0.1       # ukuran chevron di ujung tombak
const SKALA_AKHIR: float = 1.3      # ukuran chevron di ujung semburan (besar = sisi lebar segitiga)

func _ready() -> void:
	current_hp = max_hp
	if health_bar and health_bar.has_method("setup_hp"):
		health_bar.setup_hp(max_hp)
	_efek_item.name = "EfekPakaiItem"
	_efek_item.position = player.to_local(posisi_item())
	player.add_child(_efek_item)
	
	# Hubungkan sinyal selesai animasi secara otomatis lewat kode
	player.animation_finished.connect(_on_animation_finished)
	player.frame_changed.connect(_on_frame_changed)
	_buat_angin()
	GameState.item_berubah.connect(_perbarui_perlengkapan)
	_perbarui_perlengkapan()

func _unhandled_input(event: InputEvent) -> void:
	if is_dead or di_dalam_tong or tergantung or mode_selesai:
		return
	if event.is_action_pressed("pakai_item_a"):
		_pakai_item(GameState.SLOT_KANAN_A)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pakai_item_b"):
		_pakai_item(GameState.SLOT_KANAN_B)
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseButton or not event.is_pressed():
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			_mulai_serangan(GameState.SLOT_KIRI_A)
		MOUSE_BUTTON_RIGHT:
			_mulai_serangan(GameState.SLOT_KIRI_B)


func _pakai_item(slot: int) -> void:
	if GameState.jumlah_di_slot(slot) == 0:
		return
	match GameState.item_di_slot(slot):
		&"pemulih_hp":
			if current_hp >= max_hp:
				return
			heal(GameState.PEMULIHAN_HP)
			_efek_item.mainkan_pemulihan()
		&"bebas_cooldown":
			if _waktu_bebas_cooldown > 0.0:
				return
			_cooldown_senjata.clear()
			_waktu_bebas_cooldown = GameState.DURASI_BEBAS_COOLDOWN
			_efek_item.atur_waktu_tempo(_waktu_bebas_cooldown, GameState.DURASI_BEBAS_COOLDOWN)
		_:
			return
	GameState.ambil_dari_slot(slot)
	AudioManager.play_sfx("success", -7.0)


func _mulai_serangan(slot: int) -> void:
	if is_dead or is_stunned or is_attacking or di_dalam_tong or tergantung or mode_selesai or not is_on_floor():
		return
	var senjata := _senjata_terpasang(slot)
	var info := GameState.info_item(senjata)
	var animasi: StringName = info.get("animasi", &"")
	if animasi == &"" or _cooldown_senjata.get(senjata, 0.0) > 0.0:
		return
	if _waktu_bebas_cooldown == 0.0:
		_cooldown_senjata[senjata] = _jeda_senjata(senjata)
	_perbarui_waktu_hud()
	_slot_serang = slot
	_senjata_serang = senjata
	anim_serang = animasi
	is_attacking = true
	_angin_aktif = false
	_sudah_dipukul.clear()
	_peluru_sudah_muncul = false
	move_dir = 0.0
	player.stop()
	player.play(animasi)
	if animasi == &"tombak":
		AudioManager.play_sfx("attack", 0.0, 0.05)


func _senjata_terpasang(slot: int) -> StringName:
	return GameState.item_di_slot(slot)


func _jeda_senjata(senjata: StringName) -> float:
	return GameState.info_item(senjata).get("cooldown", 0.0)


func statistik_senjata(senjata: StringName) -> Dictionary:
	var animasi: StringName = GameState.info_item(senjata).get("animasi", &"")
	return {
		"damage": damage_proyektil if animasi == &"tembak" else damage_serang,
		"cooldown": _jeda_senjata(senjata),
	}


func _perbarui_perlengkapan() -> void:
	if _hud_kontrol:
		for slot: int in SLOT_HUD:
			var info := GameState.info_item(GameState.item_di_slot(slot))
			if slot in GameState.SLOT_KONSUMSI:
				_hud_kontrol.set_item_konsumsi(SLOT_HUD[slot], info.get("skill"), GameState.jumlah_di_slot(slot))
			else:
				_hud_kontrol.set_ikon_skill(SLOT_HUD[slot], info.get("skill"))
		_perbarui_waktu_hud()

	if is_attacking and _senjata_terpasang(_slot_serang) != _senjata_serang:
		is_attacking = false
		_angin_aktif = false
		_angin.emitting = false
		player.play(&"idle")


func _perbarui_waktu_hud() -> void:
	if not _hud_kontrol:
		return
	for slot: int in [GameState.SLOT_KIRI_A, GameState.SLOT_KIRI_B]:
		var id := _senjata_terpasang(slot)
		_hud_kontrol.set_cooldown(SLOT_HUD[slot], _cooldown_senjata.get(id, 0.0))
	_hud_kontrol.set_waktu_bebas_cooldown(_waktu_bebas_cooldown)


func _physics_process(delta: float) -> void:
	if not is_dead:
		for id in _cooldown_senjata:
			_cooldown_senjata[id] = maxf(0.0, _cooldown_senjata[id] - delta)
		if _waktu_bebas_cooldown > 0.0:
			_waktu_bebas_cooldown = maxf(0.0, _waktu_bebas_cooldown - delta)
			_efek_item.atur_waktu_tempo(_waktu_bebas_cooldown, GameState.DURASI_BEBAS_COOLDOWN)
		_perbarui_waktu_hud()

	# Terkunci di dalam tong meriam / bergantung di kereta gantung: diam, posisi diatur oleh mekanik
	if di_dalam_tong or tergantung:
		velocity = Vector2.ZERO
		return

	# 1. Tambahkan gravitasi jika sedang di udara
	if not is_on_floor():
		velocity += get_gravity() * delta

	# --- Cek status Mati, Stun, atau Memukul ---
	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, knockback_friction * delta)
	elif mode_selesai:
		# Jalan otomatis ke depan, tanpa membaca input pemain
		velocity.x = arah_jalan_selesai * SPEED_SELESAI
		player.flip_h = arah_jalan_selesai < 0.0
	elif is_stunned:
		stun_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, knockback_friction * delta)
		
		if stun_timer <= 0.0:
			is_stunned = false
	elif melesat_dari_tong:
		# Melesat dari tong: kecepatan dibiarkan (hanya gravitasi), tanpa kendali horizontal
		pass
	elif is_attacking:
		# Batasi gerak (rem perlahan hingga berhenti) selama animasi pukul berjalan
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
	else:
		# 2. Handle lompat
		if Input.is_action_just_pressed("lompat") and is_on_floor():
			velocity.y = JUMP_VELOCITY
			AudioManager.play_sfx("jump", 0.0, 0.06)

		# 3. Handle pergerakan kiri/kanan dengan sistem Last-Input Priority
		if Input.is_action_just_pressed("kiri"):
			move_dir = -1.0
		if Input.is_action_just_pressed("kanan"):
			move_dir = 1.0

		if not Input.is_action_pressed("kiri") and not Input.is_action_pressed("kanan"):
			move_dir = 0.0
		elif Input.is_action_pressed("kiri") and not Input.is_action_pressed("kanan"):
			move_dir = -1.0
		elif Input.is_action_pressed("kanan") and not Input.is_action_pressed("kiri"):
			move_dir = 1.0

		if move_dir != 0.0:
			velocity.x = move_dir * SPEED
			player.flip_h = move_dir < 0
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)

	var kecepatan_y_sebelum: float = velocity.y
	move_and_slide()

	# Akhiri status melesat saat mendarat / menabrak dinding atau langit-langit
	if melesat_dari_tong:
		_waktu_melesat += delta
		if _waktu_melesat > 4.0 or (_waktu_melesat > 0.15 and (is_on_floor() or is_on_wall() or is_on_ceiling())):
			melesat_dari_tong = false

	# Suara mendarat & langkah kaki
	if is_on_floor() and not _di_lantai_sebelumnya and kecepatan_y_sebelum > 500.0 and not is_dead:
		AudioManager.play_sfx("land", 0.0, 0.05)
	_di_lantai_sebelumnya = is_on_floor()

	if is_on_floor() and not is_dead and not is_stunned and not is_attacking and absf(velocity.x) > 50.0:
		_timer_langkah -= delta
		if _timer_langkah <= 0.0:
			_timer_langkah = JARAK_LANGKAH
			AudioManager.play_langkah()
	else:
		_timer_langkah = 0.05

	# 4. Atur animasi (tanpa animasi hit, kembali ke logika awal saat stun)
	if is_dead:
		if player.animation != "mati":
			player.play("mati")
	elif is_attacking:
		if player.animation != anim_serang:
			player.play(anim_serang)
	else:
		if not is_on_floor():
			player.play("lompat")
		elif abs(velocity.x) > 1.0 and not is_stunned:
			player.play("jalan")
		else:
			player.play("idle")

# Dipanggil otomatis saat animasi yang tidak di-loop selesai diputar
func _on_animation_finished() -> void:
	if player.animation == "tombak" or player.animation == "tembak":
		is_attacking = false
		_angin_aktif = false

# Pada frame tengah animasi tombak: semburkan angin & lukai musuh di depan.
func _on_frame_changed() -> void:
	# Animasi tembak: munculkan proyektil sekali pada frame yang ditentukan
	if is_attacking and player.animation == "tembak":
		if not _peluru_sudah_muncul and player.frame >= FRAME_TEMBAK_MUNCUL:
			_peluru_sudah_muncul = true
			_tembakkan_proyektil()
		return
	if not is_attacking or player.animation != "tombak":
		return
	if player.frame >= FRAME_SERANG_MULAI and player.frame <= FRAME_SERANG_AKHIR:
		if not _angin_aktif and player.frame >= FRAME_ANGIN_MUNCUL:
			_angin_aktif = true
			_semburkan_angin()
		_serang()

func posisi_item() -> Vector2:
	return to_global(PUSAT_BADAN)


func posisi_klaim_item() -> Vector2:
	var titik := TITIK_SARUNG_TANGAN.untuk_frame(player.animation, player.frame)
	titik.x *= _arah_hadap()
	return player.to_global(titik)


func _arah_hadap() -> float:
	return -1.0 if player.flip_h else 1.0

func _tembakkan_proyektil() -> void:
	var arah := _arah_hadap()
	var peluru: Node2D = PROYEKTIL_PLAYER.instantiate()
	peluru.direction = arah
	peluru.damage = damage_proyektil
	get_tree().current_scene.add_child(peluru)
	peluru.global_position = player.global_position + Vector2(arah * MUZZLE_TEMBAK.x, MUZZLE_TEMBAK.y)
	AudioManager.play_sfx_at("steam_cannon", global_position, -4.0, 2600.0)

func _semburkan_angin() -> void:
	var arah := _arah_hadap()
	_angin.texture = _tekstur_angin_kanan if arah > 0.0 else _tekstur_angin_kiri
	_angin.position = player.position + Vector2(arah * UJUNG_TOMBAK.x, UJUNG_TOMBAK.y)
	_angin.direction = Vector2(arah, 0.0)
	_angin.restart()
	_angin.emitting = true

# Cek musuh di area serang (persegi panjang di depan badan). Tiap musuh kena sekali per serangan.
func _serang() -> void:
	var arah := _arah_hadap()
	var bentuk := RectangleShape2D.new()
	bentuk.size = Vector2(JARAK_SERANG, TINGGI_SERANG)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = bentuk
	q.transform = Transform2D(0.0, global_position + Vector2(216.0 + arah * (52.0 + JARAK_SERANG / 2.0), 290.0))
	q.collision_mask = 0xFFFFFFFF
	q.exclude = [get_rid()]
	for hasil in get_world_2d().direct_space_state.intersect_shape(q, 16):
		var target = hasil.collider
		if target == null or target in _sudah_dipukul:
			continue
		if target.has_method("terima_damage"):
			_sudah_dipukul.append(target)
			target.terima_damage(damage_serang, arah)

func _buat_angin() -> void:
	_angin = CPUParticles2D.new()
	_angin.emitting = false
	_angin.one_shot = true
	_angin.amount = JUMLAH_CAKRAM
	_angin.lifetime = WAKTU_ANGIN
	_angin.explosiveness = 0.0 # cakram keluar berurutan, membentuk jejak ke depan
	_angin.local_coords = false
	_angin.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_angin.emission_rect_extents = Vector2(0.0, 0.0) # semua chevron keluar tepat dari ujung tombak
	_angin.direction = Vector2.RIGHT
	_angin.spread = 0.0
	_angin.gravity = Vector2.ZERO
	# jarak tempuh = kecepatan x umur ~ JARAK_ANGIN
	_angin.initial_velocity_min = JARAK_ANGIN / WAKTU_ANGIN * 0.95
	_angin.initial_velocity_max = JARAK_ANGIN / WAKTU_ANGIN * 1.05
	# Busur kecil di ujung tombak, makin jauh makin besar -> pola keseluruhan berbentuk segitiga
	_angin.scale_amount_min = 1.0
	_angin.scale_amount_max = 1.0
	var kurva := Curve.new()
	kurva.add_point(Vector2(0.0, SKALA_AWAL))
	kurva.add_point(Vector2(1.0, SKALA_AKHIR))
	_angin.scale_amount_curve = kurva
	# Tekstur busur ")" (menghadap kanan / kiri sesuai arah hadap pemain)
	_tekstur_angin_kanan = _tekstur_angin(false)
	_tekstur_angin_kiri = _tekstur_angin(true)
	_angin.texture = _tekstur_angin_kanan
	_angin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)])
	_angin.color_ramp = g
	_angin.z_index = 1
	add_child(_angin)

# Tekstur satu chevron ">": dua lengan tipis bertemu di satu puncak runcing di sisi kanan.
# Bila dibalik (flip_x) menjadi "<" untuk serangan menghadap kiri.
func _tekstur_angin(balik: bool) -> ImageTexture:
	var img := Image.create(LEBAR_FRAME, TINGGI_FRAME, false, Image.FORMAT_RGBA8)
	var puncak := Vector2(LEBAR_FRAME * 0.5, TINGGI_FRAME * 0.5) # puncak = titik pusat partikel = ujung tombak
	var panjang_x: float = LEBAR_FRAME * 0.5 - 10.0    # seberapa jauh lengan menjulur ke belakang
	var panjang_y: float = TINGGI_FRAME * 0.5 - 14.0   # seberapa jauh lengan melebar ke atas/bawah
	var lengkung: float = 6.0                          # lengan sedikit melengkung seperti gambar
	var langkah: int = 160
	for arah_lengan in [-1.0, 1.0]:
		for i in range(langkah + 1):
			var t: float = float(i) / float(langkah)
			var titik := Vector2(
				puncak.x - panjang_x * t + lengkung * sin(PI * t),
				puncak.y + arah_lengan * panjang_y * t)
			# Garis tebal di puncak, menipis ke ujung lengan
			var radius: float = lerpf(8.0, 4.0, t)
			var x0: int = maxi(0, int(titik.x - radius - 2.0))
			var x1: int = mini(LEBAR_FRAME - 1, int(titik.x + radius + 2.0))
			var y0: int = maxi(0, int(titik.y - radius - 2.0))
			var y1: int = mini(TINGGI_FRAME - 1, int(titik.y + radius + 2.0))
			for y in range(y0, y1 + 1):
				for x in range(x0, x1 + 1):
					var jarak: float = Vector2(x + 0.5, y + 0.5).distance_to(titik)
					var a: float = clampf(radius + 0.5 - jarak, 0.0, 1.0)
					if a > img.get_pixel(x, y).a:
						img.set_pixel(x, y, Color(0.85, 0.97, 1.0, a))
	if balik:
		img.flip_x()
	return ImageTexture.create_from_image(img)

func set_player_hp(new_hp: int) -> void:
	current_hp = clampi(new_hp, 0, max_hp)
	if health_bar and health_bar.has_method("set_hp"):
		health_bar.set_hp(current_hp)

func take_damage(damage: int = 1, hit_direction: float = 0.0) -> void:
	if is_stunned or is_dead or di_dalam_tong or tergantung or mode_selesai or current_hp <= 0:
		return
	
	# Batalkan status memukul jika terkena serangan di tengah pukulan
	is_attacking = false
	melesat_dari_tong = false
	
	# 1. Kurangi HP dan jalankan animasi HealthBar
	var hp_sebelum := current_hp
	set_player_hp(current_hp - damage)
	AudioManager.play_sfx("hurt")
	
	# 2. Terapkan efek stun & terpental (knockback)
	is_stunned = true
	stun_timer = stun_duration
	move_dir = 0.0
	
	var arah_pental: float = hit_direction
	if arah_pental == 0.0:
		arah_pental = 1.0 if player.flip_h else -1.0
		
	velocity.x = arah_pental * knockback_force_x
	velocity.y = knockback_force_y
	
	if current_hp < hp_sebelum:
		terkena_damage.emit()

	# 3. Jika HP habis, panggil proses Game Ovaaaer
	if current_hp <= 0:
		die()

func die() -> void:
	if is_dead:
		return
	is_dead = true
	_efek_item.hentikan()
	di_dalam_tong = false
	tergantung = false
	melesat_dari_tong = false
	player.visible = true
	AudioManager.play_sfx("failure")
	player.play("mati")
	if game_over_ui and game_over_ui.has_method("show_game_over"):
		game_over_ui.show_game_over()

# Dipanggil titik victory: blokir semua input, pemain berjalan sendiri ke `arah` dan tidak bisa terkena damage.
func mulai_mode_selesai(arah: float = 1.0) -> void:
	if is_dead or mode_selesai:
		return
	mode_selesai = true
	arah_jalan_selesai = 1.0 if arah >= 0.0 else -1.0
	is_stunned = false
	is_attacking = false
	_angin_aktif = false
	_angin.emitting = false
	melesat_dari_tong = false
	move_dir = 0.0

# --- API untuk mekanik level (bounce pad, item penyembuh, checkpoint) ---

func bounce(kecepatan_y: float) -> void:
	if is_dead:
		return
	velocity.y = kecepatan_y
	is_attacking = false

# Tong meriam: pemain terkunci & tak terlihat di dalam tong sampai ditembakkan.
# `posisi_pusat` = titik tempat pusat badan pemain berada.
func masuk_tong(posisi_pusat: Vector2) -> void:
	if is_dead:
		return
	di_dalam_tong = true
	tergantung = false
	melesat_dari_tong = false
	is_attacking = false
	_angin_aktif = false
	move_dir = 0.0
	velocity = Vector2.ZERO
	global_position = posisi_pusat - PUSAT_BADAN
	player.visible = false

# Menembakkan pemain dari moncong tong; setelah itu pemain melesat balistik sampai mendarat.
func tembak_dari_tong(posisi_pusat: Vector2, kecepatan: Vector2) -> void:
	if is_dead:
		return
	di_dalam_tong = false
	tergantung = false
	melesat_dari_tong = true
	_waktu_melesat = 0.0
	is_attacking = false
	global_position = posisi_pusat - PUSAT_BADAN
	velocity = kecepatan
	if absf(kecepatan.x) > 1.0:
		player.flip_h = kecepatan.x < 0.0
	player.visible = true

# Kereta gantung: pemain berpegangan pada troli (terlihat, terkunci) dan dibawa mengikuti kabel.
# `posisi_pusat` = titik tempat pusat badan pemain berada. Dilepas lewat tembak_dari_tong().
func gantung_pada(posisi_pusat: Vector2, hadap_kanan: bool) -> void:
	if is_dead:
		return
	tergantung = true
	di_dalam_tong = false
	melesat_dari_tong = false
	is_attacking = false
	_angin_aktif = false
	move_dir = 0.0
	velocity = Vector2.ZERO
	global_position = posisi_pusat - PUSAT_BADAN
	player.flip_h = not hadap_kanan
	player.visible = true
	player.play("lompat")

func geser_gantung(posisi_pusat: Vector2) -> void:
	if tergantung and not is_dead:
		global_position = posisi_pusat - PUSAT_BADAN

func heal(jumlah: int) -> void:
	if is_dead:
		return
	set_player_hp(current_hp + jumlah)

# Memindahkan pemain (respawn checkpoint / posisi awal level) tanpa sisa kecepatan.
func pindah_ke(posisi: Vector2) -> void:
	global_position = posisi
	velocity = Vector2.ZERO
