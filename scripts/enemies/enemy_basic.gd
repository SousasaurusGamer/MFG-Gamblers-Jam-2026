extends CharacterBody2D

@export var speed: float = 100.0
@export var attack_distance: float = 48.0
@export var max_health: int = 100
@export var attack_damage: int = 10
@export var attack_cooldown: float = 1.0

# DETECCION DEL JUGADOR
@export var detection_radius: float = 350.0
@export var detection_duration: float = 0.5

var player_detected: bool = false
var detection_timer: float = 0.0
var spawn_grace_timer: float = 0.6

# PREPARACION DEL ATAQUE
@export var attack_windup: float = 0.45

var is_preparing_attack: bool = false
var windup_timer: float = 0.0

# INDICADOR VISUAL
var warning_label: Label

# Configuracion del retroceso
@export var knockback_force: float = 180.0
@export var knockback_friction: float = 1500.0
@export var stun_duration: float = 0.15

# Configuracion del efecto de dano
@export var flash_duration: float = 0.1

@onready var visual: ColorRect = $Visual

# SISTEMA DE ATURDIMIENTO POR PARRY
@export var parries_required: int = 2
@export var parry_stun_duration: float = 3.0

var parry_hits: int = 0
var parry_stun_timer: float = 0.0

var parry_bar: HBoxContainer
var parry_segments: Array[ColorRect] = []

var original_color: Color
var flash_tween: Tween

var health: int
var player: Node2D = null
var attack_timer: float = 0.0
var is_dead: bool = false

var knockback_velocity: Vector2 = Vector2.ZERO
var stun_timer: float = 0.0


func _ready() -> void:
	health = max_health
	original_color = visual.color
	create_parry_bar()
	create_warning_label()


func _physics_process(delta: float) -> void:

	if is_dead:
		return

	# Aturdimiento por parry
	if update_parry_stun(delta):

		cancel_attack_warning()
		return

	# Tiempo entre ataques
	attack_timer = maxf(
		attack_timer - delta,
		0.0
	)

	# Aplicar retroceso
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
		return

	# Buscar al jugador
	if not is_instance_valid(player):

		player = get_tree().get_first_node_in_group(
			"player"
		) as Node2D

	# Comprobar que existe
	if not is_instance_valid(player):

		velocity = Vector2.ZERO
		cancel_attack_warning()
		return

	# Detectar al jugador
	if not update_detection(delta):
		return

	# Preparar y ejecutar ataques
	if update_attack_warning(delta):
		return

	# Calcular distancia
	var distance: float = global_position.distance_to(
		player.global_position
	)

	# Perseguir al jugador
	if distance > attack_distance:

		var direction: Vector2 = global_position.direction_to(
			player.global_position
		)

		velocity = direction * speed

	else:

		velocity = Vector2.ZERO

	move_and_slide()


# Ataque del enemigo
func attack() -> void:

	if is_instance_valid(player):
		if player.has_method("take_damage"):
			player.take_damage(attack_damage, self)


# Recibir dano

func take_damage(amount: int) -> void:

	if is_dead or amount <= 0:
		return

	# Detectar al jugador si nos golpea
	notice_player()

	# Interrumpir ataque preparado
	cancel_attack_warning()

	# Restar vida
	health = maxi(health - amount, 0)

	# Efecto visual
	hit_flash()

	print("Vida del enemigo: ", health)

	if health <= 0:

		die()
		return

	# No aplicar retroceso durante el stun por parry
	if parry_stun_timer > 0.0:
		return

	# Buscar al jugador
	if not is_instance_valid(player):

		player = get_tree().get_first_node_in_group(
			"player"
		) as Node2D

	# Aplicar retroceso
	if is_instance_valid(player):

		var push_direction: Vector2 = player.global_position.direction_to(
			global_position
		)

		knockback_velocity = push_direction * knockback_force

	# Aturdimiento temporal
	stun_timer = stun_duration


# Efecto visual al recibir dano
func hit_flash() -> void:

	if flash_tween != null:
		flash_tween.kill()

	visual.color = Color.WHITE

	flash_tween = create_tween()

	flash_tween.tween_property(
		visual,
		"color",
		original_color,
		flash_duration
	)


# Muerte del enemigo
func die() -> void:

	is_dead = true
	queue_free()


func register_parry() -> void:

	if is_dead or parry_stun_timer > 0.0:
		return

	parry_hits += 1

	print("PARRY: ", parry_hits, "/", parries_required)

	if parry_hits >= parries_required:

		parry_hits = parries_required

		parry_stun_timer = parry_stun_duration

		velocity = Vector2.ZERO
		knockback_velocity = Vector2.ZERO
		stun_timer = 0.0

		print("ENEMY STUNNED!")

	update_parry_bar()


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

		update_parry_bar()

		print("ENEMY RECOVERED")

	return true


func create_parry_bar() -> void:

	parry_bar = HBoxContainer.new()

	parry_bar.name = "ParryBar"

	parry_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	parry_bar.add_theme_constant_override(
		"separation",
		4
	)

	parry_bar.z_index = 1

	add_child(parry_bar)

	var segment_width: float = 28.0

	var total_width: float = (
		parries_required * segment_width
		+ (parries_required - 1) * 4.0
	)

	parry_bar.position = Vector2(
		-total_width / 2.0,
		$Visual.position.y - 18.0
	)

	for i in range(parries_required):

		var segment = ColorRect.new()

		segment.custom_minimum_size = Vector2(
			segment_width,
			9
		)

		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE

		segment.color = Color("#343849")

		parry_bar.add_child(segment)

		parry_segments.append(segment)

	parry_bar.hide()


func update_parry_bar() -> void:

	if not is_instance_valid(parry_bar):
		return

	parry_bar.visible = parry_hits > 0

	for i in range(parry_segments.size()):

		if i < parry_hits:

			parry_segments[i].color = Color("#FACC15")

		else:

			parry_segments[i].color = Color("#343849")


func create_warning_label() -> void:

	warning_label = Label.new()

	warning_label.name = "WarningLabel"

	warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	warning_label.add_theme_font_size_override(
		"font_size", 30
	)

	warning_label.add_theme_color_override(
		"font_outline_color", Color.BLACK
	)

	warning_label.add_theme_constant_override(
		"outline_size", 5
	)

	warning_label.z_index = 2

	add_child(warning_label)

	warning_label.size = Vector2(60, 40)

	warning_label.position = Vector2(
		-30,
		$Visual.position.y - 60
	)

	set_enemy_warning("?", Color("#AAAAAA"))


func set_enemy_warning(
	message: String,
	color: Color
) -> void:

	if not is_instance_valid(warning_label):
		return

	warning_label.text = message

	warning_label.add_theme_color_override(
		"font_color", color
	)

	warning_label.visible = not message.is_empty()


func notice_player() -> void:

	if player_detected or is_dead:
		return

	player_detected = true

	spawn_grace_timer = 0.0

	detection_timer = detection_duration

	velocity = Vector2.ZERO

	set_enemy_warning("!", Color("#FACC15"))

	print("PLAYER DETECTED!")


func update_detection(delta: float) -> bool:

	if spawn_grace_timer > 0.0:

		spawn_grace_timer -= delta

		velocity = Vector2.ZERO

		return false

	if not player_detected:

		var distance: float = global_position.distance_to(
			player.global_position
		)

		if distance <= detection_radius:

			notice_player()

		else:

			velocity = Vector2.ZERO

		return false

	if detection_timer > 0.0:

		detection_timer = maxf(
			detection_timer - delta,
			0.0
		)

		velocity = Vector2.ZERO

		if detection_timer <= 0.0:

			set_enemy_warning("", Color.WHITE)

		return false

	return true


func update_attack_warning(delta: float) -> bool:

	var distance: float = global_position.distance_to(
		player.global_position
	)

	# Si esta preparando un ataque
	if is_preparing_attack:

		velocity = Vector2.ZERO

		windup_timer = maxf(
			windup_timer - delta,
			0.0
		)

		if windup_timer <= 0.15:

			set_enemy_warning("!", Color.WHITE)

			is_preparing_attack = false

			set_enemy_warning("", Color.WHITE)

			attack_timer = attack_cooldown

			# Comprobar si el jugador sigue al alcance
			if distance <= attack_distance:

				attack()

		return true

	# Preparar un nuevo ataque
	if distance <= attack_distance:

		if attack_timer <= 0.0:

			is_preparing_attack = true

			windup_timer = attack_windup

			velocity = Vector2.ZERO

			set_enemy_warning("!", Color("#FF3333"))

			print("ENEMY PREPARING ATTACK")

			return true

	return false


func cancel_attack_warning() -> void:

	if not is_preparing_attack:
		return

	is_preparing_attack = false

	windup_timer = 0.0

	set_enemy_warning("", Color.WHITE)

func apply_melee_knockback(multiplier: float) -> void:

	if is_dead or parry_stun_timer > 0.0:
		return

	knockback_velocity *= multiplier