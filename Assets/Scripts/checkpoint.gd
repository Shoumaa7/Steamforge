@tool
extends Area2D
## Titik simpan (checkpoint). Posisi node = permukaan tanah tempat tiang berdiri.
## Saat pemain mati lalu memilih Retry, level dimuat ulang dan pemain muncul di sini.

var aktif: bool = false
var _waktu: float = 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	var bentuk := CollisionShape2D.new()
	var kotak := RectangleShape2D.new()
	kotak.size = Vector2(180.0, 360.0)
	bentuk.shape = kotak
	bentuk.position = Vector2(0.0, -180.0)
	add_child(bentuk)
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)
	var scene := get_tree().current_scene
	aktif = GameState.punya_checkpoint(scene.scene_file_path) and GameState.id_checkpoint == String(name)

func _process(delta: float) -> void:
	_waktu += delta
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if aktif or not body.is_in_group("player"):
		return
	aktif = true
	var scene := get_tree().current_scene
	GameState.simpan_checkpoint(scene.scene_file_path, String(name), global_position)
	AudioManager.play_sfx("success", -4.0)
	if scene.has_method("tampilkan_pesan"):
		scene.tampilkan_pesan("Titik simpan aktif")

func _draw() -> void:
	var logam := Color(0.36, 0.3, 0.27)
	var kuningan := Color(0.82, 0.58, 0.22)
	# Alas
	draw_rect(Rect2(-34.0, -14.0, 68.0, 14.0), logam.darkened(0.3))
	draw_rect(Rect2(-24.0, -24.0, 48.0, 12.0), logam)
	# Tiang
	draw_rect(Rect2(-6.0, -250.0, 12.0, 228.0), logam)
	draw_rect(Rect2(-2.0, -250.0, 4.0, 228.0), logam.lightened(0.2))
	# Lengan + lampu gantung
	draw_rect(Rect2(-6.0, -258.0, 46.0, 8.0), kuningan)
	draw_line(Vector2(34.0, -250.0), Vector2(34.0, -240.0), kuningan, 4.0)
	var pusat := Vector2(34.0, -218.0)
	draw_rect(Rect2(pusat.x - 16.0, pusat.y - 24.0, 32.0, 48.0), Color(0.12, 0.1, 0.09))
	if aktif:
		var denyut := 0.5 + 0.5 * sin(_waktu * 4.0)
		draw_circle(pusat, 46.0 + 8.0 * denyut, Color(1.0, 0.8, 0.35, 0.16 + 0.1 * denyut))
		draw_rect(Rect2(pusat.x - 11.0, pusat.y - 19.0, 22.0, 38.0), Color(1.0, 0.85, 0.4))
	else:
		draw_rect(Rect2(pusat.x - 11.0, pusat.y - 19.0, 22.0, 38.0), Color(0.3, 0.26, 0.22))
	draw_rect(Rect2(pusat.x - 18.0, pusat.y - 28.0, 36.0, 6.0), kuningan)
	draw_rect(Rect2(pusat.x - 18.0, pusat.y + 22.0, 36.0, 6.0), kuningan)
