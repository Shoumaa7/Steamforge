extends Node2D
## Menggunakan animasi mati Kepiting Steamforge sebagai sasaran di rel.

const KEPITING := preload("res://Assets/Scenes/Musuh/kepiting.tscn")
const ANIMASI := &"mati"
const FPS_MATI := 54.0
const DURASI_PUDAR := 0.15

static var _rangka_mati: SpriteFrames

@onready var _siaga: Sprite2D = $Siaga
@onready var _hancur: AnimatedSprite2D = $Hancur
var _animasi: Tween


func _ready() -> void:
	if _rangka_mati == null:
		var contoh := KEPITING.instantiate()
		var sumber := (contoh.get_node("AnimatedSprite2D") as AnimatedSprite2D).sprite_frames
		_rangka_mati = SpriteFrames.new()
		_rangka_mati.add_animation(ANIMASI)
		_rangka_mati.set_animation_speed(ANIMASI, FPS_MATI)
		_rangka_mati.set_animation_loop(ANIMASI, false)
		for i in sumber.get_frame_count(ANIMASI):
			_rangka_mati.add_frame(ANIMASI, sumber.get_frame_texture(ANIMASI, i), sumber.get_frame_duration(ANIMASI, i))
		contoh.free()
	_hancur.sprite_frames = _rangka_mati


func pulihkan(tampak: bool) -> void:
	if _animasi and _animasi.is_valid():
		_animasi.kill()
	_siaga.visible = tampak
	_hancur.stop()
	_hancur.modulate = Color.WHITE
	_hancur.hide()


func kena_tembak(_sisa: int) -> float:
	_siaga.hide()
	_hancur.modulate = Color.WHITE
	_hancur.show()
	_hancur.play(ANIMASI)
	var durasi := _rangka_mati.get_frame_count(ANIMASI) / FPS_MATI
	_animasi = create_tween()
	_animasi.tween_interval(durasi)
	_animasi.tween_property(_hancur, "modulate:a", 0.0, DURASI_PUDAR)
	_animasi.tween_callback(_hancur.hide)
	return durasi + DURASI_PUDAR
