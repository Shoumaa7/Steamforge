extends Area2D
## Titik awal urutan akhir level (titik kuning).
## Saat pemain menyentuhnya: kamera terkunci di posisi itu, semua input diblokir,
## dan pemain berjalan ke depan. UI Victory dipicu oleh titik kedua (titik_victory_ui.tscn).

## 1 = berjalan ke kanan, -1 = ke kiri.
@export var arah_jalan: float = 1.0

var _aktif := false
var _ui_muncul := false


func _ready() -> void:
	add_to_group("titik_victory")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _aktif or not body.is_in_group("player") or not body.has_method("mulai_mode_selesai"):
		return
	if body.get("is_dead"):
		return
	_aktif = true
	_kunci_kamera()
	body.mulai_mode_selesai(arah_jalan)


func _kunci_kamera() -> void:
	var kamera := get_viewport().get_camera_2d()
	if kamera == null:
		return
	if kamera.has_method("kunci_posisi"):
		kamera.kunci_posisi()
		return
	# Camera2D bawaan (anak Player): lepaskan dari Player dan diamkan di posisinya sekarang.
	var posisi := kamera.global_position
	kamera.top_level = true
	kamera.global_position = posisi


# Dipanggil titik_victory_ui saat UI Victory muncul, supaya tombol bisa diklik.
func ui_muncul() -> void:
	_ui_muncul = true


# Blokir semua input selama urutan berjalan.
func _input(_event: InputEvent) -> void:
	if _aktif and not _ui_muncul:
		get_viewport().set_input_as_handled()
