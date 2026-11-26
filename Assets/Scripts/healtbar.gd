extends Control

@export var max_hp: int = 10
var current_hp: int = 10

const BAR_MAX_X: float = 1562.0
const BAR_MIN_X: float = 490.0

@onready var bar_clip: Control = $BarClip
@onready var bar_tip: TextureRect = $BarTip
@onready var hp_label: Label = $HPLabel

var hp_tween: Tween

func _ready() -> void:
	current_hp = max_hp
	_apply_bar_ratio(1.0)
	hp_label.text = str(current_hp)

# Fungsi baru: Dipanggil otomatis oleh Player saat _ready() untuk menyamakan Max HP
func setup_hp(new_max_hp: int) -> void:
	max_hp = new_max_hp
	current_hp = max_hp
	_apply_bar_ratio(1.0)
	if hp_label:
		hp_label.text = str(current_hp)

# Panggil fungsi ini saat karakter terkena damage
func take_damage(amount: int) -> void:
	set_hp(current_hp - amount)

# Panggil fungsi ini untuk mengubah HP (otomatis di-clamp antara 0 s/d max_hp)
func set_hp(new_hp: int) -> void:
	var old_hp: int = current_hp
	current_hp = clampi(new_hp, 0, max_hp)
	
	# 1. Hitung proporsi HP sekarang
	var target_ratio: float = float(current_hp) / float(max_hp)
	
	# 2. Update angka pada bulatan secara otomatis
	hp_label.text = str(current_hp)
	
	# 3. Animasi saat berkurang/bertambah menggunakan Tween
	if hp_tween and hp_tween.is_running():
		hp_tween.kill()
	
	hp_tween = create_tween()
	hp_tween.set_parallel(true)
	
	var current_ratio: float = (bar_clip.size.x - BAR_MIN_X) / (BAR_MAX_X - BAR_MIN_X)
	hp_tween.tween_method(_apply_bar_ratio, current_ratio, target_ratio, 0.25)\
		.set_trans(Tween.TRANS_CUBIC)\
		.set_ease(Tween.EASE_OUT)
	
	# Efek animasi tambahan saat HP berkurang (kilat putih & efek pop pada angka)
	if current_hp < old_hp:
		hp_label.pivot_offset = hp_label.size / 2.0
		hp_label.scale = Vector2(1.25, 1.25)
		hp_tween.tween_property(hp_label, "scale", Vector2.ONE, 0.2)\
			.set_trans(Tween.TRANS_BACK)\
			.set_ease(Tween.EASE_OUT)
		
		bar_clip.modulate = Color(2.0, 2.0, 2.0)
		bar_tip.modulate = Color(2.0, 2.0, 2.0)
		hp_tween.tween_property(bar_clip, "modulate", Color.WHITE, 0.2)
		hp_tween.tween_property(bar_tip, "modulate", Color.WHITE, 0.2)

func _apply_bar_ratio(ratio: float) -> void:
	var cut_x: float = lerpf(BAR_MIN_X, BAR_MAX_X, ratio)
	bar_clip.size.x = cut_x
	bar_tip.position.x = bar_clip.position.x + (cut_x - BAR_MAX_X)
	
	# Sembunyikan bar & ujungnya saat HP mencapai 0
	var is_alive: bool = cut_x > (BAR_MIN_X + 1.0)
	bar_tip.visible = is_alive
	bar_clip.visible = is_alive
