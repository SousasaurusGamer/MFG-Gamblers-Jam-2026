
extends CanvasLayer

@onready var health_segments: HBoxContainer = $HealthSegments
@onready var health_label: Label = $HealthLabel
@onready var weapon_label: Label = $WeaponLabel

@onready var wave_label: Label = $WaveLabel
@onready var enemies_label: Label = $EnemiesLabel

@onready var combo_label: Label = $ComboLabel
@onready var cranked_bar: ProgressBar = $CrankedBar
@onready var cranked_label: Label = $CrankedLabel

@onready var player = get_node_or_null("../Character/Player")
@onready var wave_manager = get_node_or_null("../WaveManager")

@onready var ammo_label: Label = $AmmoLabel
@onready var record_label: Label = get_node_or_null("RecordLabel")

var segments: Array[Panel] = []

var full_style: StyleBoxFlat
var empty_style: StyleBoxFlat


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	cranked_bar.show_percentage = false

	full_style = create_segment_style(Color("#ef3333"))
	empty_style = create_segment_style(Color("#343849"))

	health_segments.add_theme_constant_override(
		"separation", 3
	)


func _process(_delta: float) -> void:

	if is_instance_valid(player):
		update_health()
		update_weapon()
		update_combo()
		update_ammo()
		update_record()

	if is_instance_valid(wave_manager):
		update_wave()
	


# Apariencia de los segmentos
func create_segment_style(segment_color: Color) -> StyleBoxFlat:

	var style = StyleBoxFlat.new()

	style.bg_color = segment_color
	style.border_color = Color("#111118")

	style.set_border_width_all(4)
	style.set_corner_radius_all(3)

	return style


# Crear segmentos automaticamente
func update_segment_count(total: int) -> void:

	while segments.size() < total:

		var segment = Panel.new()

		segment.custom_minimum_size = Vector2(20, 30)

		segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE

		segment.add_theme_stylebox_override(
			"panel", empty_style
		)

		health_segments.add_child(segment)

		segments.append(segment)

	while segments.size() > total:

		var segment: Panel = segments.pop_back()

		health_segments.remove_child(segment)
		segment.queue_free()


# Actualizar barra de vida
func update_health() -> void:

	var hp_per_segment: int = maxi(
		player.health_per_segment, 1
	)

	var total_segments: int = ceili(
		float(player.max_health) / hp_per_segment
	)

	var active_segments: int = ceili(
		float(player.health) / hp_per_segment
	)

	update_segment_count(total_segments)

	for i in range(segments.size()):

		var target_style: StyleBoxFlat = empty_style

		if i < active_segments:
			target_style = full_style

		if segments[i].get_theme_stylebox("panel") != target_style:

			segments[i].add_theme_stylebox_override(
				"panel", target_style
			)

	health_label.text = "HP: %d / %d" % [
		player.health,
		player.max_health
	]


# Actualizar arma
func update_weapon() -> void:

	weapon_label.text = player.get_equipped_weapon_text()

	weapon_label.add_theme_color_override(
		"font_color",
		player.get_equipped_weapon_color()
	)


# Actualizar oleadas
func update_wave() -> void:

	# MODO INFINITO
	if wave_manager.max_waves == 0:

		var current_wave: int = wave_manager.current_wave

		if current_wave > 0 and current_wave % 10 == 0:

			wave_label.text = "BOSS WAVE %d" % current_wave

			wave_label.modulate = Color("#EF4444")

		else:

			wave_label.text = "WAVE %d" % current_wave

			wave_label.modulate = Color.GOLD

		enemies_label.text = "ENEMIES LEFT: %d" % [
			wave_manager.get_enemies_left()
		]

	# MODO PRINCIPAL
	else:

		wave_label.text = "WAVE %d / %d" % [
			wave_manager.current_wave,
			wave_manager.max_waves
		]

		wave_label.modulate = Color.WHITE

		var pending: int = maxi(
			wave_manager.enemies_to_spawn -
			wave_manager.spawned_enemies,
			0
		)

		var alive: int = wave_manager.enemies.get_child_count()

		enemies_label.text = "ENEMIES LEFT: %d" % [
			alive + pending
		]



# Actualizar combo y CRANKED
func update_combo() -> void:

	combo_label.text = "COMBO X%d" % player.combo_count

	if player.is_cranked:

		combo_label.modulate = Color.GOLD

		cranked_bar.max_value = player.cranked_duration
		cranked_bar.value = player.cranked_timer

		cranked_label.text = "CRANKED: %.1f s" % [
			player.cranked_timer
		]

	else:

		combo_label.modulate = Color.WHITE

		cranked_bar.max_value = player.combo_required
		cranked_bar.value = player.combo_count

		cranked_label.text = "CRANKED: %d / %d" % [
			player.combo_count,
			player.combo_required
		]

func update_ammo() -> void:

	ammo_label.text = "AMMO: %d / %d" % [
		player.ammo,
		player.max_ammo
	]

	if player.ammo <= 0:

		ammo_label.text = "OUT OF AMMO"
		ammo_label.modulate = Color("#EF4444")

	elif player.ammo <= 10:

		ammo_label.modulate = Color("#EAB308")

	else:

		ammo_label.modulate = Color("#C084FC")
		
func update_record() -> void:

	if not is_instance_valid(record_label):
		return

	if not is_instance_valid(wave_manager):
		return

	if wave_manager.max_waves != 0:

		record_label.hide()
		return

	record_label.show()

	record_label.text = "BEST: %d WAVES" % [
		EndlessStats.best_waves
	]