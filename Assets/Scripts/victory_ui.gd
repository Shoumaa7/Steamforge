extends CanvasLayer
## UI Victory: banner VICTORY di tengah layar, tombol Retry dan Exit di bawahnya.
## Dibuat lewat kode supaya tidak bergantung pada scene tambahan.
## Dipakai dengan: var ui := VICTORY_UI.new(); add_child(ui); ui.tampilkan()

const TEKSTUR_VICTORY := "res://Assets/Sprite/UI/Victory/victory.png"
const TEKSTUR_RETRY := preload("res://Assets/Sprite/UI/gameOver/retry.png")
const TEKSTUR_EXIT := preload("res://Assets/Sprite/UI/gameOver/exit.png")
const BLUR := preload("res://Assets/Shaders/blur.gdshader")
const MENU_UTAMA := "res://Assets/Scenes/menu_utama.tscn"

@export_range(0.0, 5.0, 0.1) var target_blur: float = 2.5
@export var durasi_animasi: float = 0.5
@export var ukuran_banner := Vector2(720, 405)
@export var ukuran_tombol := Vector2(260, 100)

var _materi_blur: ShaderMaterial
var _isi: VBoxContainer
var _tombol_retry: TextureButton
var _tombol_exit: TextureButton
var _sudah_tampil := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_bangun()
	hide()


func _bangun() -> void:
	var salinan := BackBufferCopy.new()
	salinan.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(salinan)

	var latar := ColorRect.new()
	_materi_blur = ShaderMaterial.new()
	_materi_blur.shader = BLUR
	_materi_blur.set_shader_parameter("blur_amount", 0.0)
	_materi_blur.set_shader_parameter("darken_color", Color(0.026, 0.021, 0.022, 0.6))
	latar.material = _materi_blur
	add_child(latar)
	latar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var tengah := CenterContainer.new()
	add_child(tengah)
	tengah.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Susunan: banner di tengah, di bawahnya tombol Retry dan Exit berdampingan.
	_isi = VBoxContainer.new()
	_isi.add_theme_constant_override("separation", -40)
	tengah.add_child(_isi)

	_isi.add_child(_buat_banner())

	var baris := HBoxContainer.new()
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 40)
	_isi.add_child(baris)

	_tombol_retry = _buat_tombol(TEKSTUR_RETRY)
	_tombol_exit = _buat_tombol(TEKSTUR_EXIT)
	baris.add_child(_tombol_retry)
	baris.add_child(_tombol_exit)
	_tombol_retry.pressed.connect(_on_retry_pressed)
	_tombol_exit.pressed.connect(_on_exit_pressed)
	AudioManager.pasang_tombol(_tombol_retry)
	AudioManager.pasang_tombol(_tombol_exit)


func _buat_banner() -> Control:
	if ResourceLoader.exists(TEKSTUR_VICTORY):
		var gambar := TextureRect.new()
		gambar.texture = load(TEKSTUR_VICTORY)
		gambar.custom_minimum_size = ukuran_banner
		gambar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gambar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gambar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		return gambar
	# Cadangan bila gambar victory.png belum ditaruh di folder UI/Victory.
	var label := Label.new()
	label.text = "VICTORY"
	label.custom_minimum_size = Vector2(ukuran_banner.x, 200)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 120)
	label.add_theme_color_override("font_color", Color("#f6dfb9"))
	label.add_theme_color_override("font_outline_color", Color("#21140e"))
	label.add_theme_constant_override("outline_size", 12)
	return label


func _buat_tombol(tekstur: Texture2D) -> TextureButton:
	var tombol := TextureButton.new()
	tombol.custom_minimum_size = ukuran_tombol
	tombol.texture_normal = tekstur
	tombol.ignore_texture_size = true
	tombol.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	return tombol


func tampilkan() -> void:
	if _sudah_tampil:
		return
	_sudah_tampil = true
	show()
	_tombol_retry.disabled = true
	_tombol_exit.disabled = true
	_isi.modulate.a = 0.0
	AudioManager.play_sfx("success")
	get_tree().paused = true

	# Tunggu satu frame supaya ukuran container sudah dihitung (untuk pivot animasi pop).
	await get_tree().process_frame
	_isi.pivot_offset = _isi.size / 2.0
	_isi.scale = Vector2(0.7, 0.7)

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(_materi_blur, "shader_parameter/blur_amount", target_blur, durasi_animasi) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_isi, "modulate:a", 1.0, durasi_animasi * 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_isi, "scale", Vector2.ONE, durasi_animasi) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(func() -> void:
		_tombol_retry.disabled = false
		_tombol_exit.disabled = false
		_tombol_retry.grab_focus()
	)


func _on_retry_pressed() -> void:
	get_tree().paused = false
	GameState.reset_permainan()
	get_tree().reload_current_scene()


func _on_exit_pressed() -> void:
	get_tree().paused = false
	GameState.reset_permainan()
	get_tree().change_scene_to_file(MENU_UTAMA)
