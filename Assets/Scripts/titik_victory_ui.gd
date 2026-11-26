extends Area2D
## Titik kedua (di depan titik kuning). Saat pemain yang sedang berjalan otomatis menyentuhnya,
## layar perlahan menggelap, lalu UI Victory muncul.

const VICTORY_UI := preload("res://Assets/Scripts/victory_ui.gd")

## Lama layar menggelap (detik).
@export var durasi_gelap: float = 1.0
## Seberapa gelap layar di akhir (0 = tidak gelap, 1 = hitam penuh).
@export_range(0.0, 1.0, 0.05) var tingkat_gelap: float = 0.75
## Jeda setelah layar gelap sebelum UI Victory muncul.
@export var jeda_sebelum_ui: float = 0.3

var _dipicu := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _dipicu or not body.is_in_group("player") or body.get("is_dead"):
		return
	# Hanya aktif setelah pemain memulai urutan lewat titik kuning.
	if not body.get("mode_selesai"):
		return
	_dipicu = true
	_jalankan()


func _jalankan() -> void:
	var lapisan := CanvasLayer.new()
	lapisan.layer = 15
	lapisan.process_mode = Node.PROCESS_MODE_ALWAYS
	var gelap := ColorRect.new()
	gelap.color = Color(0.0, 0.0, 0.0, 0.0)
	gelap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lapisan.add_child(gelap)
	get_tree().current_scene.add_child(lapisan)
	gelap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var tween := create_tween()
	tween.tween_property(gelap, "color:a", tingkat_gelap, durasi_gelap) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	if jeda_sebelum_ui > 0.0:
		await get_tree().create_timer(jeda_sebelum_ui).timeout

	get_tree().call_group("titik_victory", "ui_muncul")
	var ui := VICTORY_UI.new()
	get_tree().current_scene.add_child(ui)
	ui.tampilkan()
