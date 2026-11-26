@tool
extends "res://Assets/Scripts/gate.gd"
## Satu gerbang untuk satu kunci pilar. Node diletakkan di permukaan lantai.

@export var id_kunci: StringName
@export var tambahan_tabrakan_atas := 0.0
@export var sprite_lubang_kunci: Texture2D:
	set(nilai):
		sprite_lubang_kunci = nilai
		if is_node_ready():
			$LubangKunci.texture = nilai


func _ready() -> void:
	super._ready()
	if tambahan_tabrakan_atas > 0.0:
		var kotak := _bentuk.shape as RectangleShape2D
		kotak.size.y += tambahan_tabrakan_atas
		_bentuk.position.y -= tambahan_tabrakan_atas * 0.5
	$LubangKunci.texture = sprite_lubang_kunci
	if not Engine.is_editor_hint():
		$JangkauanKunci.body_entered.connect(_saat_pemain_dekat)


func _saat_pemain_dekat(body: Node2D) -> void:
	if _terbuka or id_kunci.is_empty() or not body.is_in_group("player") or body.get("is_dead") == true:
		return

	var nama: String = GameState.info_item(id_kunci).get("nama", "Kunci")
	var pesan := "Perlu %s" % nama
	if GameState.jumlah_bahan_inventori(id_kunci) > 0:
		buka()
		pesan = "Gerbang terbuka"

	var level := get_tree().current_scene
	if level and level.has_method("tampilkan_pesan"):
		level.tampilkan_pesan(pesan)
