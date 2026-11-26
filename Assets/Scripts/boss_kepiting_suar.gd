extends Node2D
## Boss "Kepiting Suar" - contoh sederhana: 4 tahap = 4 pilar berpikir komputasional.
##   Tahap 1 DEKOMPOSISI : pecah boss jadi bagian (capit, turbin, pipa uap). Lampu kebal.
##   Tahap 2 POLA        : kedip lampu 1x / 2x / 3x = sapuan / uap / salvo, lalu lampu terbuka (biru).
##   Tahap 3 ABSTRAKSI   : boss tertutup kabut, cukup baca warna lampu (kuning / merah / biru).
##   Tahap 4 ALGORITMA   : ingat urutan warna lampu, injak pelat sesuai urutan, lalu serang lampu.
## Semua gambar masih placeholder (Polygon2D). Ganti dengan sprite kepiting-suar-idle.png belakangan.

signal tahap_berubah(nomor: int)
signal boss_kalah

const WARNA_KUNING := Color(1.0, 0.78, 0.2)
const WARNA_REDUP := Color(0.55, 0.4, 0.1)
const WARNA_MERAH := Color(1.0, 0.2, 0.15)
const WARNA_BIRU := Color(0.3, 0.65, 1.0)
const WARNA_MATI := Color(0.22, 0.2, 0.2)
const WARNA_URUTAN := [WARNA_MERAH, WARNA_BIRU, WARNA_KUNING] # indeks sama dengan urutan pelat (Merah, Biru, Kuning)
const NAMA_WARNA := ["merah", "biru", "kuning"]

const LAMPU_ATAS := Vector2(0.0, -470.0)   # lampu kebal: terlalu tinggi untuk dijangkau
const LAMPU_BAWAH := Vector2(0.0, -120.0)  # lampu rentan: turun ke jangkauan tombak / proyektil
const PUSAT_PEMAIN := Vector2(216.0, 297.0)
const SETENGAH_PEMAIN := Vector2(52.0, 121.0)
const TINGGI_PELURU := 95.0
const JARI_PELURU := 34.0

const JUDUL := {
	1: "TAHAP 1 - DEKOMPOSISI",
	2: "TAHAP 2 - POLA",
	3: "TAHAP 3 - ABSTRAKSI",
	4: "TAHAP 4 - ALGORITMA",
}
const PETUNJUK := {
	1: "Pecah boss menjadi bagian-bagian: hancurkan capit, turbin, dan pipa uap.",
	2: "Kenali pola kedipan lampu, hindari serangannya, lalu serang lampu saat biru.",
	3: "Kabut menutupi detail. Cukup baca warna lampu: kuning = tunggu, merah = bahaya, biru = serang.",
	4: "Ingat urutan warna lampu, injak pelat sesuai urutan, lalu serang lampu.",
}

@export_group("Tahap 1 - HP bagian")
@export var hp_capit: int = 3
@export var hp_turbin: int = 3
@export var hp_pipa: int = 3
@export_group("Tahap 2-4 - pukulan ke lampu")
@export var butuh_tahap2: int = 3
@export var butuh_tahap3: int = 4
@export var butuh_tahap4: int = 3
@export_group("Lainnya")
@export var tampilkan_petunjuk: bool = true
@export_range(1, 4) var mulai_dari_tahap: int = 1 # untuk uji coba: lompat langsung ke tahap tertentu

@onready var _bagian: Node2D = $Bagian
@onready var _capit: Node2D = $Bagian/Capit
@onready var _turbin: Node2D = $Bagian/Turbin
@onready var _pipa: Node2D = $Bagian/Pipa
@onready var _lampu: Node2D = $Bagian/Lampu
@onready var _cahaya: Polygon2D = $Bagian/Lampu/Cahaya
@onready var _kabut: Polygon2D = $Kabut
@onready var _pelat: Node2D = $Pelat

var tahap: int = 0              # 0 = jeda antar tahap, 1-4 = tahap berjalan
var _token: int = 0             # naik tiap ganti tahap; menghentikan coroutine tahap lama
var _selesai: bool = false
var _tahap_tampil: int = 1

var _hp: Dictionary = {}
var _timer_serang: Dictionary = {}
var _hit_lampu: int = 0
var _butuh: int = 1
var _lampu_rentan: bool = false
var _tween_lampu: Tween
var _angin_sisa: float = 0.0

var _zona: Array = []           # zona bahaya: {rect, tel, aktif, kena, warna}
var _peluru: Array = []         # peluru boss: {pos, vel}

var _urutan: Array = []         # tahap 4: urutan indeks pelat yang harus diinjak
var _langkah: int = 0
var _input_pelat: bool = false
var _urutan_benar: bool = false
var _pelat_terakhir: int = -1

var _label_judul: Label
var _label_info: Label
var _segmen: Array[ProgressBar] = []


func _ready() -> void:
	for b in _bagian.get_children():
		if "boss" in b:
			b.boss = self
	_hp = {&"capit": hp_capit, &"turbin": hp_turbin, &"pipa": hp_pipa}
	_buat_hud()
	_kabut.visible = false
	_pelat.visible = false
	_set_lampu(WARNA_MATI, false, true)
	_mulai_tahap(mulai_dari_tahap)


# ============================================================ ALUR TAHAP

func _mulai_tahap(n: int) -> void:
	tahap = 0
	_token += 1
	var t := _token
	_zona.clear()
	_peluru.clear()
	_input_pelat = false
	_angin_sisa = 0.0
	if n >= 5:
		_kalah()
		return
	_tahap_tampil = n
	_label_judul.text = JUDUL[n]
	_perbarui_info()
	_set_lampu(WARNA_MATI, false)
	_kabut.visible = false
	_pelat.visible = false
	if n > 1:
		_hancurkan_semua_bagian()
		for i in n - 1:
			_isi_segmen(i, 1.0)
	await _tunggu(2.0)
	if t != _token:
		return
	tahap = n
	_hit_lampu = 0
	tahap_berubah.emit(n)
	match n:
		1: _tahap1(t)
		2: _tahap2(t)
		3: _tahap3(t)
		4: _tahap4(t)


func _ok(t: int) -> bool:
	return t == _token and not _selesai


# ---- Tahap 1: Dekomposisi (serangan bagian dijalankan di _physics_process)
func _tahap1(_t: int) -> void:
	_timer_serang = {&"capit": 2.5, &"turbin": 3.0, &"pipa": 1.5}


# ---- Tahap 2: Pola. Kedip 1x = sapuan, 2x = uap, 3x = salvo, lalu lampu terbuka.
func _tahap2(t: int) -> void:
	_butuh = butuh_tahap2
	_set_lampu(WARNA_REDUP, false)
	while _ok(t):
		for pola in [1, 2, 3]:
			await _kedip(t, pola)
			if not _ok(t):
				return
			await _serang_pola(pola)
			if not _ok(t):
				return
			await _tunggu(1.0)
			if not _ok(t):
				return
		await _jendela_rentan(t, 3.5, WARNA_REDUP)


# ---- Tahap 3: Abstraksi. Kabut menutupi boss; hanya warna lampu yang perlu dibaca.
func _tahap3(t: int) -> void:
	_butuh = butuh_tahap3
	_kabut.visible = true
	while _ok(t):
		_set_lampu(WARNA_KUNING, false)
		await _tunggu(randf_range(1.6, 2.6))
		if not _ok(t):
			return
		_set_lampu(WARNA_MERAH, false)
		await _tunggu(0.9)
		if not _ok(t):
			return
		match randi() % 3:
			0:
				_sapuan()
				await _tunggu(1.3)
			1:
				_uap_di_pemain()
				await _tunggu(1.3)
			2:
				await _salvo(3, 0.4)
		if not _ok(t):
			return
		await _tunggu(0.6)
		if not _ok(t):
			return
		await _jendela_rentan(t, 2.6, WARNA_KUNING)


# ---- Tahap 4: Algoritma. Hafalkan urutan warna, injak pelat berurutan, lalu serang.
func _tahap4(t: int) -> void:
	_butuh = butuh_tahap4
	_pelat.visible = true
	_set_lampu(WARNA_REDUP, false)
	var urutan: Array = []
	while _ok(t):
		if urutan.is_empty():
			urutan = [0, 1, 2]
			urutan.shuffle()
		_urutan = urutan
		await _tampilkan_urutan(t)
		if not _ok(t):
			return
		_langkah = 0
		_urutan_benar = false
		_pelat_terakhir = _indeks_pelat(_pemain())
		_input_pelat = true
		_perbarui_info()
		var sisa := 15.0
		var tekanan := 0.0
		while _ok(t) and _input_pelat and sisa > 0.0:
			await _tunggu(0.25)
			sisa -= 0.25
			tekanan += 0.25
			if tekanan >= 5.0:
				tekanan = 0.0
				_salvo(2, 0.5)
		_input_pelat = false
		if not _ok(t):
			return
		if _urutan_benar:
			urutan = []
			await _jendela_rentan(t, 4.0, WARNA_REDUP)
		else:
			_perbarui_info()
			await _tunggu(1.2)


func _tampilkan_urutan(t: int) -> void:
	_perbarui_info("Perhatikan urutan warna lampu...")
	for idx in _urutan:
		_set_lampu(WARNA_URUTAN[idx], false)
		await _tunggu(0.8)
		_set_lampu(WARNA_REDUP, false)
		await _tunggu(0.3)
		if not _ok(t):
			return


func _kedip(t: int, jumlah: int) -> void:
	for i in jumlah:
		_set_lampu(WARNA_KUNING, false)
		await _tunggu(0.3)
		_set_lampu(WARNA_REDUP, false)
		await _tunggu(0.3)
		if not _ok(t):
			return
	await _tunggu(0.3)


func _jendela_rentan(t: int, durasi: float, warna_dasar: Color) -> void:
	_set_lampu(WARNA_BIRU, true)
	await _tunggu(durasi)
	if not _ok(t):
		return
	_set_lampu(warna_dasar, false)
	await _tunggu(0.5)


func _serang_pola(pola: int) -> void:
	match pola:
		1:
			_sapuan()
			await _tunggu(1.3)
		2:
			_uap_di_pemain()
			await _tunggu(1.3)
		3:
			await _salvo(3, 0.4)


func _kalah() -> void:
	_selesai = true
	_set_lampu(WARNA_MATI, false)
	_kabut.visible = false
	_pelat.visible = false
	_label_judul.text = "BOSS KALAH!"
	_label_info.text = "Kamu memecah masalah, mengenali pola, menyederhanakan informasi, dan menyusun algoritma."
	for i in 4:
		_isi_segmen(i, 1.0)
	AudioManager.play_sfx("success")
	boss_kalah.emit()


# ============================================================ SERANGAN

func _sapuan() -> void:
	_tambah_zona(Rect2(global_position.x - 760.0, global_position.y - 230.0, 440.0, 230.0), 0.9, Color(1.0, 0.35, 0.2))


func _uap_di_pemain() -> void:
	var p = _pemain()
	var x := global_position.x - 600.0
	if p:
		x = p.global_position.x + PUSAT_PEMAIN.x
	_tambah_zona(Rect2(x - 130.0, global_position.y - 420.0, 260.0, 420.0), 1.0, Color(0.7, 0.95, 1.0))


func _uap_acak() -> void:
	var p = _pemain()
	var x := global_position.x - 600.0
	if p:
		x = p.global_position.x + PUSAT_PEMAIN.x + randf_range(-250.0, 250.0)
	_tambah_zona(Rect2(x - 130.0, global_position.y - 420.0, 260.0, 420.0), 1.0, Color(0.7, 0.95, 1.0))


func _salvo(jumlah: int, jeda: float) -> void:
	for i in jumlah:
		var asal := Vector2(global_position.x - 330.0, global_position.y - TINGGI_PELURU)
		_peluru.append({"pos": asal, "vel": Vector2(-560.0, 0.0)})
		AudioManager.play_sfx_at("steam_cannon", asal, -4.0, 2600.0)
		await _tunggu(jeda)


func _tambah_zona(rect: Rect2, telegraf: float, warna: Color) -> void:
	_zona.append({"rect": rect, "tel": telegraf, "aktif": 0.3, "kena": false, "warna": warna})


func _physics_process(delta: float) -> void:
	var p = _pemain()
	_perbarui_zona(delta, p)
	_perbarui_peluru(delta, p)
	if tahap == 1:
		_proses_tahap1(delta)
	if _angin_sisa > 0.0 and p and not p.is_dead:
		_angin_sisa -= delta
		var tujuan := _turbin.global_position.x
		var px: float = p.global_position.x + PUSAT_PEMAIN.x
		if absf(tujuan - px) > 140.0:
			p.global_position.x += signf(tujuan - px) * 330.0 * delta
	if _input_pelat and p:
		var idx := _indeks_pelat(p)
		if idx != -1 and idx != _pelat_terakhir:
			_injak(idx)
		_pelat_terakhir = idx
	queue_redraw()


func _proses_tahap1(delta: float) -> void:
	for n in _timer_serang.keys():
		if _hp[n] <= 0:
			continue
		_timer_serang[n] -= delta
		if _timer_serang[n] > 0.0:
			continue
		match n:
			&"capit":
				_sapuan()
				_timer_serang[n] = 4.0
			&"turbin":
				_angin_sisa = 1.6
				_timer_serang[n] = 6.0
			&"pipa":
				_uap_acak()
				_timer_serang[n] = 3.5


func _perbarui_zona(delta: float, p) -> void:
	var sisa: Array = []
	for z in _zona:
		if z.tel > 0.0:
			z.tel -= delta
		else:
			z.aktif -= delta
			if not z.kena and p and _kotak_pemain(p).intersects(z.rect):
				z.kena = true
				p.take_damage(1, signf(_kotak_pemain(p).get_center().x - z.rect.get_center().x))
		if z.aktif > 0.0:
			sisa.append(z)
	_zona = sisa


func _perbarui_peluru(delta: float, p) -> void:
	var sisa: Array = []
	var milik_pemain := get_tree().get_nodes_in_group("proyektil_player")
	for b in _peluru:
		b.pos += b.vel * delta
		var hilang := false
		# Proyektil Player menetralkan peluru boss (keduanya hilang)
		for pp in milik_pemain:
			if is_instance_valid(pp) and not pp.is_destroying and pp.global_position.distance_to(b.pos) < JARI_PELURU + 40.0:
				pp.hancurkan()
				hilang = true
				break
		if not hilang and p and _kotak_pemain(p).grow(JARI_PELURU).has_point(b.pos):
			p.take_damage(1, signf(b.vel.x))
			hilang = true
		if not hilang and absf(b.pos.x - global_position.x) < 2200.0:
			sisa.append(b)
	_peluru = sisa


# ============================================================ BAGIAN BOSS (dipanggil boss_bagian.gd)

func bagian_kena(bagian: Node2D, damage: int) -> void:
	if bagian == _lampu:
		_lampu_kena(damage)
		return
	if tahap != 1:
		return
	var n: StringName = bagian.nama
	if _hp.get(n, 0) <= 0:
		return
	_hp[n] -= damage
	if _hp[n] <= 0:
		_bagian_hancur(bagian, true)
	else:
		_kilat(bagian, Color.WHITE)
	_isi_segmen(0, float(_jumlah_hancur()) / 3.0)
	_perbarui_info()
	if _jumlah_hancur() >= 3:
		_mulai_tahap(2)


func _lampu_kena(damage: int) -> void:
	if not _lampu_rentan or tahap < 2 or tahap > 4:
		return
	_hit_lampu += damage
	_kilat(_lampu, Color.WHITE)
	_isi_segmen(tahap - 1, minf(1.0, float(_hit_lampu) / float(_butuh)))
	if _hit_lampu >= _butuh:
		_lampu_rentan = false
		_mulai_tahap(tahap + 1)


func _bagian_hancur(bagian: Node2D, dengan_efek: bool) -> void:
	var bentuk := bagian.get_node_or_null("CollisionShape2D")
	if bentuk:
		bentuk.set_deferred("disabled", true)
	if dengan_efek:
		_kilat(bagian, Color(0.3, 0.3, 0.3))
	else:
		bagian.modulate = Color(0.3, 0.3, 0.3)


func _hancurkan_semua_bagian() -> void:
	for b in [_capit, _turbin, _pipa]:
		_hp[b.nama] = 0
		_bagian_hancur(b, false)


func _jumlah_hancur() -> int:
	var n := 0
	for k in _hp:
		if _hp[k] <= 0:
			n += 1
	return n


func _kilat(node: Node2D, warna_akhir: Color) -> void:
	node.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(node, "modulate", warna_akhir, 0.2)
	AudioManager.play_sfx_at("projectile_impact", node.global_position, -4.0, 2200.0)


func _set_lampu(warna: Color, rentan: bool, langsung: bool = false) -> void:
	_cahaya.color = warna
	if rentan == _lampu_rentan and not langsung:
		return
	_lampu_rentan = rentan
	var tujuan := LAMPU_BAWAH if rentan else LAMPU_ATAS
	if _tween_lampu:
		_tween_lampu.kill()
	if langsung:
		_lampu.position = tujuan
	else:
		_tween_lampu = create_tween()
		_tween_lampu.tween_property(_lampu, "position", tujuan, 0.35)


# ============================================================ PELAT (TAHAP 4)

func _indeks_pelat(p) -> int:
	if p == null:
		return -1
	var kotak := _kotak_pemain(p)
	if absf(kotak.end.y - global_position.y) > 30.0:
		return -1
	for i in _pelat.get_child_count():
		var pel := _pelat.get_child(i) as Node2D
		if absf(kotak.get_center().x - pel.global_position.x) < 90.0:
			return i
	return -1


func _injak(idx: int) -> void:
	var pel := _pelat.get_child(idx) as CanvasItem
	pel.modulate = Color(2.2, 2.2, 2.2)
	create_tween().tween_property(pel, "modulate", Color.WHITE, 0.3)
	if _langkah < _urutan.size() and idx == _urutan[_langkah]:
		_langkah += 1
		AudioManager.play_sfx("success", -10.0)
		if _langkah >= _urutan.size():
			_urutan_benar = true
			_input_pelat = false
	else:
		# Urutan salah: hukuman uap di tempat pemain berdiri, lalu urutan diulang dari awal
		_langkah = 0
		_input_pelat = false
		_uap_di_pemain()
	_perbarui_info()


# ============================================================ HUD

func _buat_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 6
	add_child(hud)
	var kotak := VBoxContainer.new()
	kotak.custom_minimum_size = Vector2(760.0, 0.0)
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_theme_constant_override("separation", 6)
	hud.add_child(kotak)
	kotak.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	kotak.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kotak.offset_top = 16.0
	_label_judul = _buat_label(30)
	_label_info = _buat_label(18)
	_label_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kotak.add_child(_label_judul)
	kotak.add_child(_label_info)
	var baris := HBoxContainer.new()
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 8)
	baris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_child(baris)
	for i in 4:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(170.0, 14.0)
		bar.max_value = 1.0
		bar.step = 0.01
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		baris.add_child(bar)
		_segmen.append(bar)


func _buat_label(ukuran: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.08))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _isi_segmen(i: int, nilai: float) -> void:
	if i >= 0 and i < _segmen.size():
		_segmen[i].value = nilai


func _perbarui_info(tambahan: String = "") -> void:
	var teks := ""
	if tampilkan_petunjuk:
		teks = PETUNJUK.get(_tahap_tampil, "")
	if _tahap_tampil == 1:
		teks += "\nBagian hancur: %d/3" % _jumlah_hancur()
	elif _tahap_tampil == 4 and _input_pelat:
		teks += "\nLangkah %d/%d" % [_langkah, _urutan.size()]
	elif _tahap_tampil == 4 and tahap == 4 and not _urutan_benar and _langkah == 0 and not _input_pelat and tambahan == "":
		teks += "\nUrutan salah! Perhatikan lampu lagi."
	if tambahan != "":
		teks += "\n" + tambahan
	_label_info.text = teks


# ============================================================ UTILITAS

func _pemain():
	return get_tree().get_first_node_in_group("player")


func _kotak_pemain(p) -> Rect2:
	var pusat: Vector2 = p.global_position + PUSAT_PEMAIN
	return Rect2(pusat - SETENGAH_PEMAIN, SETENGAH_PEMAIN * 2.0)


func _tunggu(detik: float) -> void:
	await get_tree().create_timer(detik, false).timeout


func _draw() -> void:
	for z in _zona:
		var r := Rect2(to_local(z.rect.position), z.rect.size)
		var w: Color = z.warna
		if z.tel > 0.0:
			draw_rect(r, Color(w.r, w.g, w.b, 0.15))
			draw_rect(r, Color(w.r, w.g, w.b, 0.8), false, 4.0)
		else:
			draw_rect(r, Color(w.r, w.g, w.b, 0.7))
	for b in _peluru:
		var c := to_local(b.pos)
		draw_circle(c, JARI_PELURU, Color(1.0, 0.5, 0.15, 0.9))
		draw_circle(c, JARI_PELURU * 0.5, Color(1.0, 0.95, 0.6))
	if _angin_sisa > 0.0:
		var geser := fmod(Time.get_ticks_msec() * 0.9, 700.0)
		for i in 5:
			var y := -60.0 - i * 36.0
			var x := -1000.0 + fmod(geser + i * 140.0, 700.0)
			draw_line(Vector2(x, y), Vector2(x + 130.0, y), Color(0.85, 0.95, 1.0, 0.6), 5.0)
