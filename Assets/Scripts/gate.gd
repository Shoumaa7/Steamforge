@tool
extends StaticBody2D
## Gerbang besi yang menghalangi jalan sampai dibuka lewat pelat tekan (fungsi `buka()`).
## Posisi node = permukaan tanah di dasar gerbang.

@export var lebar: float = 110.0
@export var tinggi: float = 640.0

var _terbuka: bool = false
var _bentuk: CollisionShape2D

func _ready() -> void:
	_bentuk = CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(lebar, tinggi)
	_bentuk.shape = kotak
	_bentuk.position = Vector2(0.0, -tinggi / 2.0)
	add_child(_bentuk)

func buka() -> void:
	if _terbuka:
		return
	_terbuka = true
	AudioManager.play_sfx_at("mechanism_stop", global_position, 2.0, 3600.0, 0.0)
	var t := create_tween()
	t.tween_property(self, "position:y", position.y - tinggi - 20.0, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		_bentuk.set_deferred("disabled", true))

func _draw() -> void:
	var kuningan := Color(0.82, 0.58, 0.22)
	var besi := Color(0.16, 0.14, 0.14)
	draw_rect(Rect2(-lebar / 2.0, -tinggi, lebar, tinggi), Color(0.08, 0.07, 0.07, 0.85))
	var x := -lebar / 2.0 + 10.0
	while x < lebar / 2.0:
		draw_rect(Rect2(x, -tinggi, 8.0, tinggi), besi.lightened(0.15))
		x += 22.0
	for y in [-tinggi, -tinggi * 0.5, -24.0]:
		draw_rect(Rect2(-lebar / 2.0 - 6.0, y, lebar + 12.0, 24.0), kuningan.darkened(0.2))
		draw_rect(Rect2(-lebar / 2.0 - 6.0, y, lebar + 12.0, 6.0), kuningan)
