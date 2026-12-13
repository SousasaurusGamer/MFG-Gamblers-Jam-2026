extends Control

# El unico modo jugable.
const ARENA_PATH: String = "res://scenes/levels/endless_arena.tscn"

# Asigna las escenas que ya utilizabas en el Inspector.
@export_file("*.tscn") var how_to_play_scene_path: String = ""
@export_file("*.tscn") var settings_scene_path: String = ""
@export var transition_duration: float = 0.6

@onready var buttons = get_node_or_null("Buttons")
@onready var menu_music = get_node_or_null("MenuMusic") as AudioStreamPlayer
@onready var fade = get_node_or_null("Fade") as ColorRect

var transitioning: bool = false
var play_button: Button
var record_label: Label


func _ready() -> void:
	get_tree().paused = false
	EndlessStats.cancel_run()

	if buttons == null:
		push_error("MainMenu: falta el nodo Buttons")
		return

	play_button = buttons.get_node_or_null("PlayButton") as Button
	var endless_button = buttons.get_node_or_null("EndlessButton") as Button

	# Reutilizar el boton Endless si no existe Play.
	if play_button == null:
		play_button = endless_button
	if play_button == null:
		play_button = Button.new()
		play_button.name = "PlayButton"
		buttons.add_child(play_button)
		buttons.move_child(play_button, 0)

	if is_instance_valid(endless_button) and endless_button != play_button:
		endless_button.hide()
		endless_button.disabled = true

	play_button.text = "PLAY"
	play_button.show()
	play_button.disabled = false
	connect_button(play_button, _on_play_button_pressed)

	var how_button = buttons.get_node_or_null("HowToPlayButton") as Button
	var settings_button = buttons.get_node_or_null("SettingsButton") as Button
	var exit_button = buttons.get_node_or_null("ExitButton") as Button
	connect_button(how_button, _on_how_to_play_button_pressed)
	connect_button(settings_button, _on_settings_button_pressed)
	connect_button(exit_button, _on_exit_button_pressed)

	# Si no se asignaron rutas, buscar los nombres convencionales.
	if how_to_play_scene_path.is_empty():
		how_to_play_scene_path = find_scene([
			"res://scenes/menus/how_to_play.tscn",
			"res://scenes/menus/how_to_play_menu.tscn"
		])
	if settings_scene_path.is_empty():
		settings_scene_path = find_scene([
			"res://scenes/menus/settings.tscn",
			"res://scenes/menus/settings_menu.tscn"
		])

	if is_instance_valid(how_button):
		how_button.disabled = how_to_play_scene_path.is_empty() or not ResourceLoader.exists(how_to_play_scene_path)
	if is_instance_valid(settings_button):
		settings_button.disabled = settings_scene_path.is_empty() or not ResourceLoader.exists(settings_scene_path)

	update_endless_record()
	play_button.grab_focus()

	if is_instance_valid(fade):
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fade.show()
		fade.color = Color(0, 0, 0, 1)
		var tween = create_tween()
		tween.tween_property(fade, "color:a", 0.0, transition_duration)


func find_scene(paths: Array) -> String:
	for path in paths:
		if ResourceLoader.exists(path):
			return path
	return ""


func connect_button(button: Button, callback: Callable) -> void:
	if not is_instance_valid(button):
		return
	# Evitar conexiones duplicadas de la version anterior del menu.
	for connection in button.pressed.get_connections():
		button.pressed.disconnect(connection["callable"])
	button.pressed.connect(callback)


func update_endless_record() -> void:
	record_label = buttons.get_node_or_null("RecordLabel") as Label
	if record_label == null:
		record_label = Label.new()
		record_label.name = "RecordLabel"
		buttons.add_child(record_label)
		buttons.move_child(record_label, play_button.get_index() + 1)
	record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record_label.add_theme_font_size_override("font_size", 20)
	record_label.add_theme_color_override("font_color", Color.GOLD)
	record_label.text = "PERSONAL BEST: %d WAVES" % EndlessStats.best_waves
	record_label.show()


func _on_play_button_pressed() -> void:
	change_scene(ARENA_PATH)


func _on_endless_button_pressed() -> void:
	change_scene(ARENA_PATH)


func _on_how_to_play_button_pressed() -> void:
	change_scene(how_to_play_scene_path)


func _on_settings_button_pressed() -> void:
	change_scene(settings_scene_path)


func _on_exit_button_pressed() -> void:
	if not transitioning:
		get_tree().quit()


func change_scene(path: String) -> void:
	if transitioning:
		return
	if path.is_empty() or not ResourceLoader.exists(path):
		push_error("Scene not found: " + path)
		return
	transitioning = true

	if is_instance_valid(fade) or is_instance_valid(menu_music):
		var tween = create_tween().set_parallel(true)
		if is_instance_valid(fade):
			fade.show()
			fade.mouse_filter = Control.MOUSE_FILTER_STOP
			tween.tween_property(fade, "color:a", 1.0, transition_duration)
		if is_instance_valid(menu_music):
			tween.tween_property(menu_music, "volume_db", -80.0, transition_duration)
		await tween.finished

	var error = get_tree().change_scene_to_file(path)
	if error != OK:
		transitioning = false
		if is_instance_valid(fade):
			fade.color.a = 0.0
			fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		push_error("Could not open scene: " + path)
