extends Node
## Pengelola audio global (autoload "AudioManager").
## - Musik latar (menu / level) dengan crossfade
## - Ambience berulang (ombak dermaga, ketel uap)
## - Efek suara (SFX) biasa & posisional (2D)
## - Volume Master / Musik / SFX tersimpan di user://pengaturan.cfg

const BUS_MASTER := "Master"
const BUS_MUSIK := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENCE := "Ambience"
const FILE_PENGATURAN := "user://pengaturan.cfg"
const UKURAN_POOL := 10

const MUSIK := {
	"menu": "res://Assets/Audio/Music/menu_clockwork.ogg",
	"level": "res://Assets/Audio/Music/level_steampunk.ogg",
}

const AMBIENCE := {
	"harbor": "res://Assets/Audio/Ambience/harbor_waves.ogg",
	"boiler": "res://Assets/Audio/Ambience/steam_boiler.ogg",
}

const SFX := {
	"ui_click": "res://Assets/Audio/SFX/ui_click.ogg",
	"ui_hover": "res://Assets/Audio/SFX/ui_hover.ogg",
	"jump": "res://Assets/Audio/SFX/jump.ogg",
	"land": "res://Assets/Audio/SFX/land.ogg",
	"attack": "res://Assets/Audio/SFX/attack.ogg",
	"hurt": "res://Assets/Audio/SFX/hurt.ogg",
	"success": "res://Assets/Audio/SFX/success.ogg",
	"failure": "res://Assets/Audio/SFX/failure.ogg",
	"mechanism_stop": "res://Assets/Audio/SFX/mechanism_stop.ogg",
	"projectile_impact": "res://Assets/Audio/SFX/projectile_impact.ogg",
	"steam_cannon": "res://Assets/Audio/SFX/steam_cannon.ogg",
	"footstep_0": "res://Assets/Audio/SFX/footstep_metal_0.ogg",
	"footstep_1": "res://Assets/Audio/SFX/footstep_metal_1.ogg",
	"footstep_2": "res://Assets/Audio/SFX/footstep_metal_2.ogg",
}

# Gain dasar (dB) per efek. File Kenney aslinya belum dinormalkan ("gain diatur di Godot").
const SFX_GAIN := {
	"ui_click": -6.0,
	"ui_hover": -12.0,
	"jump": -8.0,
	"land": -10.0,
	"attack": -6.0,
	"hurt": -3.0,
	"success": -6.0,
	"failure": -4.0,
	"mechanism_stop": -8.0,
	"projectile_impact": -8.0,
	"steam_cannon": -5.0,
	"footstep_0": -12.0,
	"footstep_1": -12.0,
	"footstep_2": -12.0,
}

var _musik: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _indeks_pool: int = 0
var _cache: Dictionary = {}
var _musik_sekarang: String = ""
var _ambience_sekarang: String = ""
var _tween_musik: Tween
var _tween_ambience: Tween
var _langkah_terakhir: int = -1
var _volume: Dictionary = {
	BUS_MASTER: 1.0,
	BUS_MUSIK: 0.7,
	BUS_SFX: 1.0,
}

func _ready() -> void:
	# Tetap berbunyi saat game di-pause (layar game over / selesai).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pastikan_bus()
	_muat_pengaturan()
	for bus in _volume.keys():
		_terapkan_volume(bus)
	_musik = _buat_pemutar(BUS_MUSIK)
	_ambience = _buat_pemutar(BUS_AMBIENCE)
	for i in UKURAN_POOL:
		_pool.append(_buat_pemutar(BUS_SFX))

# ---------------------------------------------------------------- MUSIK

func play_musik(kunci: String, fade: float = 1.0) -> void:
	if kunci == _musik_sekarang and _musik.playing:
		return
	var stream := _ambil_stream(MUSIK.get(kunci, ""), true)
	if stream == null:
		push_warning("AudioManager: musik '%s' tidak ditemukan." % kunci)
		return
	_musik_sekarang = kunci
	if _tween_musik and _tween_musik.is_valid():
		_tween_musik.kill()
	_tween_musik = create_tween()
	if _musik.playing:
		_tween_musik.tween_property(_musik, "volume_db", -40.0, fade * 0.5)
	_tween_musik.tween_callback(_mulai_musik.bind(stream))
	_tween_musik.tween_property(_musik, "volume_db", 0.0, fade)

func stop_musik(fade: float = 1.0) -> void:
	_musik_sekarang = ""
	if _tween_musik and _tween_musik.is_valid():
		_tween_musik.kill()
	_tween_musik = create_tween()
	_tween_musik.tween_property(_musik, "volume_db", -40.0, fade)
	_tween_musik.tween_callback(_musik.stop)

func _mulai_musik(stream: AudioStream) -> void:
	_musik.stream = stream
	_musik.volume_db = -40.0
	_musik.play()

# ------------------------------------------------------------ AMBIENCE

func play_ambience(kunci: String, volume_db: float = -12.0, fade: float = 1.5) -> void:
	if kunci == _ambience_sekarang and _ambience.playing:
		return
	var stream := _ambil_stream(AMBIENCE.get(kunci, ""), true)
	if stream == null:
		return
	_ambience_sekarang = kunci
	_ambience.stream = stream
	_ambience.volume_db = -40.0
	_ambience.play()
	if _tween_ambience and _tween_ambience.is_valid():
		_tween_ambience.kill()
	_tween_ambience = create_tween()
	_tween_ambience.tween_property(_ambience, "volume_db", volume_db, fade)

func stop_ambience(fade: float = 0.8) -> void:
	if not _ambience.playing:
		_ambience_sekarang = ""
		return
	_ambience_sekarang = ""
	if _tween_ambience and _tween_ambience.is_valid():
		_tween_ambience.kill()
	_tween_ambience = create_tween()
	_tween_ambience.tween_property(_ambience, "volume_db", -40.0, fade)
	_tween_ambience.tween_callback(_ambience.stop)

## Ambience berulang di satu titik dunia (misalnya dengung ketel uap). Mengembalikan pemutarnya.
func buat_ambience_2d(kunci: String, posisi: Vector2, jarak_maks: float = 1600.0, volume_db: float = -10.0) -> AudioStreamPlayer2D:
	var stream := _ambil_stream(AMBIENCE.get(kunci, ""), true)
	var scene := get_tree().current_scene
	if stream == null or scene == null:
		return null
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.bus = BUS_AMBIENCE
	p.volume_db = volume_db
	p.max_distance = jarak_maks
	p.attenuation = 1.4
	scene.add_child(p)
	p.global_position = posisi
	p.play()
	return p

# ----------------------------------------------------------------- SFX

func play_sfx(kunci: String, volume_db: float = 0.0, variasi_pitch: float = 0.0) -> void:
	var stream := _ambil_stream(SFX.get(kunci, ""), false)
	if stream == null:
		return
	var p := _ambil_pemutar()
	p.stream = stream
	p.volume_db = float(SFX_GAIN.get(kunci, 0.0)) + volume_db
	p.pitch_scale = 1.0 + randf_range(-variasi_pitch, variasi_pitch)
	p.play()

## SFX di titik tertentu: makin jauh dari kamera makin pelan.
func play_sfx_at(kunci: String, posisi: Vector2, volume_db: float = 0.0, jarak_maks: float = 2200.0, variasi_pitch: float = 0.05) -> void:
	var stream := _ambil_stream(SFX.get(kunci, ""), false)
	var scene := get_tree().current_scene
	if stream == null or scene == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.bus = BUS_SFX
	p.volume_db = float(SFX_GAIN.get(kunci, 0.0)) + volume_db
	p.pitch_scale = 1.0 + randf_range(-variasi_pitch, variasi_pitch)
	p.max_distance = jarak_maks
	p.attenuation = 1.6
	scene.add_child(p)
	p.global_position = posisi
	p.finished.connect(p.queue_free)
	p.play()

func play_langkah() -> void:
	var i := randi() % 3
	if i == _langkah_terakhir:
		i = (i + 1 + randi() % 2) % 3
	_langkah_terakhir = i
	play_sfx("footstep_%d" % i, 0.0, 0.08)

# ------------------------------------------------------------------ UI

## Pasang suara hover + klik pada satu tombol (aman dipanggil berulang kali).
func pasang_tombol(tombol: BaseButton) -> void:
	if tombol.has_meta("audio_terpasang"):
		return
	tombol.set_meta("audio_terpasang", true)
	tombol.mouse_entered.connect(func() -> void:
		if not tombol.disabled:
			play_sfx("ui_hover"))
	tombol.pressed.connect(func() -> void:
		play_sfx("ui_click"))

## Pasang suara pada semua tombol di bawah `akar`.
func pasang_semua_tombol(akar: Node) -> void:
	for node in akar.find_children("*", "BaseButton", true, false):
		pasang_tombol(node as BaseButton)

# ------------------------------------------------------------- VOLUME

func get_volume(bus: String) -> float:
	return float(_volume.get(bus, 1.0))

func set_volume(bus: String, nilai: float) -> void:
	_volume[bus] = clampf(nilai, 0.0, 1.0)
	_terapkan_volume(bus)

func simpan_pengaturan() -> void:
	var cfg := ConfigFile.new()
	for bus in _volume.keys():
		cfg.set_value("volume", bus, _volume[bus])
	cfg.save(FILE_PENGATURAN)

func _muat_pengaturan() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE_PENGATURAN) != OK:
		return
	for bus in _volume.keys():
		_volume[bus] = clampf(float(cfg.get_value("volume", bus, _volume[bus])), 0.0, 1.0)

func _terapkan_volume(bus: String) -> void:
	_atur_bus(bus, float(_volume[bus]))
	# Ambience ikut slider SFX.
	if bus == BUS_SFX:
		_atur_bus(BUS_AMBIENCE, float(_volume[bus]))

func _atur_bus(nama: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(nama)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)

# ------------------------------------------------------------ INTERNAL

func _pastikan_bus() -> void:
	for nama in [BUS_MUSIK, BUS_SFX, BUS_AMBIENCE]:
		if AudioServer.get_bus_index(nama) != -1:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, nama)
		AudioServer.set_bus_send(idx, BUS_MASTER)

func _buat_pemutar(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func _ambil_pemutar() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	_indeks_pool = (_indeks_pool + 1) % _pool.size()
	return _pool[_indeks_pool]

func _ambil_stream(path: String, berulang: bool) -> AudioStream:
	if path == "":
		return null
	var kunci := "%s|%s" % [path, berulang]
	if _cache.has(kunci):
		return _cache[kunci]
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("AudioManager: gagal memuat %s" % path)
		return null
	# File .import menyetel loop=false; musik/ambience perlu berulang.
	if berulang and stream is AudioStreamOggVorbis:
		stream = stream.duplicate()
		(stream as AudioStreamOggVorbis).loop = true
	_cache[kunci] = stream
	return stream
