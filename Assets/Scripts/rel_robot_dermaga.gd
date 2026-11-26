@tool
extends Node2D
## Rel visual robot. Origin di atas dek jembatan, pada tepi kiri segmen.

const PLATFORM := preload("res://Assets/Sprite/Objek/RobotDermaga/platform-rel-tembaga.png")
const LEBAR_PETAK := 480.0
const Y_REL := -156.0

@export_range(1, 24) var jumlah_petak := 1:
	set(nilai):
		jumlah_petak = nilai
		queue_redraw()


func _draw() -> void:
	for i in jumlah_petak:
		draw_texture_rect(PLATFORM, Rect2(i * LEBAR_PETAK, Y_REL, LEBAR_PETAK, -Y_REL), false)
