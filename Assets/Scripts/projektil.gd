extends Area2D

@export_group("Pengaturan Proyektil")
@export var speed: float = 400.0
@export var damage: int = 2
@export var lifetime: float = 3.0 # Waktu hidup peluru (detik) sebelum menghilang otomatis

@export_group("Animasi Proyektil")
# Nama animasi sesuai dengan yang ada di AnimatedSprite2D kamu
# (Tukar "masuk" dan "keluar" di Inspector jika urutannya terbalik)
@export var anim_muncul: String = "masuk"
@export var anim_terbang: String = "idle"
@export var anim_hancur: String = "keluar"

var direction: float = -1.0
var is_destroying: bool = false

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	# Hubungkan sinyal tabrakan secara otomatis
	body_entered.connect(_on_body_entered)
	
	# Putar animasi muncul pertama kali ("masuk"), lalu lanjut ke "idle"
	if anim_sprite.sprite_frames.has_animation(anim_muncul):
		anim_sprite.sprite_frames.set_animation_loop(anim_muncul, false)
		anim_sprite.play(anim_muncul)
		anim_sprite.animation_finished.connect(_on_animation_finished)
	else:
		anim_sprite.play(anim_terbang)
	
	# Hapus peluru otomatis jika sudah lewat batas waktu (lifetime)
	if lifetime > 0.0:
		get_tree().create_timer(lifetime).timeout.connect(hancurkan_peluru.bind(false))

func _physics_process(delta: float) -> void:
	# Hentikan gerakan peluru jika sedang memutar animasi hancur/keluar
	if is_destroying:
		return
		
	# Balik arah gambar sprite menyesuaikan arah terbang peluru
	anim_sprite.flip_h = (direction < 0.0)
	
	# Gerakkan peluru secara horizontal sesuai arah tembakan
	global_position.x += direction * speed * delta

func _on_animation_finished() -> void:
	# Jika animasi "masuk" selesai dan belum menabrak apa-apa, lanjutkan ke animasi "idle"
	if not is_destroying and anim_sprite.animation == anim_muncul:
		anim_sprite.play(anim_terbang)

func _on_body_entered(body: Node2D) -> void:
	if is_destroying:
		return
		
	# Abaikan jika menyentuh Kepiting / sesama musuh
	if body.is_in_group("enemy") or body.name.begins_with("Kepiting"):
		return
		
	# Jika mengenai Player
	if body.is_in_group("player") or body.name == "Player" or body.name == "player":
		if body.has_method("take_damage"):
			body.take_damage(damage, direction)
		hancurkan_peluru()
	else:
		# Hancurkan peluru jika menabrak lantai/dinding (TileMap / StaticBody2D)
		hancurkan_peluru()

func hancurkan_peluru(dengan_suara: bool = true) -> void:
	if is_destroying or not is_inside_tree():
		return
	is_destroying = true
	if dengan_suara:
		AudioManager.play_sfx_at("projectile_impact", global_position, -4.0, 1800.0)
	
	# Matikan collision agar tidak menabrak player berkali-kali saat animasi hancur berjalan
	collision_shape.set_deferred("disabled", true)
	
	# Putar animasi "keluar" (hancur/meledak) sebelum menghapus node
	if anim_sprite.sprite_frames.has_animation(anim_hancur):
		anim_sprite.sprite_frames.set_animation_loop(anim_hancur, false)
		anim_sprite.play(anim_hancur)
		await anim_sprite.animation_finished
		
	queue_free()
