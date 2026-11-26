extends Node
# SKRIP SEMENTARA: "membakar" tile hasil area1_builder.gd menjadi layer biasa di area_1_1.tscn
# supaya bisa diedit di TileMap editor. Aman dihapus setelah dipakai.

const LEVEL := "res://Assets/Scenes/Level/area_1_1.tscn"
const BUILDER := "res://Assets/Scripts/area1_builder.gd"

func _ready() -> void:
	# 1. Jalankan builder di luar level agar ia melukis layer-layernya.
	var pembangun := Node2D.new()
	pembangun.set_script(load(BUILDER))
	add_child(pembangun)
	await get_tree().process_frame

	# 2. Muat level (tidak dimasukkan ke tree, jadi skrip level tidak jalan).
	var root: Node = (load(LEVEL) as PackedScene).instantiate()
	var tambahan: Node = root.get_node("Tambahan")
	tambahan.set_script(null)

	# 3. Pindahkan layer ke node "Tambahan" dan jadikan milik scene (owner) agar ikut tersimpan.
	var jumlah := 0
	for layer in pembangun.get_children():
		pembangun.remove_child(layer)
		tambahan.add_child(layer)
		layer.owner = root
		jumlah += 1

	var paket := PackedScene.new()
	var hasil := paket.pack(root)
	if hasil != OK:
		print("BAKE_GAGAL pack: ", hasil)
	else:
		hasil = ResourceSaver.save(paket, LEVEL)
		print("BAKE_SELESAI layer=%d simpan=%d (0 = OK)" % [jumlah, hasil])
	await get_tree().create_timer(30.0).timeout
	get_tree().quit()
