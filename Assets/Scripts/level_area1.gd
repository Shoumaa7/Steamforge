extends Node2D
## Pengendali Area 1-1: musik & ambience, respawn di checkpoint, pesan HUD, dan layar selesai.

const BATAS_JATUH := 1800.0
const HUD_KONTROL := preload("res://Assets/Sprite/UI/HUDKontrol/hud_kontrol.gd")
const TUTORIAL_GERAK := preload("res://Assets/Sprite/UI/Tutorial/tutorial_gerak_awal.gd")
# Posisi awal pemain: pelataran tebing kiri (origin Player = pusat badan - (216, 420)).
const POSISI_AWAL := Vector2(-916.0, -1060.0)

var selesai: bool = false
@onready var _hud_kontrol := $Player/CanvasLayer/HUDKontrol as HUD_KONTROL
@onready var _tutorial: TUTORIAL_GERAK = $TutorialGerakAwal

func _ready() -> void:
	AudioManager.play_musik("level")
	AudioManager.play_ambience("harbor", -14.0)
	AudioManager.pasang_semua_tombol($FinishUI)

	# Dengung ketel uap di dekat area ketel
	AudioManager.buat_ambience_2d("boiler", Vector2(24512.0, 300.0), 1700.0, -10.0)
	AudioManager.buat_ambience_2d("boiler", Vector2(37760.0, 100.0), 1500.0, -12.0)

	var pemain := $Player
	if GameState.punya_checkpoint(scene_file_path):
		pemain.pindah_ke(GameState.posisi_respawn)
	elif not GameState.tutorial_gerak_dilihat:
		_tutorial.ditutup.connect(func() -> void: GameState.tutorial_gerak_dilihat = true, CONNECT_ONE_SHOT)
		_tutorial.buka.call_deferred()
	var kamera := pemain.get_node_or_null("Camera2D") as Camera2D
	if kamera:
		kamera.reset_smoothing()

func _physics_process(_delta: float) -> void:
	# Jatuh ke bawah dermaga memakai UI mati/retry yang sama.
	if not selesai and not $Player.is_dead and $Player.global_position.y > BATAS_JATUH:
		$Player.set_player_hp(0)
		$Player.die()

func _on_finish_body_entered(body: Node2D) -> void:
	if selesai or body != $Player or $Player.is_dead:
		return
	selesai = true
	AudioManager.play_sfx("success")
	$FinishUI/Center/Panel/Margin/Column/Info.text = "Kamu berhasil mencapai dermaga akhir.\nRuang rahasia ditemukan: %d/1" % GameState.rahasia_ditemukan
	$FinishUI.show()
	$FinishUI/Center/Panel/Margin/Column/Ulangi.grab_focus()
	get_tree().paused = true

func _on_ulangi_pressed() -> void:
	GameState.reset_permainan()
	get_tree().paused = false
	get_tree().reload_current_scene()

func tampilkan_pesan(teks: String, durasi: float = 2.2) -> void:
	_hud_kontrol.tampilkan_pesan(teks, durasi)
