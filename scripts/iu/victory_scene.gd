
extends Control

@export var arena_scene: PackedScene
@export var main_menu_scene: PackedScene

@export var typing_speed: float = 0.04

var dialogue: Label
var replay_button: Button
var menu_button: Button
var fade: ColorRect

var transitioning: bool = false

const DIALOGUES = [
	"Well... that was entertaining.",
	"I thought you'd get me killed again.",
	"Turns out you're not completely useless.",
	"So... another round?"
]


func _ready() -> void:

	get_tree().paused = false

	create_interface()

	# Revelar pantalla
	var tween = create_tween()

	tween.tween_property(
		fade,
		"modulate:a",
		0.0,
		1.2
	)

	await tween.finished

	await get_tree().create_timer(0.5).timeout

	# Dialogos del personaje
	for line in DIALOGUES:

		await type_text(line)

		await get_tree().create_timer(1.2).timeout

	# Mostrar botones
	replay_button.show()
	menu_button.show()


# CREAR INTERFAZ
func create_interface() -> void:

	# Fondo
	var background = create_rectangle(
		Rect2(0, 0, 1280, 720),
		Color("#101116")
	)

	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Titulo
	create_label(
		"VICTORY",
		Rect2(240, 40, 800, 100),
		64,
		Color.GOLD
	)

	# Sombra del jefe
	create_rectangle(
		Rect2(330, 438, 620, 20),
		Color("#08090C")
	)

	# Cuerpo del jefe derrotado
	create_rectangle(
		Rect2(350, 350, 580, 90),
		Color("#7F1D1D")
	)

	create_rectangle(
		Rect2(350, 350, 580, 12),
		Color("#B91C1C")
	)

	# Torso del protagonista
	create_rectangle(
		Rect2(600, 225, 65, 100),
		Color("#3B82F6")
	)

	# Cabeza
	create_rectangle(
		Rect2(605, 165, 55, 60),
		Color("#60A5FA")
	)

	# Visor
	create_rectangle(
		Rect2(615, 185, 40, 12),
		Color("#172554")
	)

	# Pierna horizontal
	create_rectangle(
		Rect2(620, 320, 95, 30),
		Color("#2563EB")
	)

	# Pierna vertical
	create_rectangle(
		Rect2(685, 340, 30, 65),
		Color("#2563EB")
	)

	# Brazo robotico
	create_rectangle(
		Rect2(665, 260, 55, 20),
		Color("#64748B")
	)

	# Arma apoyada
	var weapon = create_rectangle(
		Rect2(540, 250, 15, 110),
		Color("#9CA3AF")
	)

	weapon.rotation_degrees = 20.0

	# Texto del personaje
	dialogue = create_label(
		"",
		Rect2(140, 475, 1000, 85),
		30,
		Color.WHITE
	)

	# Boton de volver a jugar
	replay_button = create_button(
		"PLAY AGAIN",
		Rect2(310, 595, 310, 65)
	)

	replay_button.pressed.connect(restart_game)

	# Boton del menu principal
	menu_button = create_button(
		"MAIN MENU",
		Rect2(660, 595, 310, 65)
	)

	menu_button.pressed.connect(return_to_menu)

	replay_button.hide()
	menu_button.hide()

	# Transicion negra
	fade = create_rectangle(
		Rect2(0, 0, 1280, 720),
		Color.BLACK
	)

	fade.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)


# CREAR RECTANGULO
func create_rectangle(
	rect: Rect2,
	color: Color
) -> ColorRect:

	var node = ColorRect.new()

	add_child(node)

	node.position = rect.position
	node.size = rect.size
	node.color = color

	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	return node


# CREAR TEXTO
func create_label(
	message: String,
	rect: Rect2,
	font_size: int,
	color: Color
) -> Label:

	var label = Label.new()

	add_child(label)

	label.position = rect.position
	label.size = rect.size

	label.text = message

	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	label.add_theme_font_size_override(
		"font_size",
		font_size
	)

	label.add_theme_color_override(
		"font_color",
		color
	)

	return label


# CREAR BOTON
func create_button(
	message: String,
	rect: Rect2
) -> Button:

	var button = Button.new()

	add_child(button)

	button.position = rect.position
	button.size = rect.size

	button.text = message

	button.add_theme_font_size_override(
		"font_size",
		26
	)

	return button


# EFECTO MAQUINA DE ESCRIBIR
func type_text(message: String) -> void:

	dialogue.text = message

	dialogue.visible_characters = 0

	for i in range(message.length()):

		dialogue.visible_characters = i + 1

		await get_tree().create_timer(
			typing_speed
		).timeout


# REINICIAR PARTIDA
func restart_game() -> void:

	transition_to_scene(arena_scene)


# REGRESAR AL MENU
func return_to_menu() -> void:

	transition_to_scene(main_menu_scene)


# TRANSICION ENTRE ESCENAS
func transition_to_scene(scene: PackedScene) -> void:

	if transitioning:
		return

	if scene == null:

		push_error("Falta asignar la escena")
		return

	transitioning = true

	replay_button.disabled = true
	menu_button.disabled = true

	var tween = create_tween()

	tween.tween_property(
		fade,
		"modulate:a",
		1.0,
		0.6
	)

	await tween.finished

	get_tree().change_scene_to_packed(scene)
