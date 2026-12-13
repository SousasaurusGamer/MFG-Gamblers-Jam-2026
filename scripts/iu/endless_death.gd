extends Control

const ARENA_PATH = "res://scenes/levels/endless_arena.tscn"
const MENU_PATH = "res://scenes/menus/main_menu.tscn"

var content: VBoxContainer
var transitioning: bool = false

func _ready() -> void:
	get_tree().paused = false
	var background = ColorRect.new()
	background.color = Color("#101116")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content = VBoxContainer.new()
	content.custom_minimum_size.x = 800
	content.add_theme_constant_override("separation", 12)
	center.add_child(content)
	show_results()

func add_label(message: String, font_size: int, color: Color = Color.WHITE) -> Label:
	var label = Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	content.add_child(label)
	return label

func add_button(message: String, callback: Callable) -> Button:
	var button = Button.new()
	button.text = message
	button.custom_minimum_size.y = 50
	button.add_theme_font_size_override("font_size", 22)
	content.add_child(button)
	button.pressed.connect(callback)
	return button

func clear_content() -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()

func show_results() -> void:
	add_label("RUN ENDED", 48, Color("#EF4444"))
	if EndlessStats.has_result:
		add_label("WAVES CLEARED: %d" % EndlessStats.waves_cleared, 36, Color.GOLD)
		add_label("PERSONAL BEST: %d" % EndlessStats.best_waves, 26, Color.GOLD)
		if EndlessStats.starting_wave != 1:
			add_label("TEST RUN - RECORD NOT UPDATED", 20, Color.GRAY)
		elif EndlessStats.new_record:
			var record_text: String = "NEW PERSONAL BEST!" if EndlessStats.record_saved else "NEW BEST - COULD NOT SAVE"
			add_label(record_text, 22, Color("#22C55E"))
		else:
			add_label("KEEP PUSHING YOUR LIMITS", 20, Color.GRAY)
		var grid = GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 8)
		content.add_child(grid)
		add_stat(grid, "WAVE REACHED", str(EndlessStats.wave_reached))
		add_stat(grid, "TIME SURVIVED", EndlessStats.get_time_text())
		add_stat(grid, "ENEMIES DEFEATED", str(EndlessStats.enemies_defeated))
		add_stat(grid, "BOSSES DEFEATED", str(EndlessStats.bosses_defeated))
		add_stat(grid, "PERFECT PARRIES", str(EndlessStats.perfect_parries))
		add_stat(grid, "HIGHEST COMBO", str(EndlessStats.highest_combo))
		add_stat(grid, "UPGRADES OBTAINED", str(EndlessStats.upgrades_obtained))
		add_stat(grid, "WEAPON LEVELS (MELEE / ARM)", "%d / %d" % [EndlessStats.melee_level, EndlessStats.arm_level])
	else:
		add_label("NO RUN DATA", 30)
		add_label("PERSONAL BEST: %d" % EndlessStats.best_waves, 24, Color.GOLD)
	add_button("CONTINUE", show_character).grab_focus()

func add_stat(grid: GridContainer, heading: String, value: String) -> void:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 67)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#242833")
	style.set_corner_radius_all(7)
	panel.add_theme_stylebox_override("panel", style)
	grid.add_child(panel)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)
	var name_label = Label.new()
	name_label.text = heading
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 16)
	column.add_child(name_label)
	var value_label = Label.new()
	value_label.text = value
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.add_theme_font_size_override("font_size", 28)
	value_label.add_theme_color_override("font_color", Color.GOLD)
	column.add_child(value_label)

func get_dialogue() -> String:
	if not EndlessStats.has_result:
		return "No results yet? Go give survival a try."
	var waves: int = EndlessStats.waves_cleared
	if waves < 10:
		return "Seriously? You're terrible. Try again. You can do better than that."
	if waves < 15:
		return "That's pretty bad. Try surviving a few more waves next time."
	if waves <= 20:
		return "Not terrible. You're getting better. Try getting past twenty."
	if waves < 50:
		return "Not bad! You're actually good at this. Now try beating your record."
	return "Okay... you're a monster. Let's see if you can beat that record."

func show_character() -> void:
	clear_content()
	add_label("ENDLESS MODE", 42, Color.GOLD)
	var figure = Control.new()
	figure.custom_minimum_size = Vector2(800, 235)
	content.add_child(figure)
	# Placeholder art, replace with the team's sprite later.
	add_piece(figure, Rect2(310, 211, 180, 10), Color("#242833"))
	add_piece(figure, Rect2(365, 30, 70, 65), Color("#60A5FA"))
	add_piece(figure, Rect2(375, 49, 50, 12), Color("#172554"))
	add_piece(figure, Rect2(359, 95, 82, 75), Color("#3B82F6"))
	add_piece(figure, Rect2(334, 100, 22, 60), Color("#3B82F6"))
	add_piece(figure, Rect2(444, 100, 25, 60), Color("#64748B"))
	add_piece(figure, Rect2(365, 170, 28, 42), Color("#2563EB"))
	add_piece(figure, Rect2(407, 170, 28, 42), Color("#2563EB"))
	var dialogue = add_label(get_dialogue(), 25)
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.custom_minimum_size = Vector2(800, 80)
	dialogue.visible_characters = 0
	var tween = create_tween()
	tween.tween_property(dialogue, "visible_characters", dialogue.text.length(), float(dialogue.text.length()) * 0.025)
	await tween.finished
	add_button("TRY AGAIN", change_scene.bind(ARENA_PATH)).grab_focus()
	add_button("MAIN MENU", change_scene.bind(MENU_PATH))

func add_piece(parent: Control, rect: Rect2, color: Color) -> void:
	var piece = ColorRect.new()
	piece.color = color
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(piece)
	piece.position = rect.position
	piece.size = rect.size

func change_scene(path: String) -> void:
	if transitioning:
		return
	if not ResourceLoader.exists(path):
		push_error("Scene not found: " + path)
		return
	transitioning = true
	var error = get_tree().change_scene_to_file(path)
	if error != OK:
		transitioning = false
		push_error("Could not change scene: " + path)
