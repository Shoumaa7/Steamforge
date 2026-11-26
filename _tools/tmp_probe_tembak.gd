extends Node
# Skrip sementara (boleh dihapus)

func _ready() -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://Assets/Sprite/player/normal/tembak.png"))
	var fw := 320
	var hasil := ""
	for fr in range(14, 40):
		var r: int = fr / 8
		var c: int = fr % 8
		var n := 0
		var sx := 0.0
		var sy := 0.0
		var maxx := -1
		var miny := 9999
		var maxy := -1
		for y in range(0, fw):
			for x in range(170, fw):
				var p := img.get_pixel(c * fw + x, r * fw + y)
				if p.a > 0.3 and p.b > 0.55 and p.r < 0.5 and p.b > p.r + 0.25:
					n += 1
					sx += x
					sy += y
					maxx = maxi(maxx, x)
					miny = mini(miny, y)
					maxy = maxi(maxy, y)
		if n > 0:
			hasil += "F%d cyan n=%d centroid=(%.0f,%.0f) maxx=%d y=%d..%d\n" % [fr, n, sx / n, sy / n, maxx, miny, maxy]
		else:
			hasil += "F%d cyan n=0\n" % fr
	var f := FileAccess.open(ProjectSettings.globalize_path("res://_tools/tmp_tembak_bbox.txt"), FileAccess.WRITE)
	f.store_string(hasil)
	f.close()
	get_tree().quit()
