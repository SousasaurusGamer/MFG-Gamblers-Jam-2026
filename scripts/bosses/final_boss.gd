extends CharacterBody2D

signal boss_defeated

# ESTADISTICAS
@export var max_health: int = 1500
@export var speed: float = 85.0
@export var attack_damage: int = 10
@export var melee_range: float = 100.0

# EMBESTIDA
@export var dash_speed: float = 650.0
@export var dash_duration: float = 0.45

# PROYECTILES
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 230.0

# ONDA EXPANSIVA
@export var shockwave_radius: float = 200.0

# ATAQUES ESPECIALES
@export var phase_2_assault_duration: float = 6.0
@export var phase_3_assault_duration: float = 8.0

# ESCOMBROS
@export var hazard_radius: float = 60.0
@export var arena_min: Vector2 = Vector2(120, 260)
@export var arena_max: Vector2 = Vector2(1160, 600)

var assault_timer: float = 0.0
var volley_timer: float = 0.0
var hazard_timer: float = 0.0
var hazard_warning_duration: float = 0.85

var hazard_positions: Array[Vector2] = []
var impact_positions: Array[Vector2] = []

var impact_timer: float = 0.0

# REFERENCIAS
@onready var visual: ColorRect = $Visual

# SISTEMA DE PARRY
@export var parries_required: int = 6
@export var parry_stun_duration: float = 1.5

var parry_hits: int = 0
var parry_stun_timer: float = 0.0

# ESTADOS DEL JEFE
enum State {
	CHASE,
	WINDUP,
	DASH,
	RECOVERY,
	ASSAULT,
	EXPOSED, # Reservado por compatibilidad; ya no se activa.
	DEAD
}
enum Attack {
	MELEE,
	DASH,
	PROJECTILES,
	SHOCKWAVE
}

var state: State = State.CHASE
var current_attack: Attack = Attack.MELEE

var health: int
var phase: int = 1
var is_dead: bool = false

var player: Node2D = null

var state_timer: float = 0.0
var attack_timer: float = 1.0

var dash_direction: Vector2 = Vector2.ZERO
var dash_hit: bool = false

var phase_color: Color = Color("#B91C1C")

var flash_timer: float = 0.0
var shockwave_timer: float = 0.0


func _ready() -> void:

	health = max_health

	visual.color = phase_color

	add_to_group("boss")

	print("JEFE FINAL ACTIVADO")


func _physics_process(delta: float) -> void:

	if is_dead:
		return

	update_visuals(delta)

	if update_parry_stun(delta):
		return

	# Buscar al jugador
	if not is_instance_valid(player):

		player = get_tree().get_first_node_in_group(
			"player"
		) as Node2D

	if not is_instance_valid(player):
		return

	state_timer = maxf(state_timer - delta, 0.0)

	attack_timer = maxf(attack_timer - delta, 0.0)

	match state:

		State.CHASE:
			chase_player()

		State.WINDUP:

			velocity = Vector2.ZERO

			if state_timer <= 0.0:
				execute_attack()

		State.DASH:
			update_dash()

		State.RECOVERY:

			velocity = Vector2.ZERO

			if state_timer <= 0.0:
				state = State.CHASE

		State.ASSAULT:
			update_phase_assault(delta)

		State.EXPOSED:
			# Compatibilidad: nunca permanecer en el estado antiguo.
			begin_recovery()

		State.DEAD:
			return

# PERSEGUIR AL JUGADOR
func chase_player() -> void:

	var distance: float = global_position.distance_to(
		player.global_position
	)

	var direction: Vector2 = global_position.direction_to(
		player.global_position
	)

	var attack_range: float = melee_range

	if phase >= 2:
		attack_range = 350.0

	if distance <= attack_range and attack_timer <= 0.0:

		choose_attack(distance)
		return

	if distance > melee_range:

		velocity = direction * speed

	else:

		velocity = Vector2.ZERO

	move_and_slide()


# ELEGIR ATAQUE
func choose_attack(distance: float) -> void:

	var possible_attacks: Array[Attack] = []

	if distance <= melee_range:
		possible_attacks.append(Attack.MELEE)

	if phase >= 2:

		possible_attacks.append(Attack.DASH)

		possible_attacks.append(Attack.PROJECTILES)

	if phase == 3 and distance <= shockwave_radius:

		possible_attacks.append(Attack.SHOCKWAVE)

	if possible_attacks.is_empty():
		return

	current_attack = possible_attacks.pick_random()

	begin_windup()


# PREPARACION DEL ATAQUE
func begin_windup() -> void:

	state = State.WINDUP

	velocity = Vector2.ZERO

	match current_attack:

		Attack.MELEE:
			state_timer = 0.5

		Attack.DASH:
			state_timer = 0.8

		Attack.PROJECTILES:
			state_timer = 0.6

		Attack.SHOCKWAVE:
			state_timer = 1.0

	dash_direction = global_position.direction_to(
		player.global_position
	)

	queue_redraw()

	print("JEFE PREPARANDO ATAQUE")


# EJECUTAR ATAQUE
func execute_attack() -> void:

	match current_attack:

		Attack.MELEE:
			melee_attack()

		Attack.DASH:
			start_dash()

		Attack.PROJECTILES:
			projectile_attack()

		Attack.SHOCKWAVE:
			shockwave_attack()

	queue_redraw()


# ATAQUE CUERPO A CUERPO
func melee_attack() -> void:

	var distance: float = global_position.distance_to(
		player.global_position
	)

	if distance <= melee_range:

		damage_player()

	print("JEFE: MELEE ATTACK")

	if parry_stun_timer > 0.0:
		return

	begin_phase_assault()


# INICIAR EMBESTIDA
func start_dash() -> void:

	state = State.DASH

	state_timer = dash_duration

	dash_hit = false

	print("JEFE: DASH ATTACK")


# MOVIMIENTO DE LA EMBESTIDA
func update_dash() -> void:

	velocity = dash_direction * dash_speed

	move_and_slide()

	var distance: float = global_position.distance_to(
		player.global_position
	)

	if distance <= 75.0 and not dash_hit:

		damage_player()

		dash_hit = true

	if state_timer <= 0.0 or is_on_wall():

		begin_recovery()


# ATAQUE CON PROYECTILES
func projectile_attack() -> void:

	var direction: Vector2 = global_position.direction_to(
		player.global_position
	)

	var projectile_count: int = 5

	if phase == 3:
		projectile_count = 9

	var spread: float = deg_to_rad(90.0)

	for i in range(projectile_count):

		var ratio: float = (
			float(i) / float(projectile_count - 1)
		)

		var angle: float = lerpf(
			-spread / 2.0,
			spread / 2.0,
			ratio
		)

		spawn_projectile(
			direction.rotated(angle)
		)

	print("JEFE: PROJECTILE BURST")

	begin_recovery()


# CREAR PROYECTIL
func spawn_projectile(direction: Vector2) -> void:

	if projectile_scene == null:
		push_error("Falta asignar Projectile Scene")
		return

	var container = get_tree().current_scene.get_node_or_null(
		"Projectiles"
	)

	if container == null:
		push_error("No existe Projectiles")
		return

	var projectile = projectile_scene.instantiate()

	projectile.setup(
		direction,
		attack_damage,
		projectile_speed,
		self
	)

	container.add_child(projectile)

	projectile.global_position = (
		global_position + direction * 45.0
	)


# ONDA EXPANSIVA
func shockwave_attack() -> void:

	var distance: float = global_position.distance_to(
		player.global_position
	)

	if distance <= shockwave_radius:

		damage_player()

	if parry_stun_timer > 0.0:
		return

	shockwave_timer = 0.3

	print("JEFE: SHOCKWAVE")

	begin_recovery()


# DANAR AL JUGADOR
func damage_player() -> void:

	if is_instance_valid(player):

		if player.has_method("take_damage"):

			player.take_damage(attack_damage, self)

# RECUPERACION
func begin_recovery() -> void:

	state = State.RECOVERY

	velocity = Vector2.ZERO

	match phase:

		1:
			state_timer = 1.2

		2:
			state_timer = 0.9

		3:
			state_timer = 0.6

	attack_timer = state_timer + 0.3

	queue_redraw()


# RECIBIR DANO

func can_receive_damage() -> bool:

	return not is_dead


func take_damage(amount: int, _is_melee: bool = false) -> void:
	if amount <= 0 or not can_receive_damage():
		return

	health = maxi(health - amount, 0)
	flash_timer = 0.1
	queue_redraw()
	print("VIDA DEL JEFE: ", health)

	if health <= 0:
		die()
		return

	update_phase()


# CAMBIAR DE FASE
func update_phase() -> void:

	var health_percentage: float = (
		float(health) / float(max_health)
	)

	var new_phase: int = 1

	if health_percentage <= 0.30:

		new_phase = 3

	elif health_percentage <= 0.65:

		new_phase = 2

	if new_phase == phase:
		return

	phase = new_phase

	match phase:

		2:

			speed = 115.0

			phase_color = Color("#EA580C")

			print("FASE 2: ENRAGED")

		3:

			speed = 150.0

			phase_color = Color("#EAB308")

			print("FASE 3: CRANKED TO 11")

	if state == State.ASSAULT:
		finish_phase_assault()
	else:
		begin_recovery()


# EFECTOS VISUALES


func update_visuals(delta: float) -> void:

	flash_timer = maxf(
		flash_timer - delta, 0.0
	)

	shockwave_timer = maxf(
		shockwave_timer - delta, 0.0
	)

	impact_timer = maxf(
		impact_timer - delta, 0.0
	)

	if flash_timer > 0.0:

		visual.color = Color.WHITE

	elif parry_stun_timer > 0.0:

		visual.color = Color("#9CA3AF")

	elif state == State.ASSAULT:

		visual.color = phase_color.lightened(
			0.25 + absf(sin(assault_timer * 8.0)) * 0.35
		)

	elif state == State.WINDUP:

		visual.color = phase_color.lightened(0.45)

	else:

		visual.color = phase_color

	queue_redraw()


# ADVERTENCIAS DE LOS ATAQUES
func _draw() -> void:

	if is_dead:
		return

	draw_individual_health_bar()
	draw_parry_bar()
	draw_phase_hazards()

	if state == State.WINDUP:

		match current_attack:

			Attack.MELEE:

				draw_arc(
					Vector2.ZERO,
					melee_range,
					0.0,
					TAU,
					64,
					Color("#FF5555"),
					3.0,
					true
				)

			Attack.DASH:

				draw_line(
					Vector2.ZERO,
					dash_direction * dash_speed * dash_duration,
					Color("#FF8800"),
					8.0,
					true
				)

			Attack.PROJECTILES:

				draw_arc(
					Vector2.ZERO,
					80.0,
					0.0,
					TAU,
					48,
					Color("#FFAA00"),
					4.0,
					true
				)

			Attack.SHOCKWAVE:

				draw_circle(
					Vector2.ZERO,
					shockwave_radius,
					Color(1.0, 0.2, 0.1, 0.18)
				)

				draw_arc(
					Vector2.ZERO,
					shockwave_radius,
					0.0,
					TAU,
					96,
					Color("#FF3333"),
					4.0,
					true
				)

	if shockwave_timer > 0.0:

		var radius: float = lerpf(
			40.0,
			shockwave_radius,
			1.0 - shockwave_timer / 0.3
		)

		draw_arc(
			Vector2.ZERO,
			radius,
			0.0,
			TAU,
			96,
			Color.GOLD,
			8.0,
			true
		)


# MUERTE DEL JEFE
func die() -> void:

	is_dead = true

	state = State.DEAD

	velocity = Vector2.ZERO

	print("JEFE FINAL DERROTADO")

	boss_defeated.emit()

	queue_free()



func register_parry() -> void:
	if is_dead or parry_stun_timer > 0.0:
		return

	parry_hits = mini(parry_hits + 1, parries_required)
	print("BOSS PARRY: ", parry_hits, "/", parries_required)

	if parry_hits >= parries_required:
		parry_stun_timer = parry_stun_duration
		velocity = Vector2.ZERO
		shockwave_timer = 0.0

		if state == State.ASSAULT:
			finish_phase_assault()
			print("ASSAULT INTERRUPTED!")
		else:
			begin_recovery()

		print("BOSS STUNNED!")

	queue_redraw()


func update_parry_stun(delta: float) -> bool:

	if parry_stun_timer <= 0.0:
		return false

	parry_stun_timer = maxf(
		parry_stun_timer - delta,
		0.0
	)

	velocity = Vector2.ZERO

	if parry_stun_timer <= 0.0:

		parry_hits = 0

		begin_recovery()

		print("BOSS RECOVERED")

	queue_redraw()

	return true


func draw_parry_bar() -> void:

	if parry_hits <= 0:
		return

	var segment_width: float = 24.0
	var segment_height: float = 12.0
	var gap: float = 4.0

	var total_width: float = (
		parries_required * segment_width
		+ (parries_required - 1) * gap
	)

	var start_x: float = -total_width / 2.0

	var bar_y: float = visual.position.y - 20.0

	for i in range(parries_required):

		var x: float = (
			start_x + i * (segment_width + gap)
		)

		# Borde oscuro
		draw_rect(
			Rect2(
				x,
				bar_y,
				segment_width,
				segment_height
			),
			Color("#111118")
		)

		var segment_color: Color = Color("#343849")

		if i < parry_hits:

			segment_color = Color("#FACC15")

		# Interior del segmento
		draw_rect(
			Rect2(
				x + 2.0,
				bar_y + 2.0,
				segment_width - 4.0,
				segment_height - 4.0
			),
			segment_color
		)


# INICIAR ATAQUE ESPECIAL
func begin_phase_assault() -> void:

	state = State.ASSAULT

	velocity = Vector2.ZERO

	hazard_positions.clear()
	impact_positions.clear()

	shockwave_timer = 0.0
	impact_timer = 0.0

	# Cancelar aturdimiento anterior al cambiar de fase
	if parry_stun_timer > 0.0:
		parry_stun_timer = 0.0
		parry_hits = 0

	volley_timer = 0.5
	hazard_timer = 0.0

	if phase == 2:

		assault_timer = phase_2_assault_duration
		hazard_warning_duration = 1.6

	else:

		assault_timer = phase_3_assault_duration
		hazard_warning_duration = 1.2

	print("PHASE ASSAULT!")
	queue_redraw()


# ACTUALIZAR ATAQUE ESPECIAL
func update_phase_assault(delta: float) -> void:

	velocity = Vector2.ZERO

	assault_timer -= delta

	if assault_timer <= 0.0:

		finish_phase_assault()
		return

	# Ataques con proyectiles
	volley_timer -= delta

	if volley_timer <= 0.0:

		fire_special_volley()

		if phase == 2:
			volley_timer = 1.0
		else:
			volley_timer = 0.65

	# Ataques sobre el escenario
	hazard_timer -= delta

	if hazard_timer <= 0.0:

		if hazard_positions.is_empty():

			create_hazard_wave()

			hazard_timer = hazard_warning_duration

		else:

			execute_hazard_wave()

			hazard_timer = 0.25

	queue_redraw()

func fire_special_volley() -> void:

	var direction: Vector2 = global_position.direction_to(
		player.global_position
	)

	var count: int = 3
	var spread: float = deg_to_rad(30.0)

	if phase == 3:

		count = 5
		spread = deg_to_rad(50.0)

	for i in range(count):

		var ratio: float = (
			float(i) / float(count - 1)
		)

		var angle: float = lerpf(
			-spread / 2.0,
			spread / 2.0,
			ratio
		)

		spawn_projectile(
			direction.rotated(angle)
		)



# GENERAR POSICIONES DE IMPACTO
func create_hazard_wave() -> void:

	hazard_positions.clear()

	var count: int = 3

	if phase == 3:
		count = 5

	# Primer escombro apunta al jugador
	var target: Vector2 = player.global_position

	target.x = clampf(
		target.x, arena_min.x, arena_max.x
	)

	target.y = clampf(
		target.y, arena_min.y, arena_max.y
	)

	hazard_positions.append(target)

	# Resto de escombros aleatorios
	for i in range(count - 1):

		var random_position = Vector2(
			randf_range(arena_min.x, arena_max.x),
			randf_range(arena_min.y, arena_max.y)
		)

		hazard_positions.append(random_position)


# IMPACTO DE LOS ESCOMBROS
func execute_hazard_wave() -> void:

	impact_positions = hazard_positions.duplicate()

	impact_timer = 0.2

	var player_hit: bool = false

	for hazard_position in hazard_positions:

		var distance: float = (
			hazard_position.distance_to(
				player.global_position
			)
		)

		if distance <= hazard_radius:

			player_hit = true
			break

	hazard_positions.clear()

	# Solo causar dano una vez por tanda
	if player_hit:

		damage_player()

	print("DEBRIS IMPACT!")


func draw_phase_hazards() -> void:

	for hazard_position in hazard_positions:

		var center: Vector2 = to_local(
			hazard_position
		)

		# Zona de peligro
		draw_circle(
			center,
			hazard_radius,
			Color(1.0, 0.15, 0.1, 0.25)
		)

		draw_arc(
			center,
			hazard_radius,
			0.0,
			TAU,
			48,
			Color("#FF3333"),
			3.0,
			true
		)

		# Progreso de la caida
		var progress: float = 1.0 - clampf(
			hazard_timer / hazard_warning_duration,
			0.0,
			1.0
		)

		var height: float = lerpf(
			180.0,
			0.0,
			progress
		)

		var debris_position: Vector2 = (
			center + Vector2(-14, -height - 14)
		)

		# Escombro provisional
		draw_rect(
			Rect2(
				debris_position,
				Vector2(28, 28)
			),
			Color("#343849")
		)

		draw_rect(
			Rect2(
				debris_position,
				Vector2(28, 28)
			),
			Color("#9CA3AF"),
			false,
			3.0
		)

	# Efecto del impacto
	if impact_timer > 0.0:

		for impact_position in impact_positions:

			var center: Vector2 = to_local(
				impact_position
			)

			draw_circle(
				center,
				hazard_radius,
				Color(1.0, 0.6, 0.0, 0.35)
			)

			draw_arc(
				center,
				hazard_radius,
				0.0,
				TAU,
				48,
				Color.GOLD,
				6.0,
				true
			)


func finish_phase_assault() -> void:
	velocity = Vector2.ZERO
	assault_timer = 0.0
	volley_timer = 0.0
	hazard_timer = 0.0
	hazard_positions.clear()
	impact_positions.clear()
	impact_timer = 0.0
	shockwave_timer = 0.0

	# Eliminar solo los proyectiles de este jefe.
	var arena = get_tree().current_scene
	if is_instance_valid(arena):
		var container = arena.get_node_or_null("Projectiles")
		if container != null:
			for projectile in container.get_children():
				if "projectile_owner" in projectile:
					if projectile.get("projectile_owner") == self:
						projectile.queue_free()

	begin_recovery()
	queue_redraw()


# BARRA DE VIDA INDIVIDUAL (SOLO ENDLESS MODE)
func draw_individual_health_bar() -> void:
	var arena = get_tree().current_scene
	if arena == null:
		return

	var manager = arena.get_node_or_null("WaveManager")
	if manager == null or manager.get("max_waves") != 0:
		return

	var bar_width: float = 120.0
	var bar_height: float = 12.0
	var health_ratio: float = clampf(
		float(health) / maxf(float(max_health), 1.0), 0.0, 1.0
	)
	var bar_position = Vector2(-bar_width / 2.0, visual.position.y - 40.0)
	var bar_color: Color = Color("#EF4444")
	if health_ratio <= 0.30:
		bar_color = Color("#FACC15")
	elif health_ratio <= 0.65:
		bar_color = Color("#F97316")

	draw_rect(Rect2(bar_position, Vector2(bar_width, bar_height)), Color("#111118"))
	draw_rect(Rect2(bar_position + Vector2(2, 2), Vector2(bar_width - 4, bar_height - 4)), Color("#343849"))
	draw_rect(Rect2(bar_position + Vector2(2, 2), Vector2((bar_width - 4) * health_ratio, bar_height - 4)), bar_color)
