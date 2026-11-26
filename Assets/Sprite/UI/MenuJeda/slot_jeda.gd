extends Panel

const MATERIAL_ITEM_HABIS := preload("res://Assets/Sprite/UI/HUDKontrol/ikon-item-habis.tres")

var menu: CanvasLayer
var indeks := -1
var petunjuk: StringName
var nama_slot := ""
var warna_petunjuk := Color("#9d795e")
var _ikon: TextureRect
var _jumlah: Label
var _dipilih := false
var _info_item: Dictionary = {}
var _rincian_item: Dictionary = {}
var _stok_habis := false
var _tooltip_item: PanelContainer


func _ready() -> void:
	_ikon = TextureRect.new()
	_ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ikon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ikon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_ikon)
	_ikon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ikon.offset_left = 4
	_ikon.offset_top = 4
	_ikon.offset_right = -4
	_ikon.offset_bottom = -4

	_jumlah = Label.new()
	_jumlah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jumlah.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_jumlah.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_jumlah.add_theme_font_size_override("font_size", 13)
	_jumlah.add_theme_color_override("font_outline_color", Color("#21140e"))
	_jumlah.add_theme_constant_override("outline_size", 5)
	_jumlah.hide()
	add_child(_jumlah)
	_jumlah.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_jumlah.offset_left = -48.0
	_jumlah.offset_right = -4.0
	_jumlah.offset_top = -20.0
	_jumlah.offset_bottom = -1.0

	mouse_entered.connect(_munculkan_tooltip)
	mouse_exited.connect(_sembunyikan_tooltip)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_sembunyikan_tooltip()
	)


func tampilkan(info: Dictionary, jumlah: int = 1, rincian: Dictionary = {}) -> void:
	_info_item = info
	_rincian_item = rincian
	var tekstur := info.get("ikon") as Texture2D
	_stok_habis = tekstur != null and jumlah == 0
	_ikon.texture = tekstur
	_ikon.material = MATERIAL_ITEM_HABIS if _stok_habis else null
	_jumlah.visible = tekstur != null and jumlah != 1
	_jumlah.text = str(jumlah)
	tooltip_text = nama_slot if info.is_empty() else ""
	mouse_default_cursor_shape = Control.CURSOR_DRAG if tekstur and indeks >= 0 else Control.CURSOR_ARROW
	_munculkan_tooltip()
	queue_redraw()


func _munculkan_tooltip() -> void:
	_sembunyikan_tooltip()
	if _info_item.is_empty() or not is_visible_in_tree():
		return
	var viewport := get_viewport()
	if viewport.gui_get_hovered_control() != self or viewport.gui_is_dragging():
		return

	_tooltip_item = PanelContainer.new()
	_tooltip_item.top_level = true
	_tooltip_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_item.add_theme_stylebox_override("panel", get_theme_stylebox("panel", "TooltipPanel"))
	_tooltip_item.add_child(menu.buat_tooltip_item(_info_item, _rincian_item, _stok_habis))
	add_child(_tooltip_item)

	var ukuran := _tooltip_item.get_combined_minimum_size()
	var ruang := viewport.get_visible_rect()
	var area_slot := get_global_transform_with_canvas() * Rect2(Vector2.ZERO, size)
	var posisi := Vector2(area_slot.get_center().x + 12, area_slot.end.y + 8)
	if posisi.y + ukuran.y > ruang.end.y:
		posisi.y = area_slot.position.y - ukuran.y - 8
	_tooltip_item.size = ukuran
	_tooltip_item.position = posisi.clamp(ruang.position, (ruang.end - ukuran).max(ruang.position))


func _sembunyikan_tooltip() -> void:
	if _tooltip_item != null:
		_tooltip_item.hide()
		_tooltip_item.queue_free()
		_tooltip_item = null


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAG_BEGIN:
			_sembunyikan_tooltip()
		NOTIFICATION_DRAG_END:
			_munculkan_tooltip.call_deferred()


func atur_dipilih(dipilih: bool) -> void:
	_dipilih = dipilih
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if indeks >= 0 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		menu.pilih_item(indeks)


func _get_drag_data(_posisi: Vector2) -> Variant:
	if indeks < 0 or _ikon.texture == null:
		return null
	var preview := TextureRect.new()
	preview.texture = _ikon.texture
	preview.material = _ikon.material
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size = Vector2(54, 54)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_drag_preview(preview)
	return self


func _can_drop_data(_posisi: Vector2, data: Variant) -> bool:
	if indeks < 0 or not data is Panel or not is_instance_valid(data):
		return false
	if data.get_script() != get_script() or data.menu != menu:
		return false
	return menu.boleh_pindah(data.indeks, indeks)


func _drop_data(_posisi: Vector2, data: Variant) -> void:
	menu.pindah_item(data.indeks, indeks)


func _draw() -> void:
	if _dipilih:
		draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("#f9c46b"), false, 2.0)
	if _ikon != null and _ikon.texture != null:
		return
	draw_set_transform((size * 0.5).floor())
	match petunjuk:
		&"kepala":
			_garis([Vector2(-12, 3), Vector2(-12, -2), Vector2(-8, -9), Vector2(0, -12),
				Vector2(8, -9), Vector2(12, -2), Vector2(12, 3), Vector2(8, 3),
				Vector2(8, 9), Vector2(4, 9), Vector2(4, 3), Vector2(-4, 3),
				Vector2(-4, 9), Vector2(-8, 9), Vector2(-8, 3), Vector2(-12, 3)])
			draw_line(Vector2(-7, -2), Vector2(7, -2), warna_petunjuk, 1.5, true)
		&"badan":
			_garis([Vector2(-14, -7), Vector2(-7, -11), Vector2(-4, -7), Vector2(4, -7),
				Vector2(7, -11), Vector2(14, -7), Vector2(11, -1), Vector2(8, -1),
				Vector2(8, 9), Vector2(-8, 9), Vector2(-8, -1), Vector2(-11, -1), Vector2(-14, -7)])
			_garis([Vector2(-4, 1), Vector2(0, 4), Vector2(4, 1)])
		&"tangan":
			_garis([Vector2(-7, 10), Vector2(-8, 4), Vector2(-12, -1), Vector2(-10, -4),
				Vector2(-5, -1), Vector2(-5, -9), Vector2(-2, -10), Vector2(0, -8),
				Vector2(2, -12), Vector2(5, -11), Vector2(6, -7), Vector2(9, -8),
				Vector2(11, -5), Vector2(10, 3), Vector2(7, 6), Vector2(6, 10), Vector2(-7, 10)])
			draw_line(Vector2(-6, 6), Vector2(7, 6), warna_petunjuk, 1.5, true)
		&"kaki":
			_garis([Vector2(-9, -10), Vector2(2, -10), Vector2(2, -2), Vector2(9, 0),
				Vector2(13, 5), Vector2(13, 9), Vector2(-10, 9), Vector2(-10, -3), Vector2(-9, -10)])
			draw_line(Vector2(-9, 5), Vector2(12, 5), warna_petunjuk, 1.5, true)


func _garis(titik: PackedVector2Array) -> void:
	draw_polyline(titik, warna_petunjuk, 1.7, true)
