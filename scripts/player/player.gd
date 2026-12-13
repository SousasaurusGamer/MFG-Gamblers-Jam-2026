extends CharacterBody2D

# MODOS DE COMBATE
enum CombatMode {
	MELEE,
	RANGED
}

var combat_mode: CombatMode = CombatMode.MELEE


# EVOLUCION DE ARMAS CUERPO A CUERPO

const MAX_WEAPON_LEVEL: int = 6

const WEAPON_NAMES = [
	"PVC PIPE",
	"BROKEN BAT",
	"SPIKED BAT",
	"LONG AXE",
	"HEAVY HAMMER",
	"RUSTY MACHETE"
]

const WEAPON_DAMAGE_BONUSES = [
	0, 5, 8, 12, 15, 20
]

const WEAPON_RANGE_BONUSES = [
	0.0, 10.0, 10.0, 15.0, 15.0, 20.0
]

const WEAPON_COOLDOWN_FACTORS = [
	1.0, 0.95, 0.95, 1.15, 1.20, 0.85
]

const WEAPON_KNOCKBACK_MULTIPLIERS = [
	1.0, 1.1, 1.2, 1.4, 2.0, 1.6
]

# TIPOS DE PROYECTILES
@export_enum(
	"Rapid Fire",
	"Piercing Shot",
	"Spread Shot",
	"Explosive Shot"
)
var shot_type: int = 0


const SHOT_NAMES = [
	"RAPID FIRE",
	"PIERCING SHOT",
	"SPREAD SHOT",
	"EXPLOSIVE SHOT"
]


const SHOT_DAMAGE_MULTIPLIERS = [
	1.0,
	1.8,
	1.2,
	2.5
]


const SHOT_COOLDOWN_MULTIPLIERS = [
	1.0,
	2.0,
	2.5,
	4.0
]


const SHOT_AMMO_COSTS = [
	1,
	1,
	3,
	3
]


const SHOT_SPEED_MULTIPLIERS = [
	1.0,
	1.2,
	0.9,
	0.65
]

# ESTADISTICAS DEL BRAZO
@export var ranged_damage: int = 10
@export var ranged_cooldown: float = 0.20
@export var ranged_projectile_speed: float = 500.0

var arm_level: int = 1

@onready var shoot_point: Marker2D = $AttackArea/ShootPoint
# Configuracion general
@export var speed: float = 200.0
@export var attack_damage: int = 25
@export var attack_cooldown: float = 0.35
@export var max_health: int = 100

# Vida e inmunidad
@export var health_per_segment: int = 20
@export var invulnerability_duration: float = 1.5
@export var blink_speed: float = 3.0

# Configuracion del salto
@export var jump_force: float = 420.0
@export var jump_gravity: float = 1100.0

# Ataques aereos
@export var aerial_damage_multiplier: float = 1.4
@export var dodge_height: float = 25.0

# Configuracion de combos
@export var combo_timeout: float = 2.0
@export var combo_required: int = 11

# Configuracion de CRANKED
@export var cranked_duration: float = 8.0
@export var cranked_damage_multiplier: float = 1.5
@export var cranked_speed_multiplier: float = 1.25
@export var cranked_cooldown_multiplier: float = 0.6

@export var ranged_projectile_scene: PackedScene

# MUNICION
@export var max_ammo: int = 60
@export var ammo_per_wave: int = 20

var ammo: int = 0
# SISTEMA DE BLOQUEO
# Propiedad antigua conservada para compatibilidad con la escena.
# El bloqueo ahora absorbe todo el dano, independientemente de este valor.
@export var block_damage_multiplier: float = 0.0
@export var block_speed_multiplier: float = 0.55

var is_blocking: bool = false

# PERFECT PARRY
@export var parry_window: float = 0.20

var parry_timer: float = 0.0

# Referencias
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/CollisionShape2D
@onready var visual: ColorRect = $Visual

# Variables generales
var health: int
var attack_timer: float = 0.0
var is_dead: bool = false
var weapon_level: int = 1

# Inmunidad
var invulnerability_timer: float = 0.0

# Salto
var jump_height: float = 0.0
var jump_velocity: float = 0.0
var is_jumping: bool = false
var original_visual_position: Vector2

# Combos
var combo_count: int = 0
var combo_timer: float = 0.0

# CRANKED
var is_cranked: bool = false
var cranked_timer: float = 0.0
var normal_color: Color

# Graficos de bloques y armas sin sprites animados.
@export var weapon_visual_scale: float = 1.0
@export_range(0.5, 3.0, 0.1) var melee_visual_multiplier: float = 1.8
@export var weapon_hand_offset: Vector2 = Vector2(0.0, 0.0)
var weapon_effect: CombatGraphic
var aura_effect: CombatGraphic
var visual_attack_time: float = 0.0
var visual_attack_duration: float = 0.2


func _ready() -> void:

	health = max_health

	attack_shape.shape = attack_shape.shape.duplicate()

	original_visual_position = visual.position

	normal_color = visual.color
	ammo = max_ammo

	# Desactivar los sprites y el arma provisional si todavia existen.
	for path in ["AnimatedSprite2D2", "AnimatedSprite2D", "AttackArea/WeaponVisual"]:
		var old_graphic = get_node_or_null(path)
		if is_instance_valid(old_graphic):
			old_graphic.hide()
			old_graphic.process_mode = Node.PROCESS_MODE_DISABLED

	visual.show()
	create_combat_graphics()
	update_combat_visual()
	update_combat_graphics(0.0)


func _physics_process(delta: float) -> void:

	if is_dead:
		return

	# Actualizar sistemas
	update_invulnerability(delta)
	update_combo(delta)
	update_block(delta)

	# Cambiar modo de combate
	if Input.is_action_just_pressed("switch_weapon"):

		if not is_blocking:
			switch_combat_mode()

	# Movimiento 2.5D
	var direction: Vector2 = Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	var current_speed: float = speed

	# Bonificacion CRANKED
	if is_cranked:

		current_speed *= cranked_speed_multiplier

	# Reducir velocidad al bloquear
	if is_blocking:

		current_speed *= block_speed_multiplier

	velocity.x = direction.x * current_speed
	velocity.y = direction.y * current_speed * 0.65

	move_and_slide()

	# Actualizar salto
	update_jump(delta)

	# Orientar ataque hacia el raton
	var mouse_direction: Vector2 = (
		get_global_mouse_position() - global_position
	)

	if mouse_direction.length() > 0.1:

		attack_area.rotation = mouse_direction.angle()

	# Tiempo entre ataques
	attack_timer = maxf(
		attack_timer - delta,
		0.0
	)

	# No permitir ataques mientras bloqueamos
	if is_blocking:
		return

	
	# Atacar segun el modo equipado
	if Input.is_action_pressed("attack") and attack_timer <= 0.0:

		var current_cooldown: float

		if combat_mode == CombatMode.MELEE:

			attack()
			current_cooldown = attack_cooldown

		else:

			shoot()
			current_cooldown = get_shot_cooldown()

		if is_cranked:

			current_cooldown *= cranked_cooldown_multiplier

		attack_timer = current_cooldown




# SISTEMA DE SALTO
func update_jump(delta: float) -> void:

	if Input.is_action_just_pressed("jump") and not is_blocking:

		if not is_jumping:

			is_jumping = true
			jump_velocity = jump_force

	if is_jumping:

		jump_velocity -= jump_gravity * delta

		jump_height += jump_velocity * delta

		if jump_height <= 0.0:

			jump_height = 0.0
			jump_velocity = 0.0
			is_jumping = false

	visual.position.y = (
		original_visual_position.y - jump_height
	)


# SISTEMA DE ATAQUE
func attack() -> void:
	var query = PhysicsShapeQueryParameters2D.new()

	query.shape = attack_shape.shape
	query.transform = attack_shape.global_transform
	query.collision_mask = attack_area.collision_mask
	query.exclude = [get_rid()]
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var space = get_world_2d().direct_space_state
	var bodies = space.intersect_shape(query)

	var damage_multiplier: float = 1.0

	if is_jumping:
		damage_multiplier *= aerial_damage_multiplier

	if is_cranked:
		damage_multiplier *= cranked_damage_multiplier

	var final_damage: int = roundi(
		attack_damage * damage_multiplier
	)

	var hit_enemies: Array = []

	for result in bodies:

		var body = result["collider"]

		if not is_instance_valid(body):
			continue

		if body.is_queued_for_deletion():
			continue

		if body in hit_enemies:
			continue

		if not body.has_method("take_damage"):
			continue

		if body.has_method("can_receive_damage"):
			if not body.can_receive_damage():
				continue

		hit_enemies.append(body)

		if body.is_in_group("boss"):
			body.take_damage(final_damage, true)
		else:
			body.take_damage(final_damage)

			if not body.is_queued_for_deletion():
				if body.has_method("apply_melee_knockback"):
					body.apply_melee_knockback(
						WEAPON_KNOCKBACK_MULTIPLIERS[
							clampi(weapon_level - 1, 0, 5)
						]
					)

		add_combo()

	# Efecto visual de golpe, sin alterar el dano ni las colisiones.
	visual_attack_duration = attack_cooldown
	if is_cranked:
		visual_attack_duration *= cranked_cooldown_multiplier
	visual_attack_duration = clampf(visual_attack_duration, 0.05, 0.25)
	visual_attack_time = visual_attack_duration


# RECIBIR DANO
func take_damage(
	amount: int,
	attacker: Node2D = null
) -> void:

	if is_dead or amount <= 0:
		return

	# Inmunidad temporal
	if invulnerability_timer > 0.0:
		return

	# Esquivar saltando
	if jump_height >= dodge_height:

		print("ATAQUE ESQUIVADO")
		return

	# PERFECT PARRY
	if is_blocking and parry_timer > 0.0:

		if is_instance_valid(attacker):

			if attacker.has_method("register_parry"):

				parry_timer = 0.0

				attacker.register_parry()
				EndlessStats.record_parry()

				print("PERFECT PARRY!")

				return

	# Bloqueo normal: absorbe el 100% del dano.
	# No perder vida, combo ni activar inmunidad por un golpe bloqueado.
	if is_blocking:
		print("ATTACK BLOCKED - 0 DAMAGE")
		return

	# Dano normal sin bloqueo.
	var received_damage: int = health_per_segment

	health = maxi(
		health - received_damage,
		0
	)

	reset_combo()

	print("DANO RECIBIDO: ", received_damage)
	print("VIDA: ", health)

	if health <= 0:

		die()
		return

	invulnerability_timer = invulnerability_duration



# SISTEMA DE INMUNIDAD
func update_invulnerability(delta: float) -> void:

	if invulnerability_timer > 0.0:

		invulnerability_timer = maxf(
			invulnerability_timer - delta,
			0.0
		)

		if invulnerability_timer > 0.0:

			if sin(invulnerability_timer * blink_speed * TAU) > 0.0:

				visual.self_modulate.a = 0.25

			else:

				visual.self_modulate.a = 1.0

		else:

			visual.self_modulate.a = 1.0

	else:

		visual.self_modulate.a = 1.0


# SISTEMA DE COMBOS
func add_combo() -> void:

	combo_count += 1

	combo_timer = combo_timeout

	EndlessStats.record_combo(combo_count)

	print("COMBO X", combo_count)

	if combo_count >= combo_required and not is_cranked:

		activate_cranked()


func reset_combo() -> void:

	combo_count = 0
	combo_timer = 0.0


func update_combo(delta: float) -> void:

	if combo_timer > 0.0:

		combo_timer -= delta

		if combo_timer <= 0.0:

			reset_combo()

	if is_cranked:

		cranked_timer -= delta

		if cranked_timer <= 0.0:

			deactivate_cranked()


# MODO CRANKED
func activate_cranked() -> void:

	is_cranked = true

	cranked_timer = cranked_duration

	update_combat_visual()

	print("CRANKED TO 11 ACTIVADO")


func deactivate_cranked() -> void:

	is_cranked = false

	cranked_timer = 0.0
	
	update_combat_visual()

	reset_combo()

	print("MODO CRANKED TERMINADO")


# MEJORAR ARMA

func upgrade_weapon() -> void:

	# No superar el nivel maximo
	if weapon_level >= MAX_WEAPON_LEVEL:
		return

	weapon_level += 1

	var index: int = weapon_level - 1

	# Aumentar dano
	attack_damage += WEAPON_DAMAGE_BONUSES[index]

	# Modificar velocidad de ataque
	attack_cooldown = maxf(
		attack_cooldown * WEAPON_COOLDOWN_FACTORS[index],
		0.1
	)

	# Aumentar alcance
	var rectangle = attack_shape.shape as RectangleShape2D

	if rectangle != null:

		var extra_range: float = WEAPON_RANGE_BONUSES[index]

		rectangle.size.x += extra_range

		attack_shape.position.x += extra_range / 2.0

	print("WEAPON UPGRADED!")
	print("WEAPON: ", get_weapon_name())
	print("LEVEL: ", weapon_level)
	print("DAMAGE: ", attack_damage)


func get_weapon_name() -> String:

	return WEAPON_NAMES[
		clampi(weapon_level - 1, 0, 5)
	]


func recover_wave_resources() -> void:

	# Recuperar un segmento de vida
	health = mini(
		health + health_per_segment,
		max_health
	)

	# Recuperar municion
	restore_ammo(ammo_per_wave)


# MUERTE

func die() -> void:

	if is_dead:
		return

	is_dead = true
	velocity = Vector2.ZERO

	if is_instance_valid(weapon_effect):
		weapon_effect.hide()
	if is_instance_valid(aura_effect):
		aura_effect.hide()

	visual.self_modulate.a = 1.0

	var death_path: String = "res://scenes/menus/endless_death.tscn"

	var manager = get_tree().current_scene.get_node_or_null("WaveManager")

	if is_instance_valid(manager):
		if manager.max_waves == 0:
			EndlessStats.finish_run(manager, self)

	print("GAME OVER")

	get_tree().paused = true

	await get_tree().create_timer(
		0.8, true
	).timeout

	get_tree().paused = false

	get_tree().change_scene_to_file(death_path)


func switch_combat_mode() -> void:
	visual_attack_time = 0.0

	if combat_mode == CombatMode.MELEE:

		combat_mode = CombatMode.RANGED

		print("RANGED MODE")

	else:

		combat_mode = CombatMode.MELEE

		print("MELEE MODE")

	update_combat_visual()

func update_combat_visual() -> void:
	# El cuerpo conserva el color del modo de combate.
	# CRANKED y bloqueo se muestran mediante el aura, no mediante tintes.
	if combat_mode == CombatMode.MELEE:
		visual.color = normal_color
	else:
		visual.color = get_shot_color()


func shoot() -> void:

	shot_type = clampi(shot_type, 0, 3)

	var ammo_cost: int = SHOT_AMMO_COSTS[shot_type]

	if ammo < ammo_cost:

		print("NOT ENOUGH AMMO")
		return

	if ranged_projectile_scene == null:

		push_error("Falta asignar Ranged Projectile Scene")
		return

	var projectiles = get_tree().current_scene.get_node_or_null(
		"Projectiles"
	)

	if projectiles == null:
		return

	# Direccion hacia el mouse
	var direction: Vector2 = Vector2.RIGHT.rotated(
		attack_area.global_rotation
	)

	# Dano del proyectil
	var final_damage: float = (
		ranged_damage
		* SHOT_DAMAGE_MULTIPLIERS[shot_type]
	)

	# Multiplicador CRANKED
	if is_cranked:

		final_damage *= cranked_damage_multiplier

	# Velocidad del proyectil
	var final_speed: float = (
		ranged_projectile_speed
		* SHOT_SPEED_MULTIPLIERS[shot_type]
	)

	# PROYECTIL AMARILLO
	if shot_type == 2:

		for i in range(3):

			var angle: float = deg_to_rad(
				(i - 1) * 12.0
			)

			create_player_projectile(
				projectiles,
				direction.rotated(angle),
				roundi(final_damage),
				final_speed
			)

	# MORADO, AZUL Y NARANJA
	else:

		create_player_projectile(
			projectiles,
			direction,
			roundi(final_damage),
			final_speed
		)

	ammo -= ammo_cost



func update_block(delta: float) -> void:

	parry_timer = maxf(
		parry_timer - delta,
		0.0
	)

	var was_blocking: bool = is_blocking

	is_blocking = (
		Input.is_action_pressed("block")
		and not is_jumping
		and not is_dead
	)

	# Activar ventana de parry al pulsar
	if is_blocking and not was_blocking:

		if Input.is_action_just_pressed("block"):

			parry_timer = parry_window

			print("PARRY WINDOW ACTIVE")

	# Cancelar ventana al soltar
	if not is_blocking:

		parry_timer = 0.0

	if was_blocking != is_blocking:

		update_combat_visual()


func create_player_projectile(
	container: Node,
	direction: Vector2,
	damage: int,
	projectile_speed: float
) -> void:

	var projectile = ranged_projectile_scene.instantiate()

	projectile.setup(
		direction,
		damage,
		projectile_speed,
		self,
		shot_type
	)

	container.add_child(projectile)

	projectile.global_position = shoot_point.global_position

	projectile.global_rotation = direction.angle()


func get_shot_cooldown() -> float:

	return (
		ranged_cooldown
		* SHOT_COOLDOWN_MULTIPLIERS[
			clampi(shot_type, 0, 3)
		]
	)

func restore_ammo(amount: int) -> void:

	ammo = mini(
		ammo + amount,
		max_ammo
	)

func upgrade_arm() -> void:

	if arm_level >= 4:
		return

	arm_level += 1

	shot_type = arm_level - 1

	print("ARM UPGRADED!")
	print("ARM LEVEL: ", arm_level)
	print("PROJECTILE: ", SHOT_NAMES[shot_type])

	update_combat_visual()


func get_shot_name() -> String:

	return SHOT_NAMES[clampi(shot_type, 0, 3)]

func get_equipped_weapon_text() -> String:

	if combat_mode == CombatMode.MELEE:

		return "%s | LV. %d" % [
			get_weapon_name(),
			weapon_level
		]

	return "%s | LV. %d" % [
		get_shot_name(),
		arm_level
	]


func get_shot_color() -> Color:

	match shot_type:

		0:
			return Color("#A855F7")

		1:
			return Color("#3B82F6")

		2:
			return Color("#FACC15")

		3:
			return Color("#F97316")

	return Color.WHITE


func get_equipped_weapon_color() -> Color:

	if combat_mode == CombatMode.MELEE:
		return Color.WHITE

	return get_shot_color()


# GRAFICOS DEL JUGADOR DE BLOQUES
func create_combat_graphics() -> void:
	aura_effect = CombatGraphic.new()
	aura_effect.name = "BlockCrankedAura"
	aura_effect.is_aura = true
	add_child(aura_effect)
	move_child(aura_effect, visual.get_index())

	weapon_effect = CombatGraphic.new()
	weapon_effect.name = "BlockEquippedWeapon"
	add_child(weapon_effect)


func _process(delta: float) -> void:
	if is_dead:
		return
	update_combat_graphics(delta)


func update_combat_graphics(delta: float) -> void:
	if not is_instance_valid(weapon_effect) or not is_instance_valid(aura_effect):
		return

	visual_attack_time = maxf(visual_attack_time - delta, 0.0)
	var center: Vector2 = to_local((visual.get_global_transform() * (visual.size * 0.5)))
	var direction: Vector2 = get_local_mouse_position() - center
	if direction.length_squared() < 0.01:
		direction = Vector2.RIGHT
	else:
		direction = direction.normalized()

	var hand_distance: float = minf(visual.size.x, visual.size.y) * 0.5
	weapon_effect.position = center + direction * hand_distance + weapon_hand_offset
	weapon_effect.rotation = direction.angle()
	if visual_attack_time > 0.0 and combat_mode == CombatMode.MELEE:
		var progress: float = 1.0 - visual_attack_time / visual_attack_duration
		weapon_effect.rotation += lerpf(-0.85, 0.85, progress)
	# Aumentar solo las armas cuerpo a cuerpo, sin cambiar su alcance real.
	var display_scale: float = weapon_visual_scale
	if combat_mode == CombatMode.MELEE:
		display_scale *= melee_visual_multiplier
	weapon_effect.scale = Vector2.ONE * display_scale
	weapon_effect.facing = 1.0
	weapon_effect.weapon_level = clampi(weapon_level, 1, 6)
	weapon_effect.ranged_mode = combat_mode == CombatMode.RANGED
	weapon_effect.shot_color = get_shot_color()
	weapon_effect.self_modulate.a = visual.self_modulate.a
	weapon_effect.queue_redraw()

	aura_effect.position = center
	aura_effect.aura_radius = visual.size * 0.7 + Vector2(8.0, 8.0)
	# Dorado para CRANKED; cian para bloqueo cuando CRANKED no esta activo.
	aura_effect.visible = is_cranked or is_blocking
	aura_effect.aura_color = Color("#FACC15") if is_cranked else Color("#22D3EE")
	if aura_effect.visible:
		aura_effect.queue_redraw()


class CombatGraphic extends Node2D:
	var is_aura: bool = false
	var weapon_level: int = 1
	var ranged_mode: bool = false
	var facing: float = 1.0
	var shot_color: Color = Color.WHITE
	var aura_radius: Vector2 = Vector2(145.0, 165.0)
	var aura_color: Color = Color("#FACC15")

	const INK = Color("#211B20")
	const STEEL = Color("#A8ABB0")
	const WOOD = Color("#80543C")
	const GRIP = Color("#40363A")

	func _draw() -> void:
		if is_aura:
			draw_aura()
			return
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
		if ranged_mode:
			draw_arm()
			return

		match weapon_level:
			1:
				# Tubo gris metalico con borde y extremo hueco.
				rod(Vector2(-3, 0), Vector2(26, 0), 5.0, STEEL)
				draw_line(Vector2(2, -1), Vector2(24, -1), Color("#D7DBDD"), 0.8, true)
				draw_circle(Vector2(26, 0), 2.0, INK)
				draw_circle(Vector2(26, 0), 1.0, Color("#85898F"))
			2:
				# Bate roto con puntas irregulares.
				shape([Vector2(-4,-2), Vector2(9,-2), Vector2(24,-5), Vector2(29,-3), Vector2(24,0), Vector2(29,2), Vector2(23,5), Vector2(8,2), Vector2(-4,2)], WOOD)
				rod(Vector2(-4,0), Vector2(3,0), 3.0, GRIP)
			3:
				# Bate con clavos de metal.
				shape([Vector2(-4,-2), Vector2(7,-2), Vector2(13,-4), Vector2(29,-5), Vector2(31,0), Vector2(29,5), Vector2(13,4), Vector2(7,2), Vector2(-4,2)], WOOD)
				for i in range(3):
					var x: float = 15.0 + i * 6.0
					rod(Vector2(x, -4), Vector2(x+1, -8), 1.8, STEEL)
					rod(Vector2(x, 4), Vector2(x-1, 8), 1.8, STEEL)
				rod(Vector2(-4,0), Vector2(3,0), 3.0, GRIP)
			4:
				# Hacha larga.
				rod(Vector2(-5,0), Vector2(31,0), 3.5, WOOD)
				shape([Vector2(21,-3), Vector2(24,-9), Vector2(36,-10), Vector2(39,2), Vector2(34,7), Vector2(24,3)], STEEL)
				draw_line(Vector2(36,-9), Vector2(38,2), Color("#E4E3E0"), 1.2, true)
			5:
				# Martillo pesado de cabeza rectangular.
				rod(Vector2(-5,0), Vector2(30,0), 4.5, WOOD)
				shape([Vector2(24,-10), Vector2(36,-10), Vector2(39,-7), Vector2(39,7), Vector2(36,10), Vector2(24,10), Vector2(22,7), Vector2(22,-7)], Color("#68656B"))
				draw_line(Vector2(35,-8), Vector2(35,8), STEEL, 1.5, true)
			6:
				# Machete oxidado con filo curvo.
				rod(Vector2(-5,0), Vector2(6,0), 5.0, GRIP)
				shape([Vector2(5,-3), Vector2(25,-4), Vector2(36,-9), Vector2(34,1), Vector2(28,6), Vector2(8,4)], Color("#A17D71"))
				draw_line(Vector2(9,3), Vector2(28,5), STEEL, 1.0, true)
				draw_line(Vector2(28,5), Vector2(34,0), STEEL, 1.0, true)

	func rod(start: Vector2, end: Vector2, width: float, color: Color) -> void:
		draw_line(start, end, INK, width + 2.0, true)
		draw_line(start, end, color, width, true)

	func shape(points: Array, color: Color) -> void:
		var polygon := PackedVector2Array(points)
		draw_colored_polygon(polygon, color)
		for i in range(polygon.size()):
			draw_line(polygon[i], polygon[(i+1) % polygon.size()], INK, 1.4, true)

	func draw_arm() -> void:
		# Brazo de disparo: el color identifica el tipo de proyectil.
		shape([Vector2(-5,-5), Vector2(15,-5), Vector2(20,-3), Vector2(25,-3), Vector2(25,3), Vector2(15,3), Vector2(9,6), Vector2(-5,4)], Color("#66636B"))
		draw_line(Vector2(3,-2), Vector2(18,-2), shot_color, 2.5, true)
		draw_circle(Vector2(24,0), 2.2, shot_color)

	func draw_aura() -> void:
		var t: float = float(Time.get_ticks_msec()) * 0.001
		var pulse: float = 1.0 + sin(t * 5.5) * 0.055
		# Anillos elipticos del color del estado, sin tintar el cuerpo.
		for layer in range(5):
			var points := PackedVector2Array()
			var r: Vector2 = aura_radius * (pulse + float(layer) * 0.035)
			for i in range(65):
				var angle: float = TAU * float(i) / 64.0
				points.append(Vector2(cos(angle)*r.x, sin(angle)*r.y))
			var alpha: float = 0.30 - float(layer) * 0.05
			draw_polyline(points, Color(aura_color.r, aura_color.g, aura_color.b, alpha), 2.5, true)

		# Chispas que giran alrededor de Zach.
		for i in range(9):
			var angle: float = t * 1.7 + TAU * float(i) / 9.0
			var spark: Vector2 = Vector2(cos(angle)*aura_radius.x, sin(angle)*aura_radius.y) * pulse
			var radius: float = 1.5 + 0.7 * sin(t * 7.0 + float(i))
			draw_circle(spark, radius + 1.5, Color(aura_color.r, aura_color.g, aura_color.b, 0.23))
			draw_circle(spark, radius, Color(aura_color.r, aura_color.g, aura_color.b, 0.95))
