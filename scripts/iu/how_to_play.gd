
extends Control

@export var main_menu_scene: PackedScene

var fade: ColorRect
var back_button: Button
var transitioning: bool = false


func _ready() -> void:

	create_interface()

	var tween = create_tween()

	tween.tween_property(
		fade,
		"modulate:a",
		0.0,
		0.5
	)


# CREAR INTERFAZ
func create_interface() -> void:

	# Fondo
	var background = ColorRect.new()

	background.color = Color("#101116")

	add_child(background)

	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Contenedor principal
	var center = CenterContainer.new()

	add_child(center)

	center.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var content = VBoxContainer.new()

	content.add_theme_constant_override(
		"separation", 20
	)

	center.add_child(content)

	# Titulo
	var title = create_label(
		"HOW TO PLAY",
		46,
		Color.GOLD
	)

	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	content.add_child(title)

	# Columnas
	var columns = HBoxContainer.new()

	columns.add_theme_constant_override(
		"separation", 25
	)

	content.add_child(columns)

	# PANEL DE CONTROLES
	var controls = create_panel(columns)

	controls.add_child(
		create_label("CONTROLS", 26, Color.GOLD)
	)

	add_control(controls, "W A S D", "Move")
	add_control(controls, "LMB", "Attack / Shoot")
	add_control(controls, "RMB", "Block / Parry")
	add_control(controls, "SPACE", "Jump / Dodge")
	add_control(controls, "Q", "Switch weapon")
	add_control(controls, "E", "Open chest")
	add_control(controls, "ESC", "Pause")

	# PANEL DE COMBATE
	var combat = create_panel(columns)

	combat.add_child(
		create_label("COMBAT SYSTEM", 26, Color.GOLD)
	)

	add_mechanic(
		combat,
		"PERFECT PARRY",
		"Block just before impact. Two parries stun normal enemies. The boss requires five.",
		Color("#22D3EE")
	)

	add_mechanic(
		combat,
		"CRANKED TO 11",
		"Land 11 consecutive hits to increase your damage, speed and attack rate.",
		Color("#FACC15")
	)

	add_mechanic(
		combat,
		"UPGRADES",
		"Upgrade one weapon after each wave. Open chests to improve your stats.",
		Color("#A855F7")
	)

	add_mechanic(
		combat,
		"SURVIVE",
		"Complete five waves and defeat the final boss.",
		Color("#EF4444")
	)

	# BOTON REGRESAR
	back_button = Button.new()

	back_button.text = "BACK TO MENU"

	back_button.custom_minimum_size = Vector2(
		0, 55
	)

	back_button.add_theme_font_size_override(
		"font_size", 24
	)

	content.add_child(back_button)

	back_button.pressed.connect(return_to_menu)

	# TRANSICION
	fade = ColorRect.new()

	fade.color = Color.BLACK

	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(fade)

	fade.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)


# CREAR PANEL
func create_panel(parent: Node) -> VBoxContainer:

	var panel = PanelContainer.new()

	panel.custom_minimum_size = Vector2(500, 480)

	parent.add_child(panel)

	var style = StyleBoxFlat.new()

	style.bg_color = Color("#242833")

	style.set_corner_radius_all(10)

	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18

	panel.add_theme_stylebox_override(
		"panel", style
	)

	var content = VBoxContainer.new()

	content.add_theme_constant_override(
		"separation", 12
	)

	panel.add_child(content)

	return content


# CREAR LABEL
func create_label(
	message: String,
	font_size: int,
	color: Color
) -> Label:

	var label = Label.new()

	label.text = message

	label.add_theme_font_size_override(
		"font_size", font_size
	)

	label.add_theme_color_override(
		"font_color", color
	)

	return label


# AGREGAR CONTROL
func add_control(
	parent: VBoxContainer,
	key: String,
	action: String
) -> void:

	var row = HBoxContainer.new()

	row.add_theme_constant_override(
		"separation", 20
	)

	parent.add_child(row)

	var key_label = create_label(
		key,
		20,
		Color("#FACC15")
	)

	key_label.custom_minimum_size = Vector2(
		130, 35
	)

	row.add_child(key_label)

	var action_label = create_label(
		action,
		20,
		Color.WHITE
	)

	row.add_child(action_label)


# AGREGAR MECANICA
func add_mechanic(
	parent: VBoxContainer,
	heading: String,
	description: String,
	color: Color
) -> void:

	var title = create_label(
		heading,
		21,
		color
	)

	parent.add_child(title)

	var text = create_label(
		description,
		17,
		Color("#D1D5DB")
	)

	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	parent.add_child(text)


# REGRESAR CON ESC
func _unhandled_input(event: InputEvent) -> void:

	if event.is_action_pressed("ui_cancel"):

		return_to_menu()

		get_viewport().set_input_as_handled()


# VOLVER AL MENU PRINCIPAL
func return_to_menu() -> void:

	if transitioning:
		return

	if main_menu_scene == null:

		push_error("Falta asignar Main Menu Scene")
		return

	transitioning = true

	back_button.disabled = true

	var tween = create_tween()

	tween.tween_property(
		fade,
		"modulate:a",
		1.0,
		0.5
	)

	await tween.finished

	get_tree().change_scene_to_packed(
		main_menu_scene
	)
