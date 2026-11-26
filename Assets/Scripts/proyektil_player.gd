extends Area2D

# Proyektil tembakan Player (klik kanan).
# - Kena musuh (punya terima_damage)  -> musuh kena damage, proyektil hilang
# - Kena proyektil musuh              -> keduanya hilang
# - Kena lantai/dinding               -> proyektil hilang

@export_group("Pengaturan Proyektil")
@export var speed: float = 1000.0
@export_range(1, 999) var damage: int = 1
@export var lifetime: float = 2.0 # Detik sebelum hilang sendiri

@export_group("Animasi Proyektil")
@export var anim_muncul: String = "muncul"
@export var anim_terbang: String = "terbang"
@export var anim_hancur: String = "hancur"

var direction: float = 1.0
var is_destroying: bool = false

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("proyektil_player")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	anim_sprite.animation_finished.connect(_on_animation_finished)
	anim_sprite.flip_h = direction < 0.0
	anim_sprite.play(anim_muncul)
	if lifetime > 0.0:
		get_tree().create_timer(lifetime).timeout.connect(hancurkan.bind(false))

func _physics_process(delta: float) -> void:
	if is_destroying:
		return
	global_position.x += direction * speed * delta

func _on_animation_finished() -> void:
	if not is_destroying and anim_sprite.animation == anim_muncul:
		anim_sprite.play(anim_terbang)

func _on_body_entered(body: Node2D) -> void:
	if is_destroying:
		return
	# Abaikan Player sendiri
	if body.is_in_group("player") or body.name == "Player":
		return
	# Musuh: beri damage
	if body.has_method("terima_damage"):
		body.terima_damage(damage, direction)
	# Musuh maupun lantai/dinding sama-sama menghancurkan proyektil
	hancurkan()

func _on_area_entered(area: Area2D) -> void:
	if is_destroying:
		return
	# Abaikan sesama proyektil player
	if area.is_in_group("proyektil_player"):
		return
	# Proyektil musuh: keduanya hilang
	if area.has_method("hancurkan_peluru"):
		if "is_destroying" in area and area.is_destroying:
			return
		area.hancurkan_peluru()
		hancurkan()

func hancurkan(dengan_suara: bool = true) -> void:
	if is_destroying or not is_inside_tree():
		return
	is_destroying = true
	if dengan_suara:
		AudioManager.play_sfx_at("projectile_impact", global_position, -6.0, 1800.0)
	collision_shape.set_deferred("disabled", true)
	if anim_sprite.sprite_frames.has_animation(anim_hancur):
		anim_sprite.play(anim_hancur)
		await anim_sprite.animation_finished
	queue_free()
