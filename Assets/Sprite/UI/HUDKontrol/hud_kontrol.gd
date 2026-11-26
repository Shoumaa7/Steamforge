extends Control

enum Slot { KLIK_KIRI, KLIK_KANAN, E, Q }

const IKON_SLOT := {
	Slot.KLIK_KIRI: ^"%IkonKlikKiri",
	Slot.KLIK_KANAN: ^"%IkonKlikKanan",
	Slot.E: ^"%IkonE",
	Slot.Q: ^"%IkonQ",
}
const AREA_IKON_SENJATA := Rect2(16.0, 12.0, 35.0, 33.0)
const AREA_IKON_SKILL := Rect2(12.0, 11.0, 43.0, 35.0)
const JARAK_TERTEKAN := 3.0
const SKALA_TERTEKAN := Vector2(0.95, 0.95)
const WARNA_TERTEKAN := Color(0.83, 0.74, 0.67)
const DURASI_LEPAS := 0.12
const MATERIAL_ITEM_HABIS := preload("ikon-item-habis.tres")

var _tween_lepas: Dictionary[TextureRect, Tween] = {}
var _label_cooldown: Dictionary[int, Label] = {}
var _tween_pesan: Tween
@onready var _panel_pesan: CenterContainer = $Pesan
@onready var _teks_pesan: Label = $Pesan/Panel/Teks
@onready var _label_bebas_cooldown: Label = $BebasCooldown
@onready var _label_stok: Dictionary[int, Label] = {
	Slot.E: %StokE,
	Slot.Q: %StokQ,
}

@onready var _tombol_keyboard: Dictionary[Key, TextureRect] = {
	KEY_A: $Gerak/Kiri/Visual,
	KEY_SPACE: $Gerak/Lompat/Visual,
	KEY_D: $Gerak/Kanan/Visual,
	KEY_E: $Serangan/Tombol/E/Visual,
	KEY_Q: $Serangan/Tombol/Q/Visual,
}
@onready var _tombol_mouse: Dictionary[MouseButton, TextureRect] = {
	MOUSE_BUTTON_LEFT: $Serangan/Mouse/KlikKiri/Visual,
	MOUSE_BUTTON_RIGHT: $Serangan/Mouse/KlikKanan/Visual,
}


func _ready() -> void:
	get_window().focus_exited.connect(_reset_tombol)
	for slot: int in [Slot.KLIK_KIRI, Slot.KLIK_KANAN]:
		var ikon := get_node(IKON_SLOT[slot]) as TextureRect
		var label := Label.new()
		label.name = "Cooldown"
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_constant_override("outline_size", 4)
		label.hide()
		ikon.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_label_cooldown[slot] = label


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_node_ready():
		_reset_tombol()


func _input(event: InputEvent) -> void:
	var tampilan: TextureRect
	if event is InputEventKey and not event.is_echo():
		var tombol: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		tampilan = _tombol_keyboard.get(tombol)
	elif event is InputEventMouseButton:
		tampilan = _tombol_mouse.get(event.button_index)
	if tampilan == null:
		return

	var tween: Tween = _tween_lepas.get(tampilan)
	if tween != null:
		tween.kill()
		_tween_lepas.erase(tampilan)

	if event.is_pressed():
		tampilan.pivot_offset = tampilan.size * 0.5
		_atur_tekanan(1.0, tampilan)
	elif tampilan.position.y > 0.0:
		var tekanan_awal := tampilan.position.y / JARAK_TERTEKAN
		tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_method(_atur_tekanan.bind(tampilan), tekanan_awal, 0.0, DURASI_LEPAS)
		_tween_lepas[tampilan] = tween


func _atur_tekanan(tekanan: float, tampilan: TextureRect) -> void:
	tampilan.position.y = JARAK_TERTEKAN * tekanan
	tampilan.scale = Vector2.ONE.lerp(SKALA_TERTEKAN, tekanan)
	tampilan.modulate = Color.WHITE.lerp(WARNA_TERTEKAN, tekanan)


func _reset_tombol() -> void:
	for tween in _tween_lepas.values():
		tween.kill()
	_tween_lepas.clear()
	for tampilan in _tombol_keyboard.values() + _tombol_mouse.values():
		_atur_tekanan(0.0, tampilan)


func set_cooldown(slot: Slot, sisa: float) -> void:
	var label: Label = _label_cooldown.get(slot)
	if label == null:
		return
	var ikon := label.get_parent() as TextureRect
	var aktif := sisa > 0.0 and ikon.texture != null
	label.visible = aktif
	ikon.self_modulate = Color(0.40, 0.38, 0.40) if aktif else Color.WHITE
	if aktif:
		label.text = _format_waktu(sisa)


func set_item_konsumsi(slot: Slot, ikon: Texture2D, jumlah: int) -> void:
	var label: Label = _label_stok.get(slot)
	if label == null:
		return
	set_ikon_skill(slot, ikon)
	var tampilan := get_node(IKON_SLOT[slot]) as TextureRect
	tampilan.material = MATERIAL_ITEM_HABIS if ikon != null and jumlah == 0 else null
	label.visible = ikon != null
	label.text = str(jumlah)
	label.self_modulate = Color("#b9b7b6") if jumlah == 0 else Color.WHITE


func tampilkan_pesan(teks: String, durasi: float = 2.2, saat_jeda: bool = false) -> void:
	if _tween_pesan and _tween_pesan.is_valid():
		_tween_pesan.kill()
	_teks_pesan.text = teks
	_panel_pesan.show()
	_tween_pesan = create_tween()
	if saat_jeda:
		_tween_pesan.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_pesan.tween_property(_panel_pesan, "modulate:a", 1.0, 0.2)
	_tween_pesan.tween_interval(durasi)
	_tween_pesan.tween_property(_panel_pesan, "modulate:a", 0.0, 0.5)
	_tween_pesan.tween_callback(_panel_pesan.hide)


func set_waktu_bebas_cooldown(sisa: float) -> void:
	_label_bebas_cooldown.visible = sisa > 0.0
	if _label_bebas_cooldown.visible:
		_label_bebas_cooldown.text = "Tanpa cooldown  %s dtk" % _format_waktu(sisa)


func _format_waktu(sisa: float) -> String:
	return "%.1f" % (ceilf(sisa * 10.0 - 0.00001) / 10.0)


## Isi slot saat equip. Teruskan null untuk mengosongkannya kembali.
func set_ikon_senjata(slot: Slot, ikon: Texture2D) -> void:
	_atur_ikon_slot(slot, ikon, AREA_IKON_SENJATA)


## Isi seluruh bidang gelap slot dengan tekstur skill bersudut potong.
func set_ikon_skill(slot: Slot, ikon: Texture2D) -> void:
	_atur_ikon_slot(slot, ikon, AREA_IKON_SKILL)


func _atur_ikon_slot(slot: Slot, ikon: Texture2D, area: Rect2) -> void:
	if not IKON_SLOT.has(slot):
		return
	var tampilan := get_node(IKON_SLOT[slot]) as TextureRect
	tampilan.position = area.position
	tampilan.size = area.size
	tampilan.texture = ikon
