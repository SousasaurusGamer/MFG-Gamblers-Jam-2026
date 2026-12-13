
extends CanvasLayer

signal weapon_selected(upgrade: String)

var melee_button: Button
var arm_button: Button


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	layer = 3

	create_menu()

	hide()


# CREAR INTERFAZ
func create_menu() -> void:

	var root = Control.new()

	add_child(root)

	root.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Fondo oscuro
	var background = ColorRect.new()

	background.color = Color("#000000CC")

	root.add_child(background)

	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Centrar menu
	var center = CenterContainer.new()

	root.add_child(center)

	center.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var content = VBoxContainer.new()

	content.add_theme_constant_override(
		"separation", 25
	)

	center.add_child(content)

	# TITULO
	var title = Label.new()

	title.text = "WAVE COMPLETED"

	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	title.add_theme_font_size_override(
		"font_size", 42
	)

	title.add_theme_color_override(
		"font_color", Color("#FACC15")
	)

	content.add_child(title)

	# SUBTITULO
	var subtitle = Label.new()

	subtitle.text = "CHOOSE YOUR WEAPON UPGRADE"

	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	subtitle.add_theme_font_size_override(
		"font_size", 24
	)

	content.add_child(subtitle)

	# CONTENEDOR DE BOTONES
	var buttons = HBoxContainer.new()

	buttons.add_theme_constant_override(
		"separation", 30
	)

	content.add_child(buttons)

	# BOTON ARMA CUERPO A CUERPO
	melee_button = Button.new()

	melee_button.custom_minimum_size = Vector2(
		320, 180
	)

	melee_button.add_theme_font_size_override(
		"font_size", 22
	)

	melee_button.add_theme_color_override(
		"font_color", Color("#EF4444")
	)

	buttons.add_child(melee_button)

	melee_button.pressed.connect(
		_select_weapon.bind("melee_weapon")
	)

	# BOTON BRAZO ROBOTICO
	arm_button = Button.new()

	arm_button.custom_minimum_size = Vector2(
		320, 180
	)

	arm_button.add_theme_font_size_override(
		"font_size", 22
	)

	arm_button.add_theme_color_override(
		"font_color", Color("#A855F7")
	)

	buttons.add_child(arm_button)

	arm_button.pressed.connect(
		_select_weapon.bind("robotic_arm")
	)


# ABRIR MENU
func open_menu(player) -> void:

	var melee_level: int = player.weapon_level

	var arm_level: int = player.arm_level

	melee_button.disabled = melee_level >= 6

	arm_button.disabled = arm_level >= 4

	# Mostrar nivel del arma
	if melee_level >= 6:

		melee_button.text = "MELEE\nMAX LEVEL"

	else:

		melee_button.text = (
			"MELEE\n%s\nLV. %d > %d" % [
				player.get_weapon_name(),
				melee_level,
				melee_level + 1
			]
		)

	# Mostrar nivel del brazo
	if arm_level >= 4:

		arm_button.text = "ARM\nMAX LEVEL"

	else:

		arm_button.text = (
			"ARM\n%s\nLV. %d > %d" % [
				player.get_shot_name(),
				arm_level,
				arm_level + 1
			]
		)

	# Si ambas armas estan al maximo
	if melee_button.disabled and arm_button.disabled:

		hide()

		weapon_selected.emit("skip")

		return

	show()

	get_tree().paused = true

	if not melee_button.disabled:

		melee_button.grab_focus()

	else:

		arm_button.grab_focus()


# SELECCIONAR MEJORA
func _select_weapon(upgrade: String) -> void:

	if not visible:
		return

	hide()

	weapon_selected.emit(upgrade)
