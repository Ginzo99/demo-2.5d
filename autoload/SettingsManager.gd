extends Node
## Ajustes persistentes en user://settings.cfg (gráficos, audio y subtítulos).

signal settings_loaded
signal setting_changed(section: String, key: String, value: Variant)

const SETTINGS_PATH: String = "user://settings.cfg"
const AUDIO_BUSES: PackedStringArray = ["Master", "Music", "SFX", "Voice"]
const MIN_DB: float = -80.0
const MAX_DB: float = 6.0
const MIN_RES_SCALE: float = 0.5
const MAX_RES_SCALE: float = 2.0
const MIN_FONT_SIZE: int = 16
const MAX_FONT_SIZE: int = 64

# --- Gráficos ---
var fullscreen: bool = false
var _windowed_size: Vector2i = Vector2i.ZERO
var _windowed_position: Vector2i = Vector2i.ZERO
var vsync: bool = true
var resolution_scale: float = 1.0

# --- Audio (dB) ---
var bus_volumes_db: Dictionary[String, float] = {
	"Master": 0.0,
	"Music": -6.0,
	"SFX": -3.0,
	"Voice": 0.0,
}

# --- Subtítulos ---
var subtitles_enabled: bool = true
var subtitle_font_size: int = 28


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_all()
	get_window().size_changed.connect(_on_window_size_changed)


# ---------------------------------------------------------------- Persistencia

func save_settings() -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("graphics", "fullscreen", fullscreen)
	cfg.set_value("graphics", "vsync", vsync)
	cfg.set_value("graphics", "resolution_scale", resolution_scale)
	for bus_name: String in AUDIO_BUSES:
		cfg.set_value("audio", bus_name, bus_volumes_db[bus_name])
	cfg.set_value("subtitles", "enabled", subtitles_enabled)
	cfg.set_value("subtitles", "font_size", subtitle_font_size)

	var err: Error = cfg.save(SETTINGS_PATH)
	if err != OK:
		push_error("SettingsManager: no se pudo guardar '%s' (%s)." % [SETTINGS_PATH, error_string(err)])
		return false
	return true


func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(SETTINGS_PATH)
	if err == ERR_FILE_NOT_FOUND:
		save_settings() # Primera ejecución: crea el archivo con valores por defecto.
		settings_loaded.emit()
		return
	if err != OK:
		push_warning("SettingsManager: '%s' ilegible (%s). Se usan valores por defecto." % [SETTINGS_PATH, error_string(err)])
		settings_loaded.emit()
		return

	fullscreen = _read_bool(cfg, "graphics", "fullscreen", fullscreen)
	vsync = _read_bool(cfg, "graphics", "vsync", vsync)
	resolution_scale = clampf(_read_float(cfg, "graphics", "resolution_scale", resolution_scale), MIN_RES_SCALE, MAX_RES_SCALE)
	for bus_name: String in AUDIO_BUSES:
		bus_volumes_db[bus_name] = clampf(_read_float(cfg, "audio", bus_name, bus_volumes_db[bus_name]), MIN_DB, MAX_DB)
	subtitles_enabled = _read_bool(cfg, "subtitles", "enabled", subtitles_enabled)
	subtitle_font_size = clampi(_read_int(cfg, "subtitles", "font_size", subtitle_font_size), MIN_FONT_SIZE, MAX_FONT_SIZE)
	settings_loaded.emit()


func reset_to_defaults() -> void:
	set_fullscreen(false)
	set_vsync(true)
	set_resolution_scale(1.0)
	set_bus_volume_db("Master", 0.0)
	set_bus_volume_db("Music", -6.0)
	set_bus_volume_db("SFX", -3.0)
	set_bus_volume_db("Voice", 0.0)
	set_subtitles_enabled(true)
	set_subtitle_font_size(28)
	save_settings()


# ------------------------------------------------------------------- Aplicar

func apply_all() -> void:
	_apply_fullscreen()
	_apply_vsync()
	_apply_resolution_scale()
	for bus_name: String in AUDIO_BUSES:
		_apply_bus_volume(bus_name)


# ------------------------------------------------------------------- Setters
# Aplican el cambio al instante. Llama a save_settings() al cerrar el menú de ajustes.

func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_fullscreen()
	setting_changed.emit("graphics", "fullscreen", value)


func set_vsync(value: bool) -> void:
	vsync = value
	_apply_vsync()
	setting_changed.emit("graphics", "vsync", value)


func set_resolution_scale(value: float) -> void:
	resolution_scale = clampf(value, MIN_RES_SCALE, MAX_RES_SCALE)
	_apply_resolution_scale()
	setting_changed.emit("graphics", "resolution_scale", resolution_scale)


func set_bus_volume_db(bus_name: String, value_db: float) -> void:
	if not bus_volumes_db.has(bus_name):
		push_warning("SettingsManager: bus desconocido '%s'." % bus_name)
		return
	bus_volumes_db[bus_name] = clampf(value_db, MIN_DB, MAX_DB)
	_apply_bus_volume(bus_name)
	setting_changed.emit("audio", bus_name, bus_volumes_db[bus_name])


## Útil para sliders 0..1.
func set_bus_volume_linear(bus_name: String, value_linear: float) -> void:
	var v: float = clampf(value_linear, 0.0, 1.0)
	set_bus_volume_db(bus_name, MIN_DB if v <= 0.0001 else linear_to_db(v))


func get_bus_volume_db(bus_name: String) -> float:
	return bus_volumes_db.get(bus_name, 0.0)


func get_bus_volume_linear(bus_name: String) -> float:
	var db: float = get_bus_volume_db(bus_name)
	return 0.0 if db <= MIN_DB else clampf(db_to_linear(db), 0.0, 1.0)


func set_subtitles_enabled(value: bool) -> void:
	subtitles_enabled = value
	setting_changed.emit("subtitles", "enabled", value)


func set_subtitle_font_size(value: int) -> void:
	subtitle_font_size = clampi(value, MIN_FONT_SIZE, MAX_FONT_SIZE)
	setting_changed.emit("subtitles", "font_size", subtitle_font_size)


# ------------------------------------------------------------------ Internos

func _apply_fullscreen() -> void:
	var window: Window = get_window()
	var is_full: bool = window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen == is_full:
		return
	if fullscreen:
		_windowed_size = window.size
		_windowed_position = window.position
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		# Al salir se recupera el tamaño y la posición de antes (o 1280x720 centrado si no hay).
		var screen: int = window.current_screen
		var size_back: Vector2i = _windowed_size if _windowed_size != Vector2i.ZERO else Vector2i(1280, 720)
		var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen)
		size_back = Vector2i(mini(size_back.x, usable.size.x), mini(size_back.y, usable.size.y))
		window.size = size_back
		window.position = _windowed_position if _windowed_size != Vector2i.ZERO else usable.position + (usable.size - size_back) / 2


## F11 / Alt+Intro alternan pantalla completa en cualquier pantalla y lo dejan guardado.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		get_viewport().set_input_as_handled()
		set_fullscreen(not fullscreen)
		save_settings()


## Si el sistema cambia el modo de ventana por su cuenta, el ajuste se pone al día.
func _on_window_size_changed() -> void:
	var window: Window = get_window()
	var is_full: bool = window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	if is_full != fullscreen:
		fullscreen = is_full
		setting_changed.emit("graphics", "fullscreen", fullscreen)


func _apply_vsync() -> void:
	var mode: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(mode)


func _apply_resolution_scale() -> void:
	get_tree().root.scaling_3d_scale = resolution_scale


func _apply_bus_volume(bus_name: String) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		push_warning("SettingsManager: el bus '%s' no existe en el AudioBusLayout." % bus_name)
		return
	var db: float = bus_volumes_db[bus_name]
	AudioServer.set_bus_volume_db(idx, db)
	AudioServer.set_bus_mute(idx, db <= MIN_DB)


func _read_bool(cfg: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var v: Variant = cfg.get_value(section, key, fallback)
	return v if v is bool else fallback


func _read_float(cfg: ConfigFile, section: String, key: String, fallback: float) -> float:
	var v: Variant = cfg.get_value(section, key, fallback)
	if v is float or v is int:
		return float(v)
	return fallback


func _read_int(cfg: ConfigFile, section: String, key: String, fallback: int) -> int:
	var v: Variant = cfg.get_value(section, key, fallback)
	if v is int or v is float:
		return int(v)
	return fallback
