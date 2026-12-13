extends Node2D

@onready var player = get_parent().get_parent()

var current_level: int = 0
var swing_tween: Tween


func _process(_delta: float) -> void:

	# Ocultar arma en modo de disparo
	visible = player.combat_mode == 0

	# Cambiar apariencia al evolucionar
	if current_level != player.weapon_level:

		current_level = player.weapon_level

		queue_redraw()


func _draw() -> void:

	match current_level:

		1:
			draw_pvc_pipe()

		2:
			draw_bat(false)

		3:
			draw_bat(true)

		4:
			draw_axe()

		5:
			draw_hammer()

		6:
			draw_machete()


# NIVEL 1 - TUBO PVC
func draw_pvc_pipe() -> void:

	draw_rect(
		Rect2(0, -5, 48, 10),
		Color("#D1D5DB")
	)

	draw_rect(
		Rect2(0, -5, 12, 10),
		Color("#6B7280")
	)

	draw_line(
		Vector2(13, -3),
		Vector2(46, -3),
		Color.WHITE,
		2.0
	)


# NIVEL 2 Y 3 - BATES
func draw_bat(spiked: bool) -> void:

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0, -4),
			Vector2(20, -4),
			Vector2(58, -10),
			Vector2(65, -5),
			Vector2(60, 0),
			Vector2(65, 6),
			Vector2(55, 10),
			Vector2(20, 4),
			Vector2(0, 4)
		]),
		Color("#A16207")
	)

	draw_rect(
		Rect2(0, -5, 15, 10),
		Color("#374151")
	)

	# Clavos
	if spiked:

		for i in range(4):

			var x: float = 28.0 + i * 9.0

			draw_line(
				Vector2(x, -7),
				Vector2(x + 3, -17),
				Color("#D1D5DB"),
				3.0
			)

			draw_line(
				Vector2(x, 7),
				Vector2(x + 3, 17),
				Color("#D1D5DB"),
				3.0
			)


# NIVEL 4 - HACHA
func draw_axe() -> void:

	draw_rect(
		Rect2(0, -4, 80, 8),
		Color("#92400E")
	)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(60, -5),
			Vector2(65, -26),
			Vector2(85, -30),
			Vector2(96, -15),
			Vector2(96, 15),
			Vector2(85, 30),
			Vector2(65, 26),
			Vector2(60, 5)
		]),
		Color("#9CA3AF")
	)

	draw_line(
		Vector2(96, -15),
		Vector2(96, 15),
		Color("#E5E7EB"),
		4.0
	)


# NIVEL 5 - MARTILLO
func draw_hammer() -> void:

	draw_rect(
		Rect2(0, -5, 90, 10),
		Color("#92400E")
	)

	draw_rect(
		Rect2(70, -30, 35, 60),
		Color("#64748B")
	)

	draw_rect(
		Rect2(66, -30, 43, 10),
		Color("#9CA3AF")
	)

	draw_rect(
		Rect2(66, 20, 43, 10),
		Color("#9CA3AF")
	)


# NIVEL 6 - MACHETE
func draw_machete() -> void:

	draw_rect(
		Rect2(0, -5, 25, 10),
		Color("#422006")
	)

	draw_rect(
		Rect2(23, -15, 7, 30),
		Color("#6B7280")
	)

	draw_colored_polygon(
		PackedVector2Array([
			Vector2(30, -15),
			Vector2(110, -22),
			Vector2(125, -5),
			Vector2(110, 17),
			Vector2(30, 17)
		]),
		Color("#9CA3AF")
	)

	draw_line(
		Vector2(30, 15),
		Vector2(110, 15),
		Color("#E5E7EB"),
		4.0
	)

	# Oxido
	draw_rect(
		Rect2(45, -10, 16, 8),
		Color("#B45309")
	)

	draw_rect(
		Rect2(80, -5, 13, 10),
		Color("#92400E")
	)

func play_attack() -> void:

	if swing_tween != null:
		swing_tween.kill()

	rotation_degrees = -55.0

	swing_tween = create_tween()

	var duration: float = minf(
		0.18,
		player.attack_cooldown * 0.5
	)

	swing_tween.tween_property(
		self,
		"rotation_degrees",
		55.0,
		duration
	)

	swing_tween.tween_property(
		self,
		"rotation_degrees",
		0.0,
		duration * 0.5
	)