extends CanvasLayer

@export_file("*.tscn") var main_menu_path: String = "res://Assets/Scenes/menu_utama.tscn"

# --- Pengaturan Tingkat Blur, Gelap & Jeda Animasi di Inspector ---
@export_range(0.0, 5.0, 0.1) var target_blur: float = 2.5
@export_range(0.0, 1.0, 0.05) var target_darken: float = 0.55
@export var start_delay: float = 0.7   # Durasi layar menggelap sambil Player masih terpental
@export var ui_delay: float = 0.15     # Jeda singkat saat mulai blur sebelum menu pop-up
@export var anim_duration: float = 0.45

@onready var blur_rect: ColorRect = $blur
@onready var menu_container: VBoxContainer = $CenterContainer/VBoxContainer
@onready var retry_btn: TextureButton = $CenterContainer/VBoxContainer/retry
@onready var exit_btn: TextureButton = $CenterContainer/VBoxContainer/exit

var is_showing: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	
	retry_btn.pressed.connect(_on_retry_pressed)
	exit_btn.pressed.connect(_on_exit_pressed)
	AudioManager.pasang_tombol(retry_btn)
	AudioManager.pasang_tombol(exit_btn)

func show_game_over() -> void:
	if is_showing:
		return
	is_showing = true
	
	# 1. Tampilkan CanvasLayer SEKARANG, tapi sembunyikan menu & matikan tombol dulu
	show()
	retry_btn.disabled = true
	exit_btn.disabled = true
	menu_container.modulate.a = 0.0
	
	# Reset nilai shader blur & kegelapan ke 0
	var shader_mat := blur_rect.material as ShaderMaterial
	if shader_mat:
		shader_mat.set_shader_parameter("blur_amount", 0.0)
		shader_mat.set_shader_parameter("darken_amount", 0.0)
	
	# --- TAHAP 1: Layar langsung menggelap, tapi game MASIH JALAN (belum di-pause) ---
	if shader_mat:
		var darken_tween := create_tween()
		darken_tween.tween_property(shader_mat, "shader_parameter/darken_amount", target_darken, start_delay)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_OUT)
	
	# Tunggu selama start_delay (selama waktu ini Player terpental & HealthBar habis)
	if start_delay > 0.0:
		await get_tree().create_timer(start_delay).timeout
	
	# --- TAHAP 2: Setelah delay selesai, BEKUKAN game lalu munculkan Blur & Menu ---
	get_tree().paused = true
	
	menu_container.pivot_offset = menu_container.size / 2.0
	menu_container.scale = Vector2(0.7, 0.7)
	
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	
	# Animasi efek Blur masuk
	if shader_mat:
		tween.tween_property(shader_mat, "shader_parameter/blur_amount", target_blur, anim_duration)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_OUT)
	
	# Animasi Menu Game Over muncul (Fade-In + Pop-Out)
	tween.tween_property(menu_container, "modulate:a", 1.0, anim_duration * 0.8)\
		.set_delay(ui_delay)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_OUT)
	tween.tween_property(menu_container, "scale", Vector2.ONE, anim_duration)\
		.set_delay(ui_delay)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
	
	# Aktifkan kembali tombol setelah animasi selesai
	tween.chain().tween_callback(func():
		retry_btn.disabled = false
		exit_btn.disabled = false
	)

func _on_retry_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_exit_pressed() -> void:
	GameState.reset_permainan()
	get_tree().paused = false
	get_tree().change_scene_to_file(main_menu_path)
