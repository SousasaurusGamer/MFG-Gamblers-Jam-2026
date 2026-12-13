extends Control

@onready var boss_name: Label = $BossName
@onready var boss_phase: Label = $BossPhase
@onready var boss_health_bar: ProgressBar = $BossHealthBar
@onready var boss_health_label: Label = $BossHealthLabel

var health_ratio: float = 1.0

@export var segment_gap: float = 6.0

const SEGMENT_WEIGHTS = [0.30, 0.35, 0.35]

const SEGMENT_COLORS = [
	Color("#EAB308"),
	Color("#EA580C"),
	Color("#DC2626")
]


func _ready() -> void:

	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Ocultar barra original.
	# Usaremos su posicion y tamano.
	boss_health_bar.hide()

	# Ocultar HUD hasta que aparezca el jefe
	hide()


func _process(_delta: float) -> void:

	# Buscar al jefe
	var boss = get_tree().get_first_node_in_group("boss")

	if not is_instance_valid(boss):

		hide()
		return

	if boss.is_dead:

		hide()
		return

	show()

	# Calcular porcentaje de vida
	health_ratio = clampf(
		float(boss.health) / maxf(float(boss.max_health), 1.0),
		0.0,
		1.0
	)

	boss_name.text = "FINAL BOSS"

	boss_health_label.text = "%d / %d HP" % [
		boss.health,
		boss.max_health
	]

	# Mostrar fase actual
	match boss.phase:

		1:

			boss_phase.text = "PHASE 1 - NORMAL"

			boss_phase.modulate = Color("#EF4444")

		2:

			boss_phase.text = "PHASE 2 - ENRAGED"

			boss_phase.modulate = Color("#EA580C")

		3:

			boss_phase.text = "PHASE 3 - CRANKED TO 11"

			boss_phase.modulate = Color("#EAB308")

	queue_redraw()


# DIBUJAR BARRA SEGMENTADA
func _draw() -> void:

	if not is_instance_valid(boss_health_bar):
		return

	var bar_position: Vector2 = boss_health_bar.position
	var bar_size: Vector2 = boss_health_bar.size

	var usable_width: float = (
		bar_size.x - segment_gap * 2.0
	)

	var current_x: float = bar_position.x

	var accumulated: float = 0.0

	for i in range(3):

		var weight: float = SEGMENT_WEIGHTS[i]

		var segment_width: float = (
			usable_width * weight
		)

		# Cantidad de vida de este segmento
		var fill_ratio: float = clampf(
			(health_ratio - accumulated) / weight,
			0.0,
			1.0
		)

		# Borde oscuro
		draw_rect(
			Rect2(
				current_x,
				bar_position.y,
				segment_width,
				bar_size.y
			),
			Color("#111118")
		)

		# Fondo vacio
		draw_rect(
			Rect2(
				current_x + 3.0,
				bar_position.y + 3.0,
				segment_width - 6.0,
				bar_size.y - 6.0
			),
			Color("#343849")
		)

		# Vida restante
		var fill_width: float = (
			(segment_width - 6.0) * fill_ratio
		)

		if fill_width > 0.0:

			draw_rect(
				Rect2(
					current_x + 3.0,
					bar_position.y + 3.0,
					fill_width,
					bar_size.y - 6.0
				),
				SEGMENT_COLORS[i]
			)

			# Brillo superior
			draw_rect(
				Rect2(
					current_x + 3.0,
					bar_position.y + 3.0,
					fill_width,
					4.0
				),
				Color(1.0, 1.0, 1.0, 0.2)
			)

		current_x += segment_width + segment_gap

		accumulated += weight
