
extends "res://scripts/enemies/enemy_basic.gd"

# CONFIGURACION DE ATAQUES A DISTANCIA
@export var minimum_distance: float = 180.0
@export var projectile_speed: float = 200.0
@export var projectile_scene: PackedScene

# LIMITES DE LA ARENA
@export var arena_min: Vector2 = Vector2(80, 220)
@export var arena_max: Vector2 = Vector2(1200, 640)

func _physics_process(delta: float) -> void:

	if is_dead:
		return

	# Mantener dentro de la arena
	keep_inside_arena()

	# ATURDIMIENTO POR PARRY
	if update_parry_stun(delta):

		cancel_attack_warning()
		return

	# Tiempo entre disparos
	attack_timer = maxf(
		attack_timer - delta,
		0.0
	)

	# APLICAR RETROCESO
	if stun_timer > 0.0 or knockback_velocity.length() > 1.0:

		cancel_attack_warning()

		stun_timer = maxf(
			stun_timer - delta,
			0.0
		)

		velocity = knockback_velocity

		knockback_velocity = knockback_velocity.move_toward(
			Vector2.ZERO,
			knockback_friction * delta
		)

		move_and_slide()

		keep_inside_arena()

		return

	# BUSCAR AL JUGADOR
	if not is_instance_valid(player):

		player = get_tree().get_first_node_in_group(
			"player"
		) as Node2D

	if not is_instance_valid(player):

		velocity = Vector2.ZERO

		cancel_attack_warning()

		return

	# DETECTAR AL JUGADOR
	if not update_detection(delta):
		return

	# PREPARAR Y EJECUTAR DISPARO
	if update_attack_warning(delta):
		return

	# Calcular distancia y direccion
	var distance: float = global_position.distance_to(
		player.global_position
	)

	var direction: Vector2 = global_position.direction_to(
		player.global_position
	)

	# Jugador demasiado lejos
	if distance > attack_distance:

		velocity = direction * speed

	# Jugador demasiado cerca
	elif distance < minimum_distance:

		velocity = -direction * speed

	# Distancia ideal
	else:

		velocity = Vector2.ZERO

	move_and_slide()
	
	global_position = global_position.clamp(
		arena_min,
		arena_max
	)

	# Evitar salir de la arena
	keep_inside_arena()


# ATAQUE A DISTANCIA
func attack() -> void:

	if not is_instance_valid(player):
		return

	if projectile_scene == null:

		push_error("Falta asignar Projectile Scene")
		return

	# Buscar contenedor de proyectiles
	var projectiles = get_tree().current_scene.get_node_or_null(
		"Projectiles"
	)

	if projectiles == null:

		push_error("No existe el nodo Projectiles")
		return

	# Direccion hacia el jugador
	var direction: Vector2 = global_position.direction_to(
		player.global_position
	)

	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT

	# Crear proyectil
	var projectile = projectile_scene.instantiate()

	projectile.setup(
		direction,
		attack_damage,
		projectile_speed,
		self
	)

	projectiles.add_child(projectile)

	projectile.global_position = (
		global_position + direction * 18.0
	)

	print("ENEMIGO A DISTANCIA DISPARANDO")


# MANTENER ENEMIGO DENTRO DE LA ARENA
func keep_inside_arena() -> void:

	global_position.x = clampf(
		global_position.x,
		arena_min.x,
		arena_max.x
	)

	global_position.y = clampf(
		global_position.y,
		arena_min.y,
		arena_max.y
	)
