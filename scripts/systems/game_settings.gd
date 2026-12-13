
extends Node

const SAVE_PATH = "user://settings.cfg"

var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 1.0

var fullscreen: bool = false
var screen_shake: bool = true


func _ready() -> void:

	load_settings()

	apply_audio()

	apply_display()


# VOLUMEN
func set_volume(bus: String, value: float) -> void:

	value = clampf(value, 0.0, 1.0)

	match bus:

		"Master":
			master_volume = value

		"Music":
			music_volume = value

		"SFX":
			sfx_volume = value

		_:
			return

	apply_audio()

	save_settings()


func apply_audio() -> void:

	apply_bus_volume("Master", master_volume)

	apply_bus_volume("Music", music_volume)

	apply_bus_volume("SFX", sfx_volume)


func apply_bus_volume(
	bus: String,
	value: float
) -> void:

	var index: int = AudioServer.get_bus_index(bus)

	if index == -1:
		return

	AudioServer.set_bus_mute(
		index,
		value <= 0.0
	)

	AudioServer.set_bus_volume_db(
		index,
		linear_to_db(maxf(value, 0.0001))
	)


# PANTALLA COMPLETA
func set_fullscreen(enabled: bool) -> void:

	fullscreen = enabled

	apply_display()

	save_settings()


func apply_display() -> void:

	if OS.has_feature("web"):
		return

	if fullscreen:

		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN
		)

	else:

		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED
		)


# SACUDIDA DE CAMARA
func set_screen_shake(enabled: bool) -> void:

	screen_shake = enabled

	save_settings()


# GUARDAR CONFIGURACION
func save_settings() -> void:

	var config = ConfigFile.new()

	config.set_value(
		"audio", "master", master_volume
	)

	config.set_value(
		"audio", "music", music_volume
	)

	config.set_value(
		"audio", "sfx", sfx_volume
	)

	config.set_value(
		"display", "fullscreen", fullscreen
	)

	config.set_value(
		"display", "screen_shake", screen_shake
	)

	var error = config.save(SAVE_PATH)

	if error != OK:

		push_warning("Could not save settings")


# CARGAR CONFIGURACION
func load_settings() -> void:

	var config = ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	master_volume = clampf(
		float(config.get_value("audio", "master", 1.0)),
		0.0, 1.0
	)

	music_volume = clampf(
		float(config.get_value("audio", "music", 0.8)),
		0.0, 1.0
	)

	sfx_volume = clampf(
		float(config.get_value("audio", "sfx", 1.0)),
		0.0, 1.0
	)

	fullscreen = bool(
		config.get_value("display", "fullscreen", false)
	)

	screen_shake = bool(
		config.get_value("display", "screen_shake", true)
	)


# RESTAURAR CONFIGURACION
func restore_defaults() -> void:

	master_volume = 1.0
	music_volume = 0.8
	sfx_volume = 1.0

	fullscreen = false
	screen_shake = true

	apply_audio()
	apply_display()
	save_settings()
