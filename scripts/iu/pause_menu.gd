
extends CanvasLayer

@export_file("*.tscn") var main_menu_scene_path: String

@onready var resume_button: Button = $Panel/Buttons/ResumeButton
@onready var restart_button: Button = $Panel/Buttons/RestartButton
@onready var main_menu_button: Button = $Panel/Buttons/MainMenuButton

var is_paused: bool = false


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	hide()

	resume_button.pressed.connect(resume_game)
	restart_button.pressed.connect(restart_game)
	main_menu_button.pressed.connect(return_to_menu)


# DETECTAR TECLA ESC
func _input(event: InputEvent) -> void:

	if event.is_action_pressed("ui_cancel"):

		if is_paused:

			resume_game()

		elif not get_tree().paused:

			pause_game()

		else:

			return

		get_viewport().set_input_as_handled()


# PAUSAR PARTIDA
func pause_game() -> void:

	is_paused = true

	get_tree().paused = true

	show()

	resume_button.grab_focus()

	print("JUEGO PAUSADO")


# CONTINUAR PARTIDA
func resume_game() -> void:

	is_paused = false

	hide()

	get_tree().paused = false

	print("JUEGO REANUDADO")


# REINICIAR PARTIDA
func restart_game() -> void:

	get_tree().paused = false

	var result = get_tree().reload_current_scene()

	if result != OK:

		push_error("No se pudo reiniciar la partida")

		pause_game()


# REGRESAR AL MENU PRINCIPAL
func return_to_menu() -> void:

	if main_menu_scene_path.is_empty():

		push_error("Falta asignar Main Menu Scene Path")
		return

	get_tree().paused = false

	var result = get_tree().change_scene_to_file(
		main_menu_scene_path
	)

	if result != OK:

		push_error("No se pudo cargar el menu principal")

		pause_game()
