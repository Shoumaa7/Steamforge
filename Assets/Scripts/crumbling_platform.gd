@tool
extends StaticBody2D
## Peron rapuh: bergetar sebentar setelah diinjak, lalu runtuh, lalu pulih kembali.
## Tampilan memakai potongan sprite ponton yang sama dengan platform_horizontal.
## Posisi node: permukaan atas peron berada 45 px di atas node.

const TEKSTUR := "res://Assets/Sprite/TileSets/Area1/part3.png"
const REGION := Rect2(768.0, 652.0, 384.0, 101.0)

@export var lebar: float = 384.0:
	set(v):
		lebar = v
		queue_redraw()
@export var waktu_tunggu: float = 0.55
@export var waktu_pulih: float = 3.0

var _sprite: Sprite2D
var _bentuk: CollisionShape2D
var _sedang_runtuh: bool = false
var _posisi_awal: Vector2 = Vector2.ZERO

func _ready() -> void:
	if Engine.is_editor_hint():
		queue_redraw()
		# Hanya bentuk tabrakan agar hitbox terlihat & tidak ada peringatan di editor.
		var bentuk_editor := CollisionShape2D.new()
		var kotak_editor := RectangleShape2D.new()
		kotak_editor.size = Vector2(lebar, 67.0)
		bentuk_editor.shape = kotak_editor
		bentuk_editor.position = Vector2(0.0, -11.5)
		add_child(bentuk_editor)
		return
	_posisi_awal = position
	_sprite = Sprite2D.new()
	_sprite.texture = load(TEKSTUR)
	_sprite.region_enabled = true
	_sprite.region_rect = REGION
	_sprite.scale = Vector2(lebar / REGION.size.x, 1.0)
	_sprite.modulate = Color(1.0, 0.9, 0.78)   # sedikit berkarat agar terbaca "rapuh"
	add_child(_sprite)

	_bentuk = CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(lebar, 67.0)
	_bentuk.shape = kotak
	_bentuk.position = Vector2(0.0, -11.5)
	add_child(_bentuk)

	var pemicu := Area2D.new()
	pemicu.collision_layer = 0
	pemicu.collision_mask = 1
	var bentuk_pemicu := CollisionShape2D.new()
	var kotak_pemicu := RectangleShape2D.new()
	kotak_pemicu.size = Vector2(lebar - 32.0, 24.0)
	bentuk_pemicu.shape = kotak_pemicu
	bentuk_pemicu.position = Vector2(0.0, -62.0)
	pemicu.add_child(bentuk_pemicu)
	pemicu.body_entered.connect(_on_body_entered)
	add_child(pemicu)

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var tex: Texture2D = load(TEKSTUR)
	if tex:
		var ukuran := Vector2(lebar, REGION.size.y)
		draw_texture_rect_region(tex, Rect2(-ukuran / 2.0, ukuran), REGION)

func _on_body_entered(body: Node2D) -> void:
	if _sedang_runtuh or not body.is_in_group("player"):
		return
	_runtuh()

func _runtuh() -> void:
	_sedang_runtuh = true
	AudioManager.play_sfx_at("mechanism_stop", global_position, -12.0, 1800.0, 0.1)
	var getar := create_tween()
	for i in int(waktu_tunggu / 0.05):
		getar.tween_property(_sprite, "position", Vector2(randf_range(-4.0, 4.0), randf_range(-2.0, 2.0)), 0.05)
	getar.tween_property(_sprite, "position", Vector2.ZERO, 0.02)
	await getar.finished
	if not is_inside_tree():
		return
	_bentuk.set_deferred("disabled", true)
	var jatuh := create_tween().set_parallel(true)
	jatuh.tween_property(self, "position:y", _posisi_awal.y + 420.0, 0.7).set_ease(Tween.EASE_IN)
	jatuh.tween_property(self, "modulate:a", 0.0, 0.7)
	await jatuh.finished
	if not is_inside_tree():
		return
	await get_tree().create_timer(waktu_pulih).timeout
	if not is_inside_tree():
		return
	position = _posisi_awal
	_sprite.position = Vector2.ZERO
	modulate.a = 1.0
	_bentuk.set_deferred("disabled", false)
	_sedang_runtuh = false
