extends CanvasLayer

signal ditutup

const DURASI := 0.18

@onready var _latar: ColorRect = $Latar
@onready var _kanvas: Control = $Kanvas
@onready var _lanjut: Button = $Kanvas/Lanjut
var _animasi: Tween
var _skala_popup := 1.0
var _skala_layout := 1.0
var _menjeda := false


func _ready() -> void:
	hide()
	_lanjut.pressed.connect(tutup)
	get_viewport().size_changed.connect(_tata_ulang)
	_tata_ulang()


func buka() -> void:
	if visible or get_tree().paused:
		return
	_tata_ulang()
	_lanjut.disabled = true
	_atur_kemajuan(0.0)
	_menjeda = true
	get_tree().paused = true
	show()
	_animasi = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_animasi.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_animasi.tween_method(_atur_kemajuan, 0.0, 1.0, DURASI)
	_animasi.tween_callback(_selesaikan_animasi)


func tutup() -> void:
	if not visible:
		return
	if _animasi:
		_animasi.kill()
	hide()
	AudioManager.play_sfx("ui_click")
	_lepas_jeda()
	ditutup.emit()


func _exit_tree() -> void:
	_lepas_jeda()


func _lepas_jeda() -> void:
	if _menjeda:
		_menjeda = false
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		tutup()


func _selesaikan_animasi() -> void:
	_lanjut.disabled = false
	_lanjut.grab_focus()


func _atur_kemajuan(nilai: float) -> void:
	_skala_popup = lerpf(0.94, 1.0, nilai)
	_kanvas.scale = Vector2.ONE * _skala_layout * _skala_popup
	_kanvas.modulate.a = nilai
	_latar.color.a = lerpf(0.28, 0.7, nilai)


func _tata_ulang() -> void:
	var ruang := get_viewport().get_visible_rect().size
	var tersedia := ruang - Vector2(36, 36)
	_skala_layout = maxf(0.05, minf(1.25, minf(tersedia.x / _kanvas.size.x, tersedia.y / _kanvas.size.y)))
	_kanvas.pivot_offset = _kanvas.size * 0.5
	_kanvas.scale = Vector2.ONE * _skala_layout * _skala_popup
	_kanvas.position = ((ruang - _kanvas.size) * 0.5).floor()
