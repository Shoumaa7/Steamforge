@tool
extends Area2D
## Bounce pad berpegas: melontarkan pemain ke atas saat diinjak.
## Posisi node = permukaan tanah. Tinggi lompatan ~ kekuatan^2 / (2 * 2000).
## 1450 -> ~525 px.

@export var kekuatan: float = 1450.0
@export var skala: float = 0.8        # gambar asli 160x96 px -> lebar tampil ~128 px

const TEX_IDLE := "res://Assets/Sprite/Objek/trampolin.png"
const TEX_PANTUL := "res://Assets/Sprite/Objek/trampoin-Spritesheet.png"
const UKURAN_FRAME := Vector2i(160, 96)
const KOLOM_FRAME := 6
const JUMLAH_FRAME := 12
const FPS_PANTUL := 30.0
const DASAR_GAMBAR := 94.0           # baris dasar gambar (px) agar menapak tanah (y=0)

var _sprite: AnimatedSprite2D

var _tekan: float = 0.0   # 0 = pegas penuh, 1 = tertekan
var _cooldown: float = 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	_pasang_sprite()
	var bentuk := CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(150.0, 40.0)
	bentuk.shape = kotak
	bentuk.position = Vector2(0.0, -20.0)
	add_child(bentuk)
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)

# Sprite: "idle" (1 gambar) dan "pantul" (12 frame dari sprite sheet 6x2).
# Jika file gambar belum ada, otomatis memakai gambar kotak lama (_draw).
func _pasang_sprite() -> void:
	if not ResourceLoader.exists(TEX_IDLE) or not ResourceLoader.exists(TEX_PANTUL):
		return
	var tex_idle := load(TEX_IDLE) as Texture2D
	var tex_pantul := load(TEX_PANTUL) as Texture2D
	if tex_idle == null or tex_pantul == null:
		return
	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	frames.add_frame("idle", tex_idle)
	frames.add_animation("pantul")
	frames.set_animation_loop("pantul", false)
	frames.set_animation_speed("pantul", FPS_PANTUL)
	for i in JUMLAH_FRAME:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex_pantul
		atlas.region = Rect2(Vector2(i % KOLOM_FRAME, i / KOLOM_FRAME) * Vector2(UKURAN_FRAME), Vector2(UKURAN_FRAME))
		frames.add_frame("pantul", atlas)
	if frames.has_animation("default"):
		frames.remove_animation("default")
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	_sprite.centered = false
	_sprite.offset = Vector2(-UKURAN_FRAME.x / 2.0, -DASAR_GAMBAR)
	_sprite.scale = Vector2.ONE * skala
	_sprite.animation = "idle"
	add_child(_sprite)
	if not Engine.is_editor_hint():
		_sprite.animation_finished.connect(_sprite.play.bind("idle"))

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()

func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)

func _on_body_entered(body: Node2D) -> void:
	if _cooldown > 0.0 or not body.is_in_group("player") or not body.has_method("bounce"):
		return
	# Abaikan jika pemain sedang melesat naik.
	if body.velocity.y < -200.0:
		return
	_cooldown = 0.35
	body.bounce(-kekuatan)
	AudioManager.play_sfx_at("mechanism_stop", global_position, -2.0, 2200.0, 0.1)
	if _sprite:
		_sprite.play("pantul")
		return
	var t := create_tween()
	t.tween_method(_atur_tekan, 1.0, 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _atur_tekan(nilai: float) -> void:
	_tekan = nilai
	queue_redraw()

func _draw() -> void:
	if _sprite:
		return
	var kuningan := Color(0.82, 0.58, 0.22)
	var gelap := Color(0.2, 0.17, 0.15)
	var tinggi_pegas := 44.0 * (1.0 - 0.55 * _tekan)
	draw_rect(Rect2(-64.0, -12.0, 128.0, 12.0), gelap)
	# Pegas zig-zag
	var y := -12.0
	var langkah := tinggi_pegas / 6.0
	for i in 6:
		var x1 := -26.0 if i % 2 == 0 else 26.0
		var x2 := 26.0 if i % 2 == 0 else -26.0
		draw_line(Vector2(x1, y), Vector2(x2, y - langkah), Color(0.75, 0.75, 0.78), 5.0)
		y -= langkah
	# Pelat atas
	draw_rect(Rect2(-58.0, y - 12.0, 116.0, 12.0), kuningan)
	draw_rect(Rect2(-58.0, y - 12.0, 116.0, 4.0), kuningan.lightened(0.25))
