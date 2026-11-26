extends Node

func _bbox(img: Image) -> String:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var minx: int = w
	var miny: int = h
	var maxx: int = -1
	var maxy: int = -1
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.1:
				if x < minx: minx = x
				if x > maxx: maxx = x
				if y < miny: miny = y
				if y > maxy: maxy = y
	return "ukuran=%dx%d bbox x:%d..%d y:%d..%d (lebar=%d tinggi=%d)" % [w, h, minx, maxx, miny, maxy, maxx - minx + 1, maxy - miny + 1]

func _ready() -> void:
	var baris: PackedStringArray = []
	var setting: Texture2D = load("res://Assets/Sprite/UI/gameOver/setting.png")
	var keluar: Texture2D = load("res://Assets/Sprite/UI/gameOver/exit.png")
	var play: Texture2D = load("res://Assets/Sprite/UI/play.png")
	baris.append("setting: " + _bbox(setting.get_image()))
	baris.append("exit: " + _bbox(keluar.get_image()))
	var img_play: Image = play.get_image()
	baris.append("play sheet ukuran=%dx%d" % [img_play.get_width(), img_play.get_height()])
	var frame0: Image = img_play.get_region(Rect2i(0, 0, 512, 224))
	baris.append("play frame0: " + _bbox(frame0))
	var fa := FileAccess.open(ProjectSettings.globalize_path("res://_tools/hasil_ujung.txt"), FileAccess.WRITE)
	fa.store_string("\n".join(baris))
	fa.close()
	get_tree().quit()
