
extends Area2D

enum ShotType {
	RAPID,
	PIERCING,
	SPREAD,
	EXPLOSIVE
}

@export var speed: float = 500.0
@export var damage: int = 10
@export var lifetime: float = 2.0
@export var explosion_radius: float = 110.0

@onready var visual: ColorRect = $Visual

var direction: Vector2 = Vector2.RIGHT
var shooter: Node2D = null
var has_hit: bool = false

var projectile_type: int = ShotType.RAPID

var hit_enemies: Array[int] = []
var exploding: bool = false

const SHOT_COLORS = [
	Color("#A855F7"),
	Color("#3B82F6"),
	Color("#FACC15"),
	Color("#F97316")
]


func _ready() -> void:

	if not body_entered.is_connected(_on_body_entered):

		body_entered.connect(_on_body_entered)

	visual.color = SHOT_COLORS[projectile_type]


# CONFIGURAR PROYECTIL
func setup(
	new_direction: Vector2,
	new_damage: int,
	new_speed: float,
	new_shooter: Node2D,
	new_type: int = 0
) -> void:

	direction = new_direction.normalized()

	damage = new_damage
	speed = new_speed
	shooter = new_shooter

	projectile_type = clampi(new_type, 0, 3)

	rotation = direction.angle()


# MOVIMIENTO
func _physics_process(delta: float) -> void:

	if has_hit:
		return

	global_position += direction * speed * delta

	lifetime -= delta

	if lifetime <= 0.0:

		queue_free()


# APLICAR DANO
func damage_enemy(body: Node2D) -> bool:

	if not is_instance_valid(body):
		return false

	if body.is_queued_for_deletion():
		return false

	if not body.has_method("take_damage"):
		return false

	var enemy_id: int = body.get_instance_id()

	# Evitar golpear dos veces al mismo enemigo
	if enemy_id in hit_enemies:
		return false

	# Respetar el escudo del jefe
	if body.has_method("can_receive_damage"):

		if not body.can_receive_damage():
			return false

	hit_enemies.append(enemy_id)

	body.take_damage(damage)

	# Aumentar combo
	if is_instance_valid(shooter):

		if shooter.has_method("add_combo"):

			shooter.add_combo()

	print("PROJECTILE DAMAGE: ", damage)

	return true


# DETECTAR IMPACTOS
func _on_body_entered(body: Node2D) -> void:

	if has_hit:
		return

	if body == shooter:
		return

	# Impacto contra paredes
	if body is StaticBody2D:

		if projectile_type == ShotType.EXPLOSIVE:

			explode()

		else:

			finish_projectile()

		return

	if not body.has_method("take_damage"):
		return

	# Evitar impactos repetidos
	if body.get_instance_id() in hit_enemies:
		return

	# PROYECTIL NARANJA
	if projectile_type == ShotType.EXPLOSIVE:

		damage_enemy(body)

		explode()

		return

	var damaged: bool = damage_enemy(body)

	# PROYECTIL AZUL
	if projectile_type == ShotType.PIERCING:

		if damaged:
			return

	# PROYECTILES MORADO Y AMARILLO
	finish_projectile()


# EXPLOSION
func explode() -> void:

	if has_hit:
		return

	has_hit = true

	var enemies = get_tree().current_scene.get_node_or_null(
		"Character/Enemies"
	)

	if enemies != null:

		for enemy in enemies.get_children():

			if not is_instance_valid(enemy):
				continue

			if not enemy is Node2D:
				continue

			var distance: float = global_position.distance_to(
				enemy.global_position
			)

			if distance <= explosion_radius:

				damage_enemy(enemy)

	# Mostrar efecto visual
	exploding = true

	visual.hide()

	queue_redraw()

	await get_tree().create_timer(0.18, false).timeout

	queue_free()


# DIBUJAR EXPLOSION
func _draw() -> void:

	if exploding:

		draw_circle(
			Vector2.ZERO,
			explosion_radius,
			Color(1.0, 0.4, 0.0, 0.35)
		)

		draw_arc(
			Vector2.ZERO,
			explosion_radius,
			0.0,
			TAU,
			48,
			Color("#F97316"),
			5.0,
			true
		)


func finish_projectile() -> void:

	has_hit = true

	queue_free()
