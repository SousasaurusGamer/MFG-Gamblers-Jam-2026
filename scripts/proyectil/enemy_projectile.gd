extends Area2D

@export var speed: float = 300.0
@export var damage: int = 10
@export var lifetime: float = 4.0

var direction: Vector2 = Vector2.RIGHT
var consumed: bool = false
var projectile_owner: Node2D = null

func _ready() -> void:

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:

	if consumed:
		return

	# Mover el proyectil
	global_position += direction * speed * delta

	# Tiempo de vida
	lifetime -= delta

	if lifetime <= 0.0:
		queue_free()


# Configurar direccion y estadisticas
func setup(
	new_direction: Vector2,
	new_damage: int,
	new_speed: float,
	new_owner: Node2D = null
) -> void:

	direction = new_direction.normalized()
	damage = new_damage
	speed = new_speed

	projectile_owner = new_owner

# Detectar colisiones
func _on_body_entered(body: Node2D) -> void:

	if consumed:
		return

	# Colision con el jugador
	if body.is_in_group("player"):

		if body.has_method("take_damage"):
			if is_instance_valid(projectile_owner):

				body.take_damage(damage, projectile_owner)

			else:

				body.take_damage(damage)

		consumed = true
		queue_free()

	# Colision con una pared
	elif body is StaticBody2D:

		consumed = true
		queue_free()
