
extends CanvasLayer

signal upgrade_selected(upgrade: String, value: float)

@export var upgrades: Array[UpgradeData] = []

@onready var panel: PanelContainer = $Panel
@onready var title: Label = $Panel/Options/Title

@onready var cards: Array[Button] = [
	$Panel/Options/Cards/Card1,
	$Panel/Options/Cards/Card2,
	$Panel/Options/Cards/Card3
]

@onready var confirm_button: Button = $Panel/Options/ConfirmButton

var menu_open: bool = false
var selected_index: int = -1
var available_upgrades: Array[Dictionary] = []

const RARITY_NAMES = [
	"COMMON",
	"RARE",
	"EPIC",
	"LEGENDARY"
]

const RARITY_COLORS = [
	Color("#9CA3AF"),
	Color("#3B82F6"),
	Color("#A855F7"),
	Color("#EAB308")
]


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	panel.hide()

	for i in range(cards.size()):

		cards[i].toggle_mode = true
		cards[i].pressed.connect(select_card.bind(i))

	confirm_button.text = "CONFIRM UPGRADE"
	confirm_button.pressed.connect(confirm_upgrade)
	confirm_button.disabled = true


# COMPROBAR LOS RECURSOS
func validate_upgrades() -> bool:

	if upgrades.size() != 6:
		push_error("Debes asignar las seis mejoras")
		return false

	var ids: Array[String] = []

	for upgrade in upgrades:

		if upgrade == null:
			push_error("Hay una mejora sin asignar")
			return false

		if upgrade.upgrade_id.is_empty():
			push_error("Una mejora no tiene ID")
			return false

		if upgrade.upgrade_id in ids:
			push_error("Hay mejoras repetidas")
			return false

		ids.append(upgrade.upgrade_id)

	return true


# ABRIR MENU
func open_menu() -> void:

	if menu_open:
		return

	if not validate_upgrades():
		return

	selected_index = -1

	title.text = "CHOOSE YOUR UPGRADE"
	confirm_button.disabled = true

	# Generar las cartas antes de pausar
	print("GENERANDO MEJORAS")

	generate_upgrades()

	set_cards_enabled(false)

	menu_open = true

	# Mostrar el menu completo
	show()
	panel.show()

	print("MENU DE MEJORAS VISIBLE")

	# Pausar solamente despues de mostrar el menu
	get_tree().paused = true

	await get_tree().create_timer(0.5, true).timeout

	if menu_open:
		set_cards_enabled(true)


# ELEGIR RAREZA
func roll_rarity() -> int:

	var chance: float = randf() * 100.0

	if chance < 60.0:
		return 0

	elif chance < 85.0:
		return 1

	elif chance < 97.0:
		return 2

	else:
		return 3


# GENERAR TRES MEJORAS
func generate_upgrades() -> void:

	available_upgrades.clear()

	var pool: Array[UpgradeData] = upgrades.duplicate()

	pool.shuffle()

	for i in range(3):

		var upgrade: UpgradeData = pool[i]

		var rarity: int = roll_rarity()

		var value: float = upgrade.get_value(rarity)

		available_upgrades.append({
			"data": upgrade,
			"rarity": rarity,
			"value": value
		})

		var description: String = upgrade.description.replace(
			"%s",
			str(roundi(value))
		)

		description = description.replace("%%", "%")

		cards[i].text = "%s\n\n%s\n\n%s" % [
			RARITY_NAMES[rarity],
			upgrade.upgrade_name,
			description
		]

		cards[i].icon = upgrade.icon

		cards[i].set_pressed_no_signal(false)

		apply_card_style(
			cards[i],
			RARITY_COLORS[rarity]
		)


# CREAR ESTILO VISUAL
func create_card_style(
	border_color: Color,
	background_color: Color,
	border_size: int
) -> StyleBoxFlat:

	var style = StyleBoxFlat.new()

	style.bg_color = background_color
	style.border_color = border_color

	style.set_border_width_all(border_size)
	style.set_corner_radius_all(8)

	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 12
	style.content_margin_bottom = 12

	return style


# APLICAR COLOR DE RAREZA
func apply_card_style(
	card: Button,
	color: Color
) -> void:

	var normal_style = create_card_style(
		color,
		Color("#252933"),
		3
	)

	var hover_style = create_card_style(
		color,
		Color("#353B48"),
		4
	)

	var pressed_style = create_card_style(
		color,
		color.darkened(0.8),
		5
	)

	card.add_theme_stylebox_override(
		"normal", normal_style
	)

	card.add_theme_stylebox_override(
		"hover", hover_style
	)

	card.add_theme_stylebox_override(
		"pressed", pressed_style
	)

	card.add_theme_stylebox_override(
		"hover_pressed", pressed_style
	)

	card.add_theme_stylebox_override(
		"disabled", normal_style
	)

	card.add_theme_color_override(
		"font_color", color
	)

	card.add_theme_color_override(
		"font_hover_color", color.lightened(0.2)
	)

	card.add_theme_color_override(
		"font_pressed_color", color
	)


# HABILITAR CARTAS
func set_cards_enabled(enabled: bool) -> void:

	for card in cards:
		card.disabled = not enabled


# SELECCIONAR CARTA
func select_card(index: int) -> void:

	if not menu_open:
		return

	if cards[index].disabled:
		return

	selected_index = index

	for i in range(cards.size()):

		cards[i].set_pressed_no_signal(
			i == selected_index
		)

	var upgrade: UpgradeData = (
		available_upgrades[index]["data"]
	)

	title.text = "SELECTED: " + upgrade.upgrade_name

	confirm_button.disabled = false


# CONFIRMAR MEJORA
func confirm_upgrade() -> void:

	if not menu_open:
		return

	if selected_index < 0:
		return

	var selected: Dictionary = (
		available_upgrades[selected_index]
	)

	var upgrade: UpgradeData = selected["data"]
	var value: float = selected["value"]

	menu_open = false

	confirm_button.disabled = true

	set_cards_enabled(false)

	panel.hide()

	print("MEJORA: ", upgrade.upgrade_name)
	print("RAREZA: ", RARITY_NAMES[selected["rarity"]])
	print("VALOR: ", value)

	upgrade_selected.emit(
		upgrade.upgrade_id,
		value
	)
