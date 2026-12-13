extends Node

# ESCENAS DE ENEMIGOS
@export var enemy_scene: PackedScene
@export var fast_enemy_scene: PackedScene
@export var tank_enemy_scene: PackedScene
@export var ranged_enemy_scene: PackedScene

# ESCENA DEL JEFE
@export var boss_scene: PackedScene

# SEPARACION DE ENEMIGOS AL APARECER
@export var minimum_spawn_separation: float = 120.0
@export var minimum_player_separation: float = 150.0

# CONFIGURACION
@export var max_waves: int = 5
@export var time_between_waves: float = 3.0
@export var spawn_interval: float = 0.5
@export var time_before_boss: float = 3.0

# MODO DE PRUEBA
@export var test_boss_mode: bool = false

# REFERENCIAS
@onready var spawn_points: Node2D = $"../SpawnPoints"
@onready var enemies: Node2D = $"../Character/Enemies"
@onready var upgrade_menu = $"../UpgradeMenu"
@onready var reward_chest = $"../Character/RewardChest"
@onready var projectiles: Node2D = $"../Projectiles"
@onready var weapon_upgrade_menu = $"../WeaponUpgradeMenu"

enum WaveState {
	SPAWNING,
	FIGHTING,
	UPGRADING,
	BREAK,
	BOSS_PENDING,
	BOSS_FIGHT,
	FINISHED,
	WEAPON_UPGRADING
}

var state: WaveState = WaveState.FINISHED

var current_wave: int = 0
var enemies_to_spawn: int = 0
var spawned_enemies: int = 0
var timer: float = 0.0

var spawn_queue: Array[PackedScene] = []

var boss: CharacterBody2D = null


# INICIAR SISTEMA

func _ready() -> void:

	if enemy_scene == null:
		push_error("Falta asignar Enemy Scene")
		return

	if fast_enemy_scene == null:
		push_error("Falta asignar Fast Enemy Scene")
		return

	if tank_enemy_scene == null:
		push_error("Falta asignar Tank Enemy Scene")
		return

	if ranged_enemy_scene == null:
		push_error("Falta asignar Ranged Enemy Scene")
		return

	if boss_scene == null:
		push_error("Falta asignar Boss Scene")
		return

	if spawn_points.get_child_count() == 0:
		push_error("No hay puntos de aparicion")
		return

	if not upgrade_menu.validate_upgrades():
		return

	# CONECTAR MENU DE ESTADISTICAS
	upgrade_menu.upgrade_selected.connect(
		apply_upgrade
	)

	# CONECTAR COFRE
	reward_chest.chest_opened.connect(
		open_upgrade_menu
	)

	# CONECTAR MENU DE ARMAS
	weapon_upgrade_menu.weapon_selected.connect(
		apply_weapon_upgrade
	)

	# MODO DE PRUEBA DEL JEFE
	if test_boss_mode:

		current_wave = max_waves

		prepare_boss()

	else:

		start_wave()



# ACTUALIZAR ESTADOS
func _physics_process(delta: float) -> void:

	match state:

		WaveState.SPAWNING:

			timer -= delta

			if timer <= 0.0:

				spawn_enemy()

				timer = spawn_interval

				if spawned_enemies >= enemies_to_spawn:

					state = WaveState.FIGHTING

		WaveState.FIGHTING:

			if enemies.get_child_count() == 0:

				complete_wave()

		WaveState.WEAPON_UPGRADING:
			return

		WaveState.UPGRADING:

			return

		WaveState.BREAK:

			timer -= delta

			if timer <= 0.0:

				start_wave()

		WaveState.BOSS_PENDING:

			timer -= delta

			if timer <= 0.0:

				spawn_boss()

		WaveState.BOSS_FIGHT:

			return

		WaveState.FINISHED:

			return


# INICIAR OLEADA
func start_wave() -> void:

	if current_wave >= max_waves:

		prepare_boss()
		return

	current_wave += 1

	spawned_enemies = 0

	prepare_wave()

	enemies_to_spawn = spawn_queue.size()

	timer = 0.0

	state = WaveState.SPAWNING

	print("--------------------------")
	print("OLEADA ", current_wave)
	print("Enemigos totales: ", enemies_to_spawn)


# PREPARAR ENEMIGOS
func prepare_wave() -> void:

	spawn_queue.clear()

	match current_wave:

		1:

			add_enemies(enemy_scene, 3)

		2:

			add_enemies(enemy_scene, 3)
			add_enemies(fast_enemy_scene, 2)

		3:

			add_enemies(enemy_scene, 4)
			add_enemies(fast_enemy_scene, 2)
			add_enemies(tank_enemy_scene, 1)

		4:

			add_enemies(enemy_scene, 4)
			add_enemies(fast_enemy_scene, 2)
			add_enemies(tank_enemy_scene, 2)
			add_enemies(ranged_enemy_scene, 1)

		5:

			add_enemies(enemy_scene, 4)
			add_enemies(fast_enemy_scene, 3)
			add_enemies(tank_enemy_scene, 2)
			add_enemies(ranged_enemy_scene, 2)

		_:

			add_enemies(enemy_scene, 5)
			add_enemies(fast_enemy_scene, 4)
			add_enemies(tank_enemy_scene, 3)
			add_enemies(ranged_enemy_scene, 2)

	spawn_queue.shuffle()


# ANADIR ENEMIGOS A LA COLA
func add_enemies(
	scene: PackedScene,
	amount: int
) -> void:

	for i in range(amount):

		spawn_queue.append(scene)


# GENERAR ENEMIGO
func spawn_enemy() -> void:

	if spawn_queue.is_empty():
		return

	var spawn_position = get_safe_spawn_position()

	if spawn_position == null:
		return

	var scene: PackedScene = spawn_queue.pop_front()

	var enemy = scene.instantiate()

	enemies.add_child(enemy)

	enemy.global_position = spawn_position

	spawned_enemies += 1


# COMPLETAR OLEADA

func complete_wave() -> void:

	clear_projectiles()

	print("WAVE COMPLETED!")

	var player = get_tree().get_first_node_in_group(
		"player"
	)

	if not is_instance_valid(player):
		return

	# Recuperar vida y municion
	player.recover_wave_resources()

	# Abrir menu de armas automaticamente
	state = WaveState.WEAPON_UPGRADING

	weapon_upgrade_menu.open_menu(player)



# ABRIR MENU DESDE EL COFRE
func open_upgrade_menu() -> void:

	if state != WaveState.UPGRADING:
		return

	print("ABRIENDO COFRE")

	if not upgrade_menu.validate_upgrades():

		reward_chest.spawn_chest()
		return

	upgrade_menu.open_menu()


# APLICAR UNA UNICA MEJORA
func apply_upgrade(
	upgrade: String,
	value: float
) -> void:

	if state != WaveState.UPGRADING:
		return

	var player = get_tree().get_first_node_in_group(
		"player"
	)

	if not is_instance_valid(player):
		return

	match upgrade:

		# AUMENTAR VIDA MAXIMA
		"health":

			var extra_health: int = (
				roundi(value)
				* player.health_per_segment
			)

			player.max_health += extra_health

			player.health = mini(
				player.health + extra_health,
				player.max_health
			)

			print("VIDA MAXIMA: ", player.max_health)


		# AUMENTAR DANO
		"damage":

			player.attack_damage += roundi(value)

			print("DANO: ", player.attack_damage)


		# AUMENTAR VELOCIDAD
		"speed":

			player.speed += value

			print("VELOCIDAD: ", player.speed)


		# AUMENTAR VELOCIDAD DE ATAQUE
		"attack_speed":

			var multiplier: float = (
				1.0 - value / 100.0
			)

			player.attack_cooldown = maxf(
				player.attack_cooldown * multiplier,
				0.1
			)

			print("COOLDOWN: ", player.attack_cooldown)


		# AUMENTAR ALCANCE
		"attack_range":

			var rectangle = (
				player.attack_shape.shape as RectangleShape2D
			)

			if rectangle != null:

				rectangle.size.x += value

				player.attack_shape.position.x += (
					value / 2.0
				)

			print("ALCANCE AUMENTADO: ", value)


		# AUMENTAR DURACION DE CRANKED
		"overdrive":

			player.cranked_duration += value

			print("CRANKED: ", player.cranked_duration)


		# MEJORA DESCONOCIDA
		_:

			push_error(
				"Mejora desconocida: " + upgrade
			)

			reward_chest.spawn_chest()

			get_tree().paused = false

			return

	# Continuar despues de elegir
	get_tree().paused = false

	# Si terminamos todas las oleadas
	if current_wave >= max_waves:

		prepare_boss()

	else:

		state = WaveState.BREAK

		timer = time_between_waves

		print("Preparando siguiente oleada...")


# PREPARAR JEFE FINAL
func prepare_boss() -> void:

	clear_projectiles()

	state = WaveState.BOSS_PENDING

	timer = time_before_boss

	print("TODAS LAS OLEADAS COMPLETADAS")
	print("PREPARANDO JEFE FINAL")


# GENERAR JEFE FINAL
func spawn_boss() -> void:

	if is_instance_valid(boss):
		return

	boss = boss_scene.instantiate() as CharacterBody2D

	boss.connect(
		"boss_defeated",
		on_boss_defeated
	)

	enemies.add_child(boss)

	boss.global_position = get_boss_spawn_position()

	state = WaveState.BOSS_FIGHT

	print("--------------------------")
	print("FINAL BOSS")
	print("--------------------------")


# BUSCAR PUNTO ALEJADO DEL JUGADOR
func get_boss_spawn_position() -> Vector2:

	var player = get_tree().get_first_node_in_group(
		"player"
	)

	var best_position: Vector2 = Vector2(640, 260)

	var best_distance: float = -1.0

	if not is_instance_valid(player):

		return best_position

	for point in spawn_points.get_children():

		if not point is Node2D:
			continue

		var distance: float = (
			point.global_position.distance_to(
				player.global_position
			)
		)

		if distance > best_distance:

			best_distance = distance

			best_position = point.global_position

	return best_position


# ELIMINAR PROYECTILES
func clear_projectiles() -> void:

	for projectile in projectiles.get_children():

		projectile.queue_free()


# JEFE DERROTADO

func on_boss_defeated() -> void:

	if state != WaveState.BOSS_FIGHT:
		return

	state = WaveState.FINISHED

	GameProgress.complete_main_mode()

	clear_projectiles()

	print("--------------------------")
	print("FINAL BOSS DEFEATED")
	print("VICTORY")
	print("--------------------------")

	# Detener combate
	get_tree().paused = true

	# Esperar antes de mostrar la victoria
	await get_tree().create_timer(
		1.5,
		true
	).timeout

	get_tree().paused = false

	get_tree().change_scene_to_file(
		"res://scenes/menus/victory_scene.tscn"
	)


# COMPROBAR POSICION SEGURA
func is_spawn_position_free(
	spawn_position: Vector2
) -> bool:

	# Comprobar enemigos existentes
	for enemy in enemies.get_children():

		if not enemy is Node2D:
			continue

		if enemy.is_queued_for_deletion():
			continue

		var distance: float = (
			spawn_position.distance_to(
				enemy.global_position
			)
		)

		if distance < minimum_spawn_separation:

			return false

	# Evitar aparecer encima del jugador
	var player = get_tree().get_first_node_in_group(
		"player"
	)

	if is_instance_valid(player):

		var distance: float = (
			spawn_position.distance_to(
				player.global_position
			)
		)

		if distance < minimum_player_separation:

			return false

	return true


# BUSCAR PUNTO DE APARICION LIBRE
func get_safe_spawn_position() -> Variant:

	var points = spawn_points.get_children()

	points.shuffle()

	for point in points:

		if not point is Node2D:
			continue

		if is_spawn_position_free(
			point.global_position
		):

			return point.global_position

	# Buscar otra posicion si todos estan ocupados
	for i in range(30):

		var random_position = Vector2(
			randf_range(140.0, 1140.0),
			randf_range(270.0, 590.0)
		)

		if is_spawn_position_free(random_position):

			return random_position

	return null


func apply_weapon_upgrade(upgrade: String) -> void:

	if state != WaveState.WEAPON_UPGRADING:
		return

	var player = get_tree().get_first_node_in_group(
		"player"
	)

	if not is_instance_valid(player):

		get_tree().paused = false
		return

	match upgrade:

		"melee_weapon":

			if player.weapon_level < 6:

				player.upgrade_weapon()

		"robotic_arm":

			if player.arm_level < 4:

				player.upgrade_arm()

		"skip":

			pass

		_:

			weapon_upgrade_menu.open_menu(player)
			return

	# Preparar cofre de estadisticas
	state = WaveState.UPGRADING

	reward_chest.spawn_chest()

	# Reanudar juego
	get_tree().paused = false

	print("STAT UPGRADE CHEST AVAILABLE")
