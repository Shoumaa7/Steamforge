@tool
extends Line2D

@export var simpul: Array[Marker2D]

@onready var _lapisan: Line2D = $LapisanTembaga


func _ready() -> void:
	_perbarui_pipa()
	set_process(Engine.is_editor_hint())


func _process(_delta: float) -> void:
	_perbarui_pipa()


func _perbarui_pipa() -> void:
	if not simpul.is_empty():
		var jalur := PackedVector2Array()
		for titik in simpul:
			if is_instance_valid(titik):
				jalur.append(to_local(titik.global_position))
		if jalur != points:
			points = jalur
	if _lapisan.points != points:
		_lapisan.points = points
