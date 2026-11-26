extends Camera2D

# Referensi ke node CharacterBody2D (Player)
@onready var player: CharacterBody2D = get_parent()

# Kecepatan transisi kamera saat berpindah ketinggian
@export var vertical_smooth_speed: float = 6.0
# Offset vertikal jika ingin kamera sedikit lebih tinggi dari kaki player
@export var y_offset: float = -40.0

var target_y: float = 0.0

# Saat true, kamera berhenti mengikuti pemain dan diam di posisinya sekarang (dipakai titik victory).
var terkunci: bool = false

# Kunci kamera di posisi saat ini.
func kunci_posisi() -> void:
	terkunci = true

func _ready() -> void:
	# Pastikan kamera bergerak independen dari posisi lokal parent
	top_level = true
	global_position = player.global_position
	target_y = player.global_position.y + y_offset

func _physics_process(delta: float) -> void:
	if not player or terkunci:
		return
		
	# 1. Selalu ikuti posisi horizontal (X) player secara langsung
	global_position.x = player.global_position.x
	
	# 2. Hanya perbarui target vertikal (Y) ketika player menyentuh lantai
	if player.is_on_floor():
		target_y = player.global_position.y + y_offset
	
	# 3. Gerakkan posisi Y kamera secara halus menuju target_y
	global_position.y = lerp(global_position.y, target_y, vertical_smooth_speed * delta)
