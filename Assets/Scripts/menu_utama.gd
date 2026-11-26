@tool
extends Control
## Menu utama: layout responsif, musik latar, tombol Play / Setting / Exit.
## @tool hanya dipakai agar susunan layout terlihat benar di editor (audio & sinyal tidak dijalankan di editor).

const SCENE_TUJUAN := "res://Assets/Scenes/Level/area_1_1.tscn"
const UKURAN_FRAME_PLAY := Vector2(512.0, 224.0)
const UKURAN_FRAME_LOGO := Vector2(1024.0, 576.0)
const RASIO_TOMBOL_KECIL := 0.20   # tinggi / lebar tombol Setting & Exit (gambar sudah dipotong pas, rasio ~5:1)
const SKALA_PLAY := 0.24           # lebar Play terhadap lebar layar
const SKALA_HOVER_PLAY := 1.07     # Play membesar sedikit saat dihover (1.0 = tidak membesar)
const SKALA_TOMBOL_KECIL := 0.70   # lebar Setting & Exit terhadap lebar Play (harus < 1 supaya Play tetap lebih besar)
const SKALA_LOGO := 0.417          # ukuran gambar logo/judul terhadap layar (makin kecil makin mungil)
const SKALA_RUANG_LOGO := 0.31     # tinggi ruang logo dalam susunan vertikal (menentukan posisi tombol di bawahnya)
const GESER_LOGO_NAIK := 0.096     # logo digeser ke atas dari ruangnya (pecahan tinggi layar), memperlebar jarak ke Play

@onready var holder_logo: Control = $Layout/Kolom/LogoHolder
@onready var logo: AnimatedSprite2D = $Layout/Kolom/LogoHolder/Logo
@onready var tombol_play: TextureButton = $Layout/Kolom/PlayRow/PlayButton
@onready var anim_play: AnimatedSprite2D = $Layout/Kolom/PlayRow/PlayButton/PlayAnim
@onready var tombol_setting: TextureButton = $Layout/Kolom/SubRow/SettingButton
@onready var tombol_exit: TextureButton = $Layout/Kolom/SubRow/ExitButton
@onready var panel_pengaturan: Control = $PanelPengaturan
@onready var slider_master: HSlider = $PanelPengaturan/Tengah/Kotak/Margin/Isi/BarisMaster/Slider
@onready var slider_musik: HSlider = $PanelPengaturan/Tengah/Kotak/Margin/Isi/BarisMusik/Slider
@onready var slider_sfx: HSlider = $PanelPengaturan/Tengah/Kotak/Margin/Isi/BarisSfx/Slider
@onready var tombol_kembali: Button = $PanelPengaturan/Tengah/Kotak/Margin/Isi/TombolKembali

var _tween_hover: Dictionary = {}

func _ready() -> void:
	# Di editor: cukup rapikan layout supaya preview sama dengan saat game berjalan
	if Engine.is_editor_hint():
		resized.connect(_atur_layout)
		holder_logo.resized.connect(_atur_logo)
		_atur_layout.call_deferred()
		return

	AudioManager.play_musik("menu")
	AudioManager.stop_ambience()

	anim_play.play("idle")
	logo.play("default")

	# Suara hover + klik
	for tombol in [tombol_play, tombol_setting, tombol_exit, tombol_kembali]:
		AudioManager.pasang_tombol(tombol)

	tombol_play.pressed.connect(_on_play_pressed)
	tombol_setting.pressed.connect(_buka_pengaturan)
	tombol_exit.pressed.connect(_on_exit_pressed)
	tombol_kembali.pressed.connect(_tutup_pengaturan)

	# Efek hover
	tombol_play.mouse_entered.connect(_hover_play.bind(true))
	tombol_play.mouse_exited.connect(_hover_play.bind(false))
	tombol_play.focus_entered.connect(_hover_play.bind(true))
	tombol_play.focus_exited.connect(_hover_play.bind(false))
	for tombol in [tombol_setting, tombol_exit]:
		tombol.mouse_entered.connect(_hover_kecil.bind(tombol, true))
		tombol.mouse_exited.connect(_hover_kecil.bind(tombol, false))
		tombol.focus_entered.connect(_hover_kecil.bind(tombol, true))
		tombol.focus_exited.connect(_hover_kecil.bind(tombol, false))

	_siapkan_slider()

	# Susunan lurus ke bawah: Play, Setting, Exit (semua di tengah)
	for tombol in [tombol_setting, tombol_exit]:
		tombol.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	# Layout responsif
	resized.connect(_atur_layout)
	holder_logo.resized.connect(_atur_logo)
	_atur_layout()
	tombol_play.grab_focus.call_deferred()

# ------------------------------------------------------------- LAYOUT

func _atur_layout() -> void:
	var lebar_play := clampf(minf(size.x * SKALA_PLAY, size.y * 0.37), 160.0, 380.0)
	tombol_play.custom_minimum_size = Vector2(lebar_play, lebar_play * UKURAN_FRAME_PLAY.y / UKURAN_FRAME_PLAY.x)
	anim_play.scale = tombol_play.custom_minimum_size / UKURAN_FRAME_PLAY

	# Setting & Exit: ukuran identik, lebih kecil dari Play
	var lebar_kecil := lebar_play * SKALA_TOMBOL_KECIL
	for tombol in [tombol_setting, tombol_exit]:
		tombol.custom_minimum_size = Vector2(lebar_kecil, lebar_kecil * RASIO_TOMBOL_KECIL)

	# Susunan Logo + tombol dipusatkan vertikal; tinggi ruang logo tetap terhadap ukuran layar
	holder_logo.custom_minimum_size = Vector2(0.0, UKURAN_FRAME_LOGO.y * _skala_dasar() * SKALA_RUANG_LOGO)

	_atur_logo()

func _skala_dasar() -> float:
	return minf(size.x / UKURAN_FRAME_LOGO.x, size.y / UKURAN_FRAME_LOGO.y)

func _atur_logo() -> void:
	var area := holder_logo.size
	if area.x <= 0.0 or area.y <= 0.0:
		return
	logo.position = area / 2.0 - Vector2(0.0, size.y * GESER_LOGO_NAIK)
	logo.scale = Vector2.ONE * _skala_dasar() * SKALA_LOGO

# ------------------------------------------------------------- HOVER

func _hover_play(masuk: bool) -> void:
	if panel_pengaturan.visible:
		return
	if masuk and anim_play.sprite_frames.has_animation("hover"):
		anim_play.play("hover")
	elif anim_play.sprite_frames.has_animation("idle"):
		anim_play.play("idle")

	# Membesar sedikit saat dihover
	if _tween_hover.has(tombol_play) and _tween_hover[tombol_play] is Tween:
		(_tween_hover[tombol_play] as Tween).kill()
	tombol_play.pivot_offset = tombol_play.size / 2.0
	var t := create_tween()
	t.tween_property(tombol_play, "scale", Vector2.ONE * (SKALA_HOVER_PLAY if masuk else 1.0), 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_hover[tombol_play] = t

func _hover_kecil(tombol: TextureButton, masuk: bool) -> void:
	if _tween_hover.has(tombol) and _tween_hover[tombol] is Tween:
		(_tween_hover[tombol] as Tween).kill()
	tombol.pivot_offset = tombol.size / 2.0
	var t := create_tween().set_parallel(true)
	t.tween_property(tombol, "scale", Vector2.ONE * (1.1 if masuk else 1.0), 0.12)
	t.tween_property(tombol, "modulate", Color(1.2, 1.12, 1.0) if masuk else Color.WHITE, 0.12)
	_tween_hover[tombol] = t

# ------------------------------------------------------------- AKSI

func _on_play_pressed() -> void:
	if panel_pengaturan.visible:
		return
	GameState.reset_permainan()
	get_tree().change_scene_to_file(SCENE_TUJUAN)

func _on_exit_pressed() -> void:
	if panel_pengaturan.visible:
		return
	get_tree().quit()

func _buka_pengaturan() -> void:
	panel_pengaturan.show()
	slider_master.grab_focus()

func _tutup_pengaturan() -> void:
	AudioManager.simpan_pengaturan()
	panel_pengaturan.hide()
	tombol_setting.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if panel_pengaturan.visible and event.is_action_pressed("ui_cancel"):
		_tutup_pengaturan()
		get_viewport().set_input_as_handled()

# --------------------------------------------------------- PENGATURAN

func _siapkan_slider() -> void:
	slider_master.value = AudioManager.get_volume(AudioManager.BUS_MASTER) * 100.0
	slider_musik.value = AudioManager.get_volume(AudioManager.BUS_MUSIK) * 100.0
	slider_sfx.value = AudioManager.get_volume(AudioManager.BUS_SFX) * 100.0

	slider_master.value_changed.connect(func(v: float) -> void:
		AudioManager.set_volume(AudioManager.BUS_MASTER, v / 100.0))
	slider_musik.value_changed.connect(func(v: float) -> void:
		AudioManager.set_volume(AudioManager.BUS_MUSIK, v / 100.0))
	slider_sfx.value_changed.connect(func(v: float) -> void:
		AudioManager.set_volume(AudioManager.BUS_SFX, v / 100.0))

	# Bunyikan contoh suara saat slider efek dilepas
	slider_sfx.drag_ended.connect(func(_berubah: bool) -> void:
		AudioManager.play_sfx("ui_click"))
	for s in [slider_master, slider_musik, slider_sfx]:
		s.drag_ended.connect(func(_berubah: bool) -> void:
			AudioManager.simpan_pengaturan())
