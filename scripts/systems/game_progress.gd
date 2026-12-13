
extends Node

const SAVE_PATH = "user://progress.cfg"

signal endless_unlocked

var main_completed: bool = false


func _ready() -> void:

	load_progress()


# COMPROBAR DESBLOQUEO
func is_endless_unlocked() -> bool:

	return main_completed


# COMPLETAR MODO PRINCIPAL
func complete_main_mode() -> void:

	if main_completed:
		return

	main_completed = true

	save_progress()

	endless_unlocked.emit()

	print("ENDLESS MODE UNLOCKED!")


# GUARDAR PROGRESO
func save_progress() -> void:

	var config = ConfigFile.new()

	config.set_value(
		"progress",
		"main_completed",
		main_completed
	)

	var error = config.save(SAVE_PATH)

	if error != OK:

		push_warning("Could not save progress")


# CARGAR PROGRESO
func load_progress() -> void:

	var config = ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	main_completed = bool(
		config.get_value(
			"progress",
			"main_completed",
			false
		)
	)
