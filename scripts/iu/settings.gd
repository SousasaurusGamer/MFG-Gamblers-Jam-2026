
extends Control

@export_file("*.tscn")
var main_menu_path: String = "res://scenes/menus/main_menu.tscn"

var master_slider: HSlider
var music_slider: HSlider
var sfx_slider: HSlider

var fullscreen_button: CheckButton
var shake_button: CheckButton

var fade: ColorRect
var transitioning: bool = false


func _ready() -> void:

	create_interface()

	refresh_settings()

	var tween = create_tween()

	tween.tween_property(
		fade, "modulate:a", 0.0, 0.5
	)


# CREAR INTERFAZ
func create_interface() -> void:

	var background = ColorRect.new()

	background.color = Color("#101116")

	add_child(background)

	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var center = CenterContainer.new()

	add_child(center)

	center.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var content = VBoxContainer.new()

	content.custom_minimum_size = Vector2(700, 0)

	content.add_theme_constant_override(
		"separation", 16
	)

	center.add_child(content)

	# TITULO
	var title = create_label(
		"SETTINGS", 44, Color.GOLD
	)

	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	content.add_child(title)

	# AUDIO
	content.add_child(
		create_label("AUDIO", 24, Color.GOLD)
	)

	master_slider = create_volume_slider(
		content, "MASTER VOLUME", "Master"
	)

	music_slider = create_volume_slider(
		content, "MUSIC", "Music"
	)

	sfx_slider = create_volume_slider(
		content, "SOUND EFFECTS", "SFX"
	)

	content.add_child(HSeparator.new())

	# PANTALLA
	content.add_child(
		create_label("DISPLAY", 24, Color.GOLD)
	)

	fullscreen_button = CheckButton.new()

	fullscreen_button.text = "FULLSCREEN"

	fullscreen_button.add_theme_font_size_override(
		"font_size", 22
	)

	content.add_child(fullscreen_button)

	fullscreen_button.toggled.connect(
		GameSettings.set_fullscreen
	)

	if OS.has_feature("web"):

		fullscreen_button.disabled = true

		fullscreen_button.text = "FULLSCREEN (DESKTOP ONLY)"

	# SACUDIDA DE CAMARA
	shake_button = CheckButton.new()

	shake_button.text = "SCREEN SHAKE"

	shake_button.add_theme_font_size_override(
		"font_size", 22
	)

	content.add_child(shake_button)

	shake_button.toggled.connect(
		GameSettings.set_screen_shake
	)

	# BOTONES
	var reset_button = create_button(
		"RESTORE DEFAULTS"
	)

	content.add_child(reset_button)

	reset_button.pressed.connect(
		restore_defaults
	)

	var back_button = create_button(
		"BACK TO MENU"
	)

	content.add_child(back_button)

	back_button.pressed.connect(
		return_to_menu
	)

	# TRANSICION
	fade = ColorRect.new()

	fade.color = Color.BLACK

	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(fade)

	fade.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)


# CREAR CONTROL DE VOLUMEN
func create_volume_slider(
	parent: VBoxContainer,
	title: String,
	bus: String
) -> HSlider:

	var row = HBoxContainer.new()

	parent.add_child(row)

	var label = create_label(
		title, 20, Color.WHITE
	)

	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	row.add_child(label)

	var percentage = create_label(
		"100%", 20, Color.GOLD
	)

	row.add_child(percentage)

	var slider = HSlider.new()

	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1

	slider.custom_minimum_size = Vector2(
		0, 25
	)

	parent.add_child(slider)

	slider.value_changed.connect(
		func(value: float):

			percentage.text = "%d%%" % int(value)

			GameSettings.set_volume(
				bus, value / 100.0
			)
	)

	# Actualizar texto inicial y al restaurar
	slider.set_meta("percentage_label", percentage)

	return slider


# ACTUALIZAR INTERFAZ
func refresh_settings() -> void:

	refresh_slider(
		master_slider,
		GameSettings.master_volume
	)

	refresh_slider(
		music_slider,
		GameSettings.music_volume
	)

	refresh_slider(
		sfx_slider,
		GameSettings.sfx_volume
	)

	fullscreen_button.set_pressed_no_signal(
		GameSettings.fullscreen
	)

	shake_button.set_pressed_no_signal(
		GameSettings.screen_shake
	)


func refresh_slider(
	slider: HSlider,
	value: float
) -> void:

	slider.set_value_no_signal(value * 100.0)

	var percentage: Label = slider.get_meta(
		"percentage_label"
	)

	percentage.text = "%d%%" % roundi(value * 100.0)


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


# CREAR BOTON
func create_button(message: String) -> Button:

	var button = Button.new()

	button.text = message

	button.custom_minimum_size = Vector2(
		0, 50
	)

	button.add_theme_font_size_override(
		"font_size", 22
	)

	return button


# RESTAURAR VALORES
func restore_defaults() -> void:

	GameSettings.restore_defaults()

	refresh_settings()


# REGRESAR CON ESC
func _unhandled_input(event: InputEvent) -> void:

	if event.is_action_pressed("ui_cancel"):

		return_to_menu()

		get_viewport().set_input_as_handled()


# VOLVER AL MENU
func return_to_menu() -> void:

	if transitioning:
		return

	transitioning = true

	fade.mouse_filter = Control.MOUSE_FILTER_STOP

	var tween = create_tween()

	tween.tween_property(
		fade, "modulate:a", 1.0, 0.5
	)

	await tween.finished

	get_tree().change_scene_to_file(
		main_menu_path
	)
