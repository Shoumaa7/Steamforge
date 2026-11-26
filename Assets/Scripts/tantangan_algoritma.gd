extends Node2D
## Tantangan pemrograman robot pada rel atas Area 1-1.

enum Perintah { MAJU, LOMPAT, TEMBAK }

const KONSOL := preload("res://Assets/Scripts/panel_robot_dermaga.gd")
const REL := preload("res://Assets/Scripts/rel_robot_dermaga.gd")
const BALOK := preload("res://Assets/Sprite/Objek/RobotDermaga/balok_algoritma.gd")
const PECAHAN_ROBOT := preload("res://Assets/Sprite/Objek/RobotDermaga/pecahan_robot_dermaga.gd")
const PEMAIN := preload("res://Assets/Scripts/player.gd")
const PROGRAM_UI := preload("res://Assets/Sprite/UI/ProgramRobot/program_robot.gd")
const HUD := preload("res://Assets/Sprite/UI/HUDKontrol/hud_kontrol.gd")
const KUNCI := &"kunci_algoritma"
const JUMLAH_PETAK := 18
const CELAH := [2, 8, 14]
const TUJUAN := JUMLAH_PETAK - 1
const BATAS_PROGRAM := 26
const PETUNJUK := "Tembak dari petak di kiri target. Balok 2 tembakan · Kepiting 1 tembakan."
const KAMERA_REL := -18.0
const KAMERA_DEK := 48.0
const WARNA_AKTIF := Color("#a7ffd3")
const JARAK_BELAKANG_ROBOT := 340.0
const JEDA_SEBELUM_TELEPORT := 1.4
const DURASI_TIRAI := 0.4

@onready var _robot: Node2D = $Perangkat/RobotDermaga
@onready var _gambar_robot: Sprite2D = $Perangkat/RobotDermaga/SpriteSiaga
@onready var _bahan_roda := _gambar_robot.material as ShaderMaterial
@onready var _posisi_gambar := _gambar_robot.position
@onready var _terminal: Sprite2D = $Perangkat/TerminalTujuan
@onready var _turun: Marker2D = $Perangkat/TurunRel
@onready var _mendarat: Marker2D = $Perangkat/Mendarat
@onready var _ambil: Marker2D = $Perangkat/AmbilKunci
@onready var _brankas: Node2D = $Perangkat/BrankasKunci
@onready var _kunci: Sprite2D = $Perangkat/BrankasKunci/Kunci
@onready var _posisi_kunci := _kunci.position
@onready var _skala_kunci := _kunci.scale

var _pemain: PEMAIN
var _hud: HUD
var _lapisan_pemain: CanvasLayer
var _kamera_pemain: Camera2D
var _kamera: Camera2D
var _ui: PROGRAM_UI
var _petunjuk_konsol: Label
var _peluru: Line2D
var _pecahan_robot: PECAHAN_ROBOT
var _sasaran: Dictionary[int, Node2D] = {}
var _sisa: Dictionary[int, int] = {}
var _program: Array[int] = []
var _tween: Tween
var _terbuka := false
var _berjalan := false
var _hud_sebelumnya_terlihat := true
var _petak := 0
var _langkah := 0
var _sudut_roda := 0.0
var _tirai: ColorRect
var _teleport_berjalan := false


func _ready() -> void:
	_pemain = get_tree().get_first_node_in_group(&"player") as PEMAIN
	if _pemain == null:
		set_physics_process(false)
		return
	_hud = _pemain.get_node("CanvasLayer/HUDKontrol") as HUD
	_lapisan_pemain = _pemain.get_node("CanvasLayer") as CanvasLayer
	_kamera_pemain = _pemain.get_node("Camera2D") as Camera2D

	_kamera = Camera2D.new()
	_kamera.enabled = false
	_kamera.zoom = _kamera_pemain.zoom
	add_child(_kamera)

	var jenis: Array[String] = []
	for node in $Perangkat/Sasaran.get_children():
		_sasaran[int(node.get_meta("petak"))] = node
	for i in JUMLAH_PETAK:
		jenis.append(_jenis_petak(i))
	_ui = PROGRAM_UI.new()
	add_child(_ui)
	_ui.bangun(jenis, BATAS_PROGRAM)
	_ui.perintah_dipilih.connect(_tambah)
	_ui.blok_dihapus.connect(_hapus_blok)
	_ui.lintasan_digeser.connect(_geser_kamera)
	_ui.program_dihapus.connect(_hapus_program)
	_ui.aksi_program.connect(_aksi_program)
	_ui.ditutup.connect(_tutup_konsol)
	_buat_tirai()

	_petunjuk_konsol = _buat_petunjuk(Vector2($KonsolProgram.position.x, -197), "F · Program robot")
	_buat_peluru()
	_pecahan_robot = PECAHAN_ROBOT.new()
	_robot.add_child(_pecahan_robot)
	_pecahan_robot.siapkan(_gambar_robot)
	if _punya_kunci():
		GameState.algoritma_selesai = true
	_reset_perangkat()


func _physics_process(_delta: float) -> void:
	var kaki := to_local(_pemain.global_position + GameState.OFFSET_PEMAIN)
	var aktif := not _terbuka and not get_tree().paused and _bisa_interaksi()
	_petunjuk_konsol.visible = aktif and _dekat(kaki, $KonsolProgram.position.x, 155.0)
	_petunjuk_konsol.text = "F · Terima kunci" if GameState.algoritma_selesai and not _punya_kunci() else "F · Program robot"


func _process(_delta: float) -> void:
	_kamera.position.x = _robot.position.x
	var turun := clampf(inverse_lerp(REL.Y_REL, 0.0, _robot.position.y), 0.0, 1.0)
	_kamera.position.y = lerpf(KAMERA_REL, KAMERA_DEK, turun)


func _unhandled_input(event: InputEvent) -> void:
	if _pemain == null or event.is_echo():
		return
	if _terbuka:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_tutup_konsol()
		return
	if get_tree().paused or not event.is_action_pressed("interaksi") or not _bisa_interaksi():
		return
	var kaki := to_local(_pemain.global_position + GameState.OFFSET_PEMAIN)
	if not _dekat(kaki, $KonsolProgram.position.x, 155.0):
		return
	get_viewport().set_input_as_handled()
	if GameState.algoritma_selesai and not _punya_kunci():
		if _serahkan_kunci():
			_hud.tampilkan_pesan("Kunci Algoritma masuk inventori.")
			_teleport_ke_brankas()
		else:
			_hud.tampilkan_pesan("Inventori penuh. Kosongkan satu slot untuk menerima kunci.")
		return
	_buka_konsol()


func _exit_tree() -> void:
	if _terbuka:
		get_tree().paused = false


func _bisa_interaksi() -> bool:
	return _pemain.is_on_floor() and not (_pemain.is_dead or _pemain.is_stunned or _pemain.di_dalam_tong or _pemain.tergantung)


func _dekat(kaki: Vector2, x: float, jangkauan: float) -> bool:
	return absf(kaki.y) <= 75.0 and absf(kaki.x - x) <= jangkauan


func _buka_konsol() -> void:
	_terbuka = true
	_petunjuk_konsol.hide()
	_hud_sebelumnya_terlihat = _lapisan_pemain.visible
	_lapisan_pemain.hide()
	get_tree().paused = true
	_kamera.enabled = true
	_kamera.make_current()
	_fokus_petak(_petak)
	_ui.atur_aksi(false, GameState.algoritma_selesai)
	if GameState.algoritma_selesai:
		_ui.atur_status("Robot sudah mengambil kunci.", PROGRAM_UI.AKTIF)
	else:
		_ui.atur_status(PETUNJUK)
	_ui.show()
	AudioManager.play_sfx("mechanism_stop")


func _tutup_konsol() -> void:
	if not _terbuka:
		return
	_reset_perangkat()
	_ui.sorot_langkah(-1)
	_ui.hide()
	_kamera.enabled = false
	_kamera_pemain.make_current()
	_kamera_pemain.reset_smoothing()
	_lapisan_pemain.visible = _hud_sebelumnya_terlihat
	_terbuka = false
	get_tree().paused = false
	if GameState.algoritma_selesai:
		var pesan := "Kunci Algoritma masuk inventori." if _punya_kunci() else "Kosongkan satu slot, lalu tekan F di terminal untuk menerima kunci."
		_hud.tampilkan_pesan(pesan, 4.0)


func _fokus_petak(indeks: int) -> void:
	var x := _ambil.position.x if indeks == TUJUAN and GameState.algoritma_selesai else _pos_petak(indeks).x
	_kamera.position = Vector2(x, KAMERA_DEK if indeks == TUJUAN and GameState.algoritma_selesai else KAMERA_REL)
	_kamera.force_update_scroll()
	_ui.sorot_petak(indeks)


func _tambah(indeks: int) -> void:
	if _berjalan or GameState.algoritma_selesai or _program.size() >= BATAS_PROGRAM:
		return
	_program.append(indeks)
	_ui.isi_program(_program, true)
	_ui.atur_aksi(false, false)


func _hapus_blok(indeks: int) -> void:
	if _berjalan or GameState.algoritma_selesai:
		return
	_program.remove_at(indeks)
	_ui.isi_program(_program)
	_ui.atur_aksi(false, false)


func _hapus_program() -> void:
	if _berjalan or GameState.algoritma_selesai:
		return
	_program.clear()
	_reset_perangkat()
	_fokus_petak(0)
	_ui.isi_program(_program)
	_ui.atur_aksi(false, false)
	_ui.atur_status(PETUNJUK)


func _aksi_program() -> void:
	if _berjalan:
		_reset_perangkat()
		_fokus_petak(0)
		_akhiri("Program dihentikan.")
		return
	if _program.is_empty() or GameState.algoritma_selesai:
		return
	_reset_perangkat()
	_fokus_petak(0)
	_berjalan = true
	set_process(true)
	_ui.atur_aksi(true, false)
	_jalankan_langkah()


func _jalankan_langkah() -> void:
	if _langkah == _program.size():
		_akhiri("Program habis sebelum robot mencapai terminal.")
		return
	var perintah := _program[_langkah]
	_ui.sorot_langkah(_langkah)
	_langkah += 1
	_ui.atur_status("Langkah %d · %s" % [_langkah, KONSOL.PERINTAH[perintah]])

	if perintah == Perintah.TEMBAK:
		_tembak()
		return
	var lompat := perintah == Perintah.LOMPAT
	var tujuan := mini(_petak + (2 if lompat else 1), TUJUAN)
	for indeks in range(_petak + 1, tujuan + 1):
		var sisa := int(_sisa.get(indeks, 0))
		if sisa > 0:
			_tabrak_sasaran(indeks, lompat)
			return
	_gerakkan_robot(tujuan, lompat)


func _gerakkan_robot(tujuan: int, lompat: bool) -> void:
	var awal := _robot.position
	var akhir := _pos_petak(tujuan)
	var sudut_awal := _sudut_roda
	var putaran := 3.0 if lompat else (akhir.x - awal.x) / 34.0
	if lompat:
		AudioManager.play_sfx("jump", -3.0)
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void:
		_robot.position = awal.lerp(akhir, t)
		if lompat:
			_robot.position.y -= 216.0 * sin(PI * t)
			_robot.rotation = -0.16 * sin(TAU * t)
		_putar_roda(sudut_awal + putaran * t),
		0.0, 1.0, 0.62 if lompat else 0.48)
	_tween.tween_callback(_akhir_gerak.bind(tujuan, lompat))


func _putar_roda(sudut: float) -> void:
	_sudut_roda = fposmod(sudut, TAU)
	_bahan_roda.set_shader_parameter("sudut_roda", _sudut_roda)


func _akhir_gerak(tujuan: int, lompat: bool) -> void:
	_robot.rotation = 0.0
	_petak = tujuan
	_ui.sorot_petak(tujuan)
	if tujuan in CELAH:
		_tween = create_tween().set_parallel(true)
		_tween.tween_property(_robot, "position:y", _robot.position.y + 124.0, 0.16).set_ease(Tween.EASE_IN)
		_tween.tween_property(_robot, "rotation", 0.25, 0.16)
		_tween.chain().tween_callback(_hancurkan_robot.bind("Robot jatuh ke celah. Gunakan Lompat."))
		return
	if lompat:
		AudioManager.play_sfx("land", -6.0)
	if tujuan == TUJUAN:
		_mulai_pengambilan()
		return
	_jalankan_langkah()


func _tembak() -> void:
	var indeks := _petak + 1
	var kena := int(_sisa.get(indeks, 0)) > 0
	_peluru.position = _robot.position + Vector2(110, -103)
	_peluru.show()
	var ujung := _sasaran[indeks].position.x - 72.0 if kena else _peluru.position.x + 310.0
	AudioManager.play_sfx("attack", -4.0)
	_tween = create_tween()
	_tween.tween_property(_peluru, "position:x", ujung, 0.22)
	_tween.parallel().tween_method(func(t: float) -> void:
		_gambar_robot.position.x = _posisi_gambar.x - 15.0 * sin(PI * t),
		0.0, 1.0, 0.22)
	_tween.tween_callback(_akhir_tembak.bind(indeks, kena))


func _akhir_tembak(indeks: int, kena: bool) -> void:
	_peluru.hide()
	_gambar_robot.position = _posisi_gambar
	if not kena:
		_gagal("Tembak saat target tepat satu petak di depan robot.")
		return
	_sisa[indeks] -= 1
	var sisa := _sisa[indeks]
	var nama := _jenis_petak(indeks)
	_ui.atur_sasaran(indeks, nama, sisa)
	_ui.atur_status("%s retak · %d tembakan lagi." % [nama, sisa] if sisa > 0 else "%s hancur." % nama)
	AudioManager.play_sfx("projectile_impact", -4.0)
	var durasi: float = _sasaran[indeks].kena_tembak(sisa)
	_tween = create_tween()
	_tween.tween_interval(durasi)
	_tween.tween_callback(_jalankan_langkah)


func _mulai_pengambilan() -> void:
	_terminal.modulate = WARNA_AKTIF
	_ui.atur_status("Terminal aktif. Robot turun untuk mengambil kunci.", PROGRAM_UI.AKTIF)
	_tween = create_tween()
	_tween.tween_method(_gerak_ke_brankas.bind(_sudut_roda), 0.0, 1.0, 1.9)
	_tween.tween_callback(_luncurkan_kunci)


func _gerak_ke_brankas(fase: float, sudut_awal: float) -> void:
	var awal := _pos_petak(TUJUAN)
	if fase < 0.16:
		_robot.position = awal.lerp(_turun.position, fase / 0.16)
	elif fase < 0.51:
		var t := inverse_lerp(0.16, 0.51, fase)
		_robot.position = _turun.position.lerp(_mendarat.position, t)
		_robot.position.y = lerpf(_turun.position.y, _mendarat.position.y, t * t)
		_robot.rotation = 0.15 * sin(PI * t)
	else:
		_robot.rotation = 0.0
		_robot.position = _mendarat.position.lerp(_ambil.position, inverse_lerp(0.51, 1.0, fase))
	_putar_roda(sudut_awal + (_robot.position.x - awal.x) / 34.0)


func _luncurkan_kunci() -> void:
	var tujuan := _brankas.to_local(_robot.global_position + Vector2(70, -118))
	_kunci.modulate = Color.WHITE
	_ui.atur_status("Robot mengambil Kunci Algoritma.", PROGRAM_UI.AKTIF)
	_tween = create_tween()
	_tween.tween_method(func(fase: float) -> void:
		_kunci.position = _posisi_kunci.lerp(tujuan, fase) + Vector2(0, -55.0 * sin(PI * fase))
		_kunci.scale = _skala_kunci.lerp(Vector2.ONE * 0.3, fase),
		0.0, 1.0, 0.55)
	_tween.tween_callback(_selesai_mengambil)


func _selesai_mengambil() -> void:
	GameState.algoritma_selesai = true
	if _serahkan_kunci():
		_akhiri("Kunci Algoritma masuk inventori.", PROGRAM_UI.AKTIF)
		_teleport_ke_brankas()
	else:
		_akhiri("Kunci dibawa robot. Kosongkan satu slot dan tekan F di terminal.", PROGRAM_UI.GALAT)


func _buat_tirai() -> void:
	var lapisan := CanvasLayer.new()
	lapisan.layer = 128
	add_child(lapisan)
	_tirai = ColorRect.new()
	_tirai.color = Color("#050d12")
	_tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tirai.modulate.a = 0.0
	lapisan.add_child(_tirai)
	_tirai.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _redupkan_tirai(alfa: float) -> void:
	var tween_tirai := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_tirai.tween_property(_tirai, "modulate:a", alfa, DURASI_TIRAI)
	await tween_tirai.finished


## Setelah robot menyerahkan kunci: layar meredup, pemain dipindah ke belakang robot
## (sisi kiri, menghadap brankas), lalu layar terang kembali.
func _teleport_ke_brankas() -> void:
	if _teleport_berjalan or _pemain.is_dead:
		return
	_teleport_berjalan = true
	get_tree().paused = true
	if _terbuka:
		await get_tree().create_timer(JEDA_SEBELUM_TELEPORT).timeout
	await _redupkan_tirai(1.0)
	if _terbuka:
		_tutup_konsol()
	get_tree().paused = true
	var kaki := to_global(Vector2(_ambil.position.x - JARAK_BELAKANG_ROBOT, 0.0))
	_pemain.pindah_ke(kaki - GameState.OFFSET_PEMAIN - Vector2(0.0, 8.0))
	_pemain.player.flip_h = false
	await get_tree().process_frame
	_kamera_pemain.reset_smoothing()
	_kamera_pemain.force_update_scroll()
	await get_tree().create_timer(0.15).timeout
	await _redupkan_tirai(0.0)
	get_tree().paused = false
	_teleport_berjalan = false


func _geser_kamera(posisi: float) -> void:
	if not _terbuka or _berjalan:
		return
	var kiri := floori(posisi)
	var kanan := mini(kiri + 1, TUJUAN)
	_kamera.position.x = lerpf(_pos_petak(kiri).x, _pos_petak(kanan).x, posisi - kiri)
	_kamera.force_update_scroll()


func _tabrak_sasaran(indeks: int, lompat: bool) -> void:
	var awal := _robot.position
	var sentuh := _sasaran[indeks].position - Vector2(202, 0)
	var sudut_awal := _sudut_roda
	var pesan := "Robot menabrak balok. Tembak balok dua kali." if _sasaran[indeks] is BALOK else "Robot menabrak kepiting. Tembak kepiting sebelum maju."
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void:
		_robot.position = awal.lerp(sentuh, t)
		if lompat:
			_robot.position.y -= 68.0 * sin(PI * t)
		_putar_roda(sudut_awal + (_robot.position.x - awal.x) / 34.0),
		0.0, 1.0, clampf((sentuh.x - awal.x) / 1060.0, 0.18, 0.54))
	_tween.tween_callback(_hancurkan_robot.bind(pesan))


func _hancurkan_robot(pesan: String) -> void:
	_ui.atur_status(pesan, PROGRAM_UI.GALAT)
	AudioManager.play_sfx("projectile_impact", -2.0)
	_gambar_robot.hide()
	_pecahan_robot.ledakkan()
	_tween = create_tween()
	_tween.tween_interval(PECAHAN_ROBOT.DURASI)
	_tween.tween_callback(_kembali_ke_awal.bind("Langkah %d · %s Robot kembali ke awal." % [_langkah, pesan]))


func _kembali_ke_awal(pesan: String) -> void:
	_reset_perangkat()
	_fokus_petak(0)
	_akhiri(pesan, PROGRAM_UI.GALAT)


func _gagal(pesan: String) -> void:
	AudioManager.play_sfx("failure", -6.0)
	_akhiri("Langkah %d · %s" % [_langkah, pesan], PROGRAM_UI.GALAT)


func _akhiri(pesan: String, warna := PROGRAM_UI.KREM) -> void:
	_berjalan = false
	set_process(false)
	_ui.sorot_langkah(-1)
	_ui.atur_aksi(false, GameState.algoritma_selesai)
	_ui.atur_status(pesan, warna)


func _reset_perangkat() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_berjalan = false
	set_process(false)
	_langkah = 0
	var selesai := GameState.algoritma_selesai
	_petak = TUJUAN if selesai else 0
	_robot.position = _ambil.position if selesai else _pos_petak(0)
	_robot.modulate = Color.WHITE
	_robot.rotation = 0.0
	_gambar_robot.position = _posisi_gambar
	_gambar_robot.show()
	_pecahan_robot.sembunyikan()
	_putar_roda(0.0)
	_peluru.hide()
	_terminal.modulate = WARNA_AKTIF if selesai else Color.WHITE
	_kunci.position = _posisi_kunci
	_kunci.scale = _skala_kunci
	_kunci.visible = not _punya_kunci()
	_kunci.modulate = Color(0.55, 0.59, 0.65, 0.72)
	if selesai and _kunci.visible:
		_kunci.position = _brankas.to_local(_robot.global_position + Vector2(70, -118))
		_kunci.scale = Vector2.ONE * 0.3
		_kunci.modulate = Color.WHITE
	for indeks in _sasaran:
		var target := _sasaran[indeks]
		_sisa[indeks] = 0 if selesai else (2 if target is BALOK else 1)
		target.pulihkan(not selesai)
		_ui.atur_sasaran(indeks, _jenis_petak(indeks), _sisa[indeks])


func _pos_petak(indeks: int) -> Vector2:
	var x := (indeks + 0.5) * REL.LEBAR_PETAK
	if indeks == TUJUAN:
		x += REL.LEBAR_PETAK / 4.0
	return Vector2(x, REL.Y_REL)


func _jenis_petak(indeks: int) -> String:
	if indeks in CELAH:
		return "Celah"
	if _sasaran.has(indeks):
		return "Balok" if _sasaran[indeks] is BALOK else "Kepiting"
	if indeks == TUJUAN:
		return "Terminal Tujuan"
	return "Mulai" if indeks == 0 else "Rel"


func _buat_peluru() -> void:
	var gradien := Gradient.new()
	gradien.set_color(0, Color(0.12, 0.85, 1.0, 0.0))
	gradien.set_color(1, Color("#c8ffff"))
	_peluru = Line2D.new()
	_peluru.gradient = gradien
	_peluru.width = 12.0
	_peluru.points = PackedVector2Array([Vector2(-68, 0), Vector2.ZERO])
	_peluru.end_cap_mode = Line2D.LINE_CAP_ROUND
	_peluru.antialiased = true
	_peluru.z_index = 3
	_peluru.hide()
	add_child(_peluru)


func _buat_petunjuk(pusat: Vector2, teks: String) -> Label:
	var label := Label.new()
	label.position = pusat - Vector2(210, 0)
	label.size.x = 420
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", KONSOL.FONT)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", KONSOL.KREM)
	label.add_theme_color_override("font_outline_color", KONSOL.TINTA)
	label.add_theme_constant_override("outline_size", 7)
	label.text = teks
	label.hide()
	add_child(label)
	return label


func _punya_kunci() -> bool:
	return GameState.jumlah_bahan_inventori(KUNCI) > 0


func _serahkan_kunci() -> bool:
	if not _punya_kunci() and not GameState.tambah_item(KUNCI):
		return false
	_kunci.hide()
	AudioManager.play_sfx("success")
	return true
