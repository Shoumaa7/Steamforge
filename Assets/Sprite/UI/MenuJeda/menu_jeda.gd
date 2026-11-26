extends CanvasLayer

const UI := "res://Assets/Sprite/UI/"
const FONT := preload("res://Assets/Font/CakraFetch/ChakraPetch-Bold.ttf")
const FONT_ISI := preload("res://Assets/Font/CakraFetch/ChakraPetch-Regular.ttf")
const SLOT := preload("slot_jeda.gd")
const RESEP_CAPIT := preload("res://Assets/Item/Resep/capit-hologram.tres")
const PICKUP_ITEM := preload("res://Assets/Item/Pickup/pickup_item.gd")
const BLUR := preload("res://Assets/Shaders/blur.gdshader")
const LOGO := preload("tekstur/logo-32.tres")
const POTRET := preload("tekstur/potret.png")
const RESUME := preload("tekstur/resume.png")
const RETRY := preload("tekstur/retry.png")
const SETTINGS := preload("tekstur/settings.png")
const EXIT := preload("tekstur/exit.png")

const KANVAS := Vector2(1088, 584)
const IVORY := Color("#f6dfb9")
const COPPER := Color("#af7850")
const GARIS_PANEL := Color("#26150e")
const WAJAH_PANEL := Color("#925e3a")
const DASAR_SLOT := Color("#2c1a13")
const JENIS_ITEM := {
	&"senjata": "SENJATA",
	&"konsumsi": "ITEM KONSUMSI",
	&"kunci": "KUNCI",
	&"bahan": "BAHAN CRAFTING",
}
const AREA_EQUIPMENT := Rect2(293, 0, 453, 338)
const AREA_CRAFTING := Rect2(762, 0, 326, 338)
const AREA_INVENTORY := Rect2(293, 358, 795, 211)

var _slot: Array[Panel] = []
var _papan: Control
var _jumlah: Label
var _resume: TextureButton
var _logo: AnimatedSprite2D
var _settings: ColorRect
var _pemain: Node2D
var _slot_bahan: SLOT
var _slot_hasil: SLOT
var _jumlah_bahan: Label
var _status_craft: Label
var _tombol_craft: Button
var _tombol_buang: Button
var _dipilih := -1
var _tema_tooltip := _buat_tema_tooltip()


func _ready() -> void:
	hide()
	_slot.resize(GameState.JUMLAH_SLOT)
	_pemain = get_tree().get_first_node_in_group("player")
	_buat_latar()
	_buat_navigasi()
	_buat_equipment()
	_buat_crafting()
	_buat_inventori()
	_buat_settings()
	GameState.item_berubah.connect(_perbarui_inventori)
	_perbarui_inventori()
	get_viewport().size_changed.connect(_tata_ulang)
	_tata_ulang()


func _input(event: InputEvent) -> void:
	var tombol_pause := event.is_action_pressed("ui_cancel")
	if event is InputEventKey and event.pressed:
		tombol_pause = tombol_pause or event.physical_keycode == KEY_PAUSE
	if not tombol_pause or event.is_echo():
		return
	if _settings.visible:
		_tutup_settings()
	elif visible:
		_atur_jeda(false)
	elif not buka_menu():
		return
	get_viewport().set_input_as_handled()


func buka_menu() -> bool:
	if get_tree().paused or _pemain == null or _pemain.get("is_dead") or _pemain.get("mode_selesai"):
		return false
	_atur_jeda(true)
	return true


func _atur_jeda(jeda: bool) -> void:
	visible = jeda
	get_tree().paused = jeda
	if jeda:
		_logo.play(&"default")
		_resume.grab_focus()
	else:
		_logo.stop()
		pilih_item(-1)


func _tata_ulang() -> void:
	var ruang := get_viewport().get_visible_rect().size
	var faktor := minf(1.0, minf(ruang.x / KANVAS.x, ruang.y / KANVAS.y))
	_papan.scale = Vector2.ONE * faktor
	_papan.position = ((ruang - KANVAS * faktor) * 0.5).floor()


func _buat_latar() -> void:
	var salinan := BackBufferCopy.new()
	salinan.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(salinan)
	var latar := ColorRect.new()
	var blur := ShaderMaterial.new()
	blur.shader = BLUR
	blur.set_shader_parameter("blur_amount", 2.7)
	blur.set_shader_parameter("darken_color", Color(0.026, 0.021, 0.022, 0.64))
	latar.material = blur
	add_child(latar)
	latar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_papan = Control.new()
	_papan.size = KANVAS
	_papan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_papan.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_papan)


func _buat_navigasi() -> void:
	_logo = AnimatedSprite2D.new()
	_logo.name = "Logo"
	_logo.sprite_frames = LOGO
	_logo.position = Vector2(125, 96)
	_logo.scale = Vector2.ONE * (250.0 / 495.0)
	_papan.add_child(_logo)

	_resume = _tombol_gambar("Resume", RESUME, Rect2(13, 197, 224, 70))
	_resume.tooltip_text = "Lanjutkan permainan"
	_resume.pressed.connect(_atur_jeda.bind(false))
	var retry := _tombol_gambar("Retry", RETRY, Rect2(40, 291, 170, 45))
	retry.pressed.connect(func() -> void:
		_atur_jeda(false)
		get_tree().reload_current_scene()
	)
	var setting := _tombol_gambar("Settings", SETTINGS, Rect2(40, 364, 170, 45))
	setting.pressed.connect(func() -> void:
		_settings.show()
		_settings.get_node("Panel/Isi/Volume Utama").grab_focus()
	)
	var keluar := _tombol_gambar("Exit", EXIT, Rect2(40, 437, 170, 45))
	keluar.pressed.connect(func() -> void:
		_atur_jeda(false)
		GameState.reset_permainan()
		get_tree().change_scene_to_file("res://Assets/Scenes/menu_utama.tscn")
	)


func _buat_equipment() -> void:
	var tengah := AREA_EQUIPMENT.get_center().x
	_bingkai_panel(AREA_EQUIPMENT, 15.0, WAJAH_PANEL)
	_plakat_judul(Rect2(tengah - 129, 0, 258, 49), "EQUIPMENT")
	_gambar(POTRET, Rect2(tengah - 60, 72, 120, 228))

	var nama_kiri := ["Kepala", "Tangan kiri A", "Tangan kiri B", "Kaki kiri"]
	var nama_kanan := ["Badan", "Tangan kanan A", "Tangan kanan B", "Kaki kanan"]
	var jenis_kiri := [&"kepala", &"tangan", &"tangan", &"kaki"]
	var jenis_kanan := [&"badan", &"tangan", &"tangan", &"kaki"]
	for baris in 4:
		var y := 62.0 + 69.0 * baris
		var kiri := Rect2(tengah - 184, y, 64, 52)
		var kanan := Rect2(tengah + 120, y, 64, 52)
		var indeks_kiri := GameState.JUMLAH_SLOT_INVENTORI + baris
		var indeks_kanan := GameState.JUMLAH_SLOT_INVENTORI + 4 + baris
		var senjata := GameState.slot_menerima_senjata(indeks_kiri)
		_buat_slot(kiri, indeks_kiri, jenis_kiri[baris], nama_kiri[baris], senjata)
		var konsumsi := GameState.slot_menerima_konsumsi(indeks_kanan)
		_buat_slot(kanan, indeks_kanan, jenis_kanan[baris], nama_kanan[baris], konsumsi)
		if konsumsi:
			var tombol := "E" if indeks_kanan == GameState.SLOT_KANAN_A else "Q"
			_teks(tombol, Rect2(kanan.position.x - 30, kanan.get_center().y - 11, 24, 22),
				17, Color("#a7f3cf"), HORIZONTAL_ALIGNMENT_CENTER)
		if senjata:
			var arah := "kiri" if indeks_kiri == GameState.SLOT_KIRI_A else "kanan"
			var key := load(UI + "HUDKontrol/ikon-klik-%s.png" % arah) as Texture2D
			_gambar(key, Rect2(kiri.end.x + 9, kiri.get_center().y - 8, 15, 16))


func _buat_crafting() -> void:
	var tengah := AREA_CRAFTING.get_center().x
	var bahan_x := tengah - 72.0
	var hasil_x := tengah + 72.0
	_bingkai_panel(AREA_CRAFTING, 15.0, WAJAH_PANEL)
	_plakat_judul(Rect2(tengah - 129, 0, 258, 49), "CRAFTING", true)
	_teks("BAHAN", Rect2(bahan_x - 54, 68, 108, 24), 15, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_teks("HASIL", Rect2(hasil_x - 54, 68, 108, 24), 15, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_slot_bahan = _buat_slot(Rect2(bahan_x - 30, 97, 60, 60)) as SLOT
	_slot_bahan.name = "SlotBahan"
	_slot_hasil = _buat_slot(Rect2(hasil_x - 30, 97, 60, 60)) as SLOT
	_slot_hasil.name = "SlotHasil"
	_teks("→", Rect2(tengah - 22, 97, 44, 60), 26, IVORY, HORIZONTAL_ALIGNMENT_CENTER)

	_jumlah_bahan = _teks("", Rect2(bahan_x - 62, 159, 124, 22), 15, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	var bahan := GameState.info_item(RESEP_CAPIT.bahan)
	var hasil := GameState.info_item(RESEP_CAPIT.hasil)
	_teks(bahan.get("nama", ""), Rect2(bahan_x - 69, 181, 138, 23), 14, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_teks(hasil.get("nama", ""), Rect2(hasil_x - 69, 181, 138, 23), 14, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_status_craft = _teks("", Rect2(tengah - 146, 220, 292, 34), 15, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_tombol_craft = _tombol_teks("Craft", Rect2(tengah - 106, 270, 212, 47), 23, Color("#a66129"))
	_tombol_craft.pressed.connect(func() -> void: GameState.craft(RESEP_CAPIT))


func _perbarui_crafting() -> void:
	var bahan := GameState.info_item(RESEP_CAPIT.bahan)
	var hasil := GameState.info_item(RESEP_CAPIT.hasil)
	var tersedia := GameState.jumlah_bahan_inventori(RESEP_CAPIT.bahan)
	_slot_bahan.tampilkan(bahan)
	_slot_hasil.tampilkan(hasil)
	_jumlah_bahan.text = "%d / %d" % [tersedia, RESEP_CAPIT.jumlah_bahan]
	_status_craft.text = GameState.alasan_craft(RESEP_CAPIT)
	_tombol_craft.disabled = not _status_craft.text.is_empty()


func _buat_inventori() -> void:
	_bingkai_panel(AREA_INVENTORY, 10.0, Color("#42281b"))
	var asal := AREA_INVENTORY.position
	_plakat_judul(Rect2(asal + Vector2(10, 0), Vector2(216, 44)), "INVENTORY")
	var kapasitas := Rect2(AREA_INVENTORY.end.x - 117.0, asal.y + 5, 106, 34)
	_pelat(kapasitas, DASAR_SLOT, GARIS_PANEL, 10, 2)
	_jumlah = _teks("", kapasitas, 14, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	var area_buang := Rect2(kapasitas.position - Vector2(124, 0), Vector2(112, 34))
	_tombol_buang = _tombol_teks("Buang 1", area_buang, 15, Color("#803e2a"))
	_tombol_buang.pressed.connect(_buang_item)
	const KOLOM := 12
	const UKURAN_SLOT := Vector2(60, 44)
	const LANGKAH := UKURAN_SLOT + Vector2(3, 3)
	var lebar_grid := KOLOM * LANGKAH.x - 3
	var awal := Vector2(AREA_INVENTORY.get_center().x - lebar_grid * 0.5, asal.y + 55)
	var kisi := Rect2(awal, Vector2(lebar_grid, 3 * LANGKAH.y - 3))
	_pelat(kisi.grow(4), Color("#ae7548"), GARIS_PANEL, 2, 2)
	for i in GameState.JUMLAH_SLOT_INVENTORI:
		@warning_ignore("integer_division")
		var baris := i / KOLOM
		var kotak := Rect2(awal + Vector2(i % KOLOM, baris) * LANGKAH, UKURAN_SLOT)
		_buat_slot(kotak, i, &"", "", false, true)


func _bingkai_panel(area: Rect2, turun: float, warna: Color) -> void:
	var badan := Rect2(area.position + Vector2(0, turun), area.size - Vector2(0, turun))
	_pelat(badan, Color("#673a24"), GARIS_PANEL, 25, 2)
	_pelat(badan.grow(-8), warna, GARIS_PANEL, 17, 2)


func _plakat_judul(area: Rect2, judul: String, roda_gigi := false) -> void:
	_pelat(area, Color("#72452c"), GARIS_PANEL, 17, 2)
	_pelat(area.grow(-5), DASAR_SLOT, GARIS_PANEL, 12, 1)
	var teks := area
	if roda_gigi:
		_buat_roda_gigi(area.position + Vector2(34, 25))
		teks.position.x += 32
		teks.size.x -= 32
	_teks(judul, teks, 23, IVORY, HORIZONTAL_ALIGNMENT_CENTER)


func _buat_roda_gigi(pusat: Vector2) -> void:
	var gigi := PackedVector2Array()
	const SUDUT_GIGI := TAU / 8.0
	for i in 8:
		for sisi in 4:
			var radius := 16.5 if sisi == 1 or sisi == 2 else 12.7
			var sudut := SUDUT_GIGI * (i + sisi * 0.21)
			gigi.append(Vector2.from_angle(sudut) * radius)
	_bentuk(pusat, gigi, Color("#efb55c"))
	var lubang := PackedVector2Array()
	for i in 24:
		lubang.append(Vector2.from_angle(TAU * i / 24.0) * 8.5)
	_bentuk(pusat, lubang, DASAR_SLOT)


func _bentuk(pusat: Vector2, titik: PackedVector2Array, isi: Color) -> void:
	var gambar := Polygon2D.new()
	gambar.position = pusat
	gambar.polygon = titik
	gambar.color = isi
	gambar.antialiased = true
	_papan.add_child(gambar)
	var garis := Line2D.new()
	garis.points = titik
	garis.closed = true
	garis.width = 1.4
	garis.default_color = GARIS_PANEL
	garis.antialiased = true
	gambar.add_child(garis)


func _pelat(area: Rect2, warna: Color, tepi: Color, sudut: int, tebal: int) -> void:
	var pelat := Panel.new()
	pelat.add_theme_stylebox_override("panel", _gaya(warna, tepi, sudut, tebal))
	_tempat(pelat, area)


func _buat_slot(area: Rect2, indeks := -1, jenis: StringName = &"", nama := "",
		senjata := false, kisi := false) -> Panel:
	var slot := SLOT.new()
	slot.menu = self
	slot.indeks = indeks
	slot.petunjuk = jenis
	slot.nama_slot = nama
	slot.warna_petunjuk = Color("#8ddadd") if senjata else Color("#c39978")
	var tepi := Color("#6eb5b9") if senjata else GARIS_PANEL
	var sudut := 0 if kisi else 7
	var tebal := 1 if kisi or senjata else 2
	slot.add_theme_stylebox_override("panel", _gaya(DASAR_SLOT, tepi, sudut, tebal))
	slot.theme = _tema_tooltip
	_tempat(slot, area)
	if indeks >= 0:
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.name = "Slot_%d" % indeks
		_slot[indeks] = slot
	return slot


func boleh_pindah(dari: int, ke: int) -> bool:
	return GameState.boleh_pindah_item(dari, ke)


func pindah_item(dari: int, ke: int) -> void:
	GameState.pindah_item(dari, ke)


func pilih_item(indeks: int) -> void:
	if _dipilih >= 0:
		_slot[_dipilih].atur_dipilih(false)
	_dipilih = indeks if GameState.slot_inventori(indeks) and GameState.item_di_slot(indeks) != &"" else -1
	if _dipilih >= 0:
		_slot[_dipilih].atur_dipilih(true)
	_tombol_buang.disabled = _dipilih < 0
	_tombol_buang.tooltip_text = "Jatuhkan satu unit dari slot terpilih" if _dipilih >= 0 else "Pilih item di inventori untuk dibuang"


func _buang_item() -> void:
	var level := get_tree().current_scene as Node2D
	if not GameState.slot_inventori(_dipilih) or not is_instance_valid(_pemain) or level == null:
		return
	var id := GameState.ambil_dari_slot(_dipilih)
	if id != &"":
		PICKUP_ITEM.jatuhkan(level, id, _pemain.posisi_item(), _pemain)


func _perbarui_inventori() -> void:
	for i in _slot.size():
		var id := GameState.item_di_slot(i)
		var info := GameState.info_item(id)
		var tujuan := _slot[i] as SLOT
		tujuan.tampilkan(info, GameState.jumlah_di_slot(i), _rincian_item(id, info))
	_jumlah.text = "%02d / %02d" % [GameState.jumlah_item_inventori(), GameState.JUMLAH_SLOT_INVENTORI]
	pilih_item(_dipilih)
	_perbarui_crafting()


func _rincian_item(id: StringName, info: Dictionary) -> Dictionary:
	match info.get("jenis"):
		&"senjata":
			var statistik := info
			if is_instance_valid(_pemain) and _pemain.has_method("statistik_senjata"):
				statistik = _pemain.statistik_senjata(id)
			var jeda := str(statistik["cooldown"]).trim_suffix(".0").replace(".", ",")
			return {
				"DAMAGE": "%d HP per hit" % statistik["damage"],
				"COOLDOWN": "%s detik" % jeda,
			}
		&"konsumsi":
			return {"EFEK": info["efek"]}
		&"kunci":
			return {"KEGUNAAN": info["kegunaan"]}
		&"bahan":
			if id == RESEP_CAPIT.bahan:
				var hasil := GameState.info_item(RESEP_CAPIT.hasil)
				return {"KEGUNAAN": "Butuh %d serpihan untuk merakit 1 %s." % [
					RESEP_CAPIT.jumlah_bahan, hasil["nama"]
				]}
	return {}


func _buat_tema_tooltip() -> Theme:
	var tema := Theme.new()
	var bingkai := _gaya(DASAR_SLOT, COPPER, 8, 2)
	bingkai.shadow_color = Color(0.06, 0.03, 0.02, 0.72)
	bingkai.shadow_size = 4
	bingkai.shadow_offset = Vector2(0, 2)
	tema.set_stylebox("panel", "TooltipPanel", bingkai)
	tema.set_font("font", "TooltipLabel", FONT)
	tema.set_color("font_color", "TooltipLabel", IVORY)
	return tema


func buat_tooltip_item(info: Dictionary, rincian: Dictionary, stok_habis: bool) -> Control:
	var isi := VBoxContainer.new()
	isi.name = "RincianItem"
	isi.custom_minimum_size.x = 280
	isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	isi.add_theme_constant_override("separation", 8)

	var kepala := HBoxContainer.new()
	kepala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kepala.add_theme_constant_override("separation", 10)
	isi.add_child(kepala)

	var pelat_ikon := PanelContainer.new()
	pelat_ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gaya_ikon := _gaya(Color("#42281b"), COPPER, 6, 1)
	gaya_ikon.set_content_margin_all(4)
	pelat_ikon.add_theme_stylebox_override("panel", gaya_ikon)
	kepala.add_child(pelat_ikon)

	var ikon := TextureRect.new()
	ikon.custom_minimum_size = Vector2(36, 36)
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ikon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ikon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ikon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ikon.texture = info.get("ikon")
	pelat_ikon.add_child(ikon)

	var judul := VBoxContainer.new()
	judul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	judul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	judul.alignment = BoxContainer.ALIGNMENT_CENTER
	judul.add_theme_constant_override("separation", 1)
	kepala.add_child(judul)
	judul.add_child(_label_tooltip(info["nama"], 19, IVORY, FONT, 226))
	judul.add_child(_label_tooltip(JENIS_ITEM.get(info["jenis"], "ITEM"), 12, Color("#eab77d")))
	isi.add_child(_label_tooltip(info["deskripsi"], 15, IVORY, FONT_ISI, 280))

	if not rincian.is_empty():
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gaya := _gaya(Color("#42281b"), Color("#775037"), 5, 1)
		gaya.set_content_margin_all(7)
		panel.add_theme_stylebox_override("panel", gaya)
		isi.add_child(panel)
		var daftar := VBoxContainer.new()
		daftar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		daftar.add_theme_constant_override("separation", 3)
		panel.add_child(daftar)
		for nama: String in rincian:
			var baris := HBoxContainer.new()
			baris.mouse_filter = Control.MOUSE_FILTER_IGNORE
			baris.add_theme_constant_override("separation", 6)
			daftar.add_child(baris)
			var label := _label_tooltip(nama, 12, Color("#eab77d"))
			label.custom_minimum_size.x = 72
			baris.add_child(label)
			var nilai := _label_tooltip(rincian[nama], 14, IVORY, FONT, 188)
			nilai.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			baris.add_child(nilai)

	if stok_habis:
		var pesan := "Stok habis. Ambil item sejenis untuk mengisi slot ini."
		isi.add_child(_label_tooltip(pesan, 13, Color("#eab77d"), FONT_ISI, 280))
	return isi


func _label_tooltip(teks: String, ukuran: int, warna: Color, font: Font = FONT,
		lebar := 0.0) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", ukuran)
	label.add_theme_color_override("font_color", warna)
	# PopupPanel mengukur konten sebelum VBox mendapat ukuran dari viewport.
	label.text = _bungkus_tooltip(teks, font, ukuran, lebar) if lebar > 0 else teks
	return label


func _bungkus_tooltip(teks: String, font: Font, ukuran: int, lebar: float) -> String:
	var hasil := PackedStringArray()
	var baris := ""
	for kata in teks.split(" ", false):
		var calon := kata if baris.is_empty() else baris + " " + kata
		if not baris.is_empty() and font.get_string_size(calon, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x > lebar:
			hasil.append(baris)
			baris = kata
		else:
			baris = calon
	hasil.append(baris)
	return "\n".join(hasil)


func _buat_settings() -> void:
	_settings = ColorRect.new()
	_settings.color = Color(0.08, 0.045, 0.03, 0.78)
	_tempat(_settings, Rect2(Vector2.ZERO, KANVAS))
	_settings.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override("panel", _gaya(Color("#342319"), COPPER, 10, 2))
	_settings.add_child(panel)
	panel.position = Vector2(351, 160)
	panel.size = Vector2(386, 264)
	var isi := VBoxContainer.new()
	isi.name = "Isi"
	isi.add_theme_constant_override("separation", 7)
	panel.add_child(isi)
	var judul := Label.new()
	judul.text = "SETTINGS"
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_font_override("font", FONT)
	judul.add_theme_font_size_override("font_size", 22)
	isi.add_child(judul)
	_slider_volume(isi, "Volume Utama", AudioManager.BUS_MASTER)
	_slider_volume(isi, "Musik", AudioManager.BUS_MUSIK)
	_slider_volume(isi, "Efek Suara", AudioManager.BUS_SFX)
	var kembali := Button.new()
	kembali.text = "Kembali"
	kembali.pressed.connect(_tutup_settings)
	isi.add_child(kembali)
	AudioManager.pasang_tombol(kembali)
	_settings.hide()


func _slider_volume(induk: VBoxContainer, nama: String, bus: String) -> void:
	var label := Label.new()
	label.text = nama
	label.add_theme_font_override("font", FONT)
	induk.add_child(label)
	var slider := HSlider.new()
	slider.name = nama
	slider.custom_minimum_size.y = 20
	slider.value = AudioManager.get_volume(bus) * 100.0
	slider.value_changed.connect(func(nilai: float) -> void:
		AudioManager.set_volume(bus, nilai / 100.0)
	)
	induk.add_child(slider)


func _tutup_settings() -> void:
	AudioManager.simpan_pengaturan()
	_settings.hide()
	_papan.get_node("Settings").grab_focus()


func _gaya(isi: Color, bingkai: Color, radius: int, garis: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = isi
	style.border_color = bingkai
	style.set_border_width_all(garis)
	style.set_corner_radius_all(radius)
	style.corner_detail = 1
	style.set_content_margin_all(12.0)
	return style


func _teks(teks: String, area: Rect2, ukuran: int, warna := IVORY,
		perataan := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", ukuran)
	label.add_theme_color_override("font_color", warna)
	label.add_theme_color_override("font_outline_color", Color("#21140e"))
	label.add_theme_constant_override("outline_size", 2)
	label.text = teks
	label.horizontal_alignment = perataan
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tempat(label, area)
	return label


func _gambar(tekstur: Texture2D, area: Rect2) -> void:
	var gambar := TextureRect.new()
	gambar.texture = tekstur
	gambar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gambar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tempat(gambar, area)


func _tombol_gambar(nama: String, tekstur: Texture2D, area: Rect2) -> TextureButton:
	var tombol := TextureButton.new()
	tombol.name = nama
	tombol.tooltip_text = nama
	tombol.texture_normal = tekstur
	tombol.ignore_texture_size = true
	tombol.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	tombol.mouse_entered.connect(func() -> void:
		tombol.self_modulate = Color(1.12, 1.07, 0.97)
	)
	tombol.mouse_exited.connect(func() -> void: tombol.self_modulate = Color.WHITE)
	_tempat(tombol, area)
	tombol.mouse_filter = Control.MOUSE_FILTER_STOP
	AudioManager.pasang_tombol(tombol)
	return tombol


func _tombol_teks(nama: String, area: Rect2, ukuran: int, warna: Color) -> Button:
	var tombol := Button.new()
	tombol.text = nama
	tombol.add_theme_font_override("font", FONT)
	tombol.add_theme_font_size_override("font_size", ukuran)
	tombol.add_theme_color_override("font_color", IVORY)
	tombol.add_theme_color_override("font_hover_color", Color.WHITE)
	tombol.add_theme_color_override("font_disabled_color", Color("#c6a88d"))
	tombol.add_theme_stylebox_override("normal", _gaya(warna, GARIS_PANEL, 7, 2))
	tombol.add_theme_stylebox_override("hover", _gaya(warna.lightened(0.17), GARIS_PANEL, 7, 2))
	tombol.add_theme_stylebox_override("pressed", _gaya(warna.darkened(0.15), GARIS_PANEL, 7, 2))
	tombol.add_theme_stylebox_override("disabled", _gaya(Color("#53372b"), GARIS_PANEL, 7, 2))
	_tempat(tombol, area)
	tombol.mouse_filter = Control.MOUSE_FILTER_STOP
	AudioManager.pasang_tombol(tombol)
	return tombol


func _tempat(node: Control, area: Rect2) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_papan.add_child(node)
	node.position = area.position
	node.size = area.size
