extends Node
# SKRIP SEMENTARA verifikasi level. Aman dihapus.

const LEVEL_PATH := "res://Assets/Scenes/Level/area_1_1.tscn"

func _ready() -> void:
	var root: Node = (load(LEVEL_PATH) as PackedScene).instantiate()
	add_child(root)
	for i in 6:
		await get_tree().physics_frame

	print("VERIF_BEGIN")
	_peta(root, -30, -3, -17, -3)
	_peta(root, 232, 356, -8, 13)
	_scan(root)
	print("VERIF_END")
	await get_tree().create_timer(60.0).timeout
	get_tree().quit()

func _peta(root: Node, x0: int, x1: int, y0: int, y1: int) -> void:
	var grid: Dictionary = {}
	var prio := {" ": 0, ":": 1, "~": 2, "=": 3, "#": 4}
	for node in root.find_children("*", "TileMapLayer", true, false):
		var layer: TileMapLayer = node
		for cell in layer.get_used_cells():
			var ch := ":"
			var data: TileData = layer.get_cell_tile_data(cell)
			if layer.get_cell_source_id(cell) == 4:
				ch = "~"
			elif layer.collision_enabled and data != null and data.get_collision_polygons_count(0) > 0:
				ch = "=" if data.is_collision_polygon_one_way(0, 0) else "#"
			if prio[ch] > prio[grid.get(cell, " ")]:
				grid[cell] = ch
	print("--- peta x=%d..%d ---" % [x0, x1])
	var r := ""
	for x in range(x0, x1 + 1):
		r += str((absi(x) / 10) % 10) if x % 10 == 0 else " "
	print("      " + r)
	for y in range(y0, y1 + 1):
		var line := ""
		for x in range(x0, x1 + 1):
			line += grid.get(Vector2i(x, y), " ")
		print("%5d " % y + line)

func _scan(root: Node) -> void:
	var space := (root as Node2D).get_world_2d().direct_space_state
	for x in range(17408, 18560, 64):
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, -1500), Vector2(x, 700))
		q.collide_with_areas = false
		var hit := space.intersect_ray(q)
		print("SCAN x=%d (tile %d): puncak y=%s" % [x, floori(x / 128.0), str(hit.position.y) if not hit.is_empty() else "-"])

func _cek_mekanik(root: Node) -> void:
	var space := (root as Node2D).get_world_2d().direct_space_state
	for n in get_tree().get_nodes_in_group("mekanik"):
		var p: Vector2 = (n as Node2D).global_position
		var q := PhysicsRayQueryParameters2D.create(p + Vector2(0, -90), p + Vector2(0, 260))
		q.collide_with_areas = false
		var hit := space.intersect_ray(q)
		var ket := "TIDAK ADA TANAH 260px di bawah"
		if not hit.is_empty():
			ket = "tanah di y=%.0f (selisih %.0f dari node)" % [hit.position.y, hit.position.y - p.y]
		var pt := PhysicsPointQueryParameters2D.new()
		pt.position = p + Vector2(0, -20)
		pt.collide_with_areas = false
		var dalam := space.intersect_point(pt, 1).size() > 0
		print("%s @(%.0f,%.0f): %s%s" % [n.name, p.x, p.y, ket, "  <<< DI DALAM PADAT" if dalam else ""])
