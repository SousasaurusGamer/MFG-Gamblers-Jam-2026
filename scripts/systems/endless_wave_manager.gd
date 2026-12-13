extends Node

# Escenas: asignar en el Inspector de EndlessArena.
@export var enemy_scene: PackedScene
@export var fast_enemy_scene: PackedScene
@export var tank_enemy_scene: PackedScene
@export var ranged_enemy_scene: PackedScene
@export var boss_scene: PackedScene

@export var minimum_spawn_separation: float = 120.0
@export var minimum_player_separation: float = 150.0
@export var time_between_waves: float = 3.0
@export var spawn_interval: float = 0.5
@export_range(10, 60, 1) var max_active_enemies: int = 25
@export_range(1, 10000, 1) var starting_wave: int = 1
@export var arena_min: Vector2 = Vector2(120, 260)
@export var arena_max: Vector2 = Vector2(2440, 1320)

@onready var spawn_points: Node2D = $"../SpawnPoints"
@onready var enemies: Node2D = $"../Character/Enemies"
@onready var upgrade_menu = $"../UpgradeMenu"
@onready var reward_chest = $"../Character/RewardChest"
@onready var projectiles: Node2D = $"../Projectiles"
@onready var weapon_upgrade_menu = $"../WeaponUpgradeMenu"

# Conservar los valores de estados del gestor original para el HUD.
enum WaveState {
	SPAWNING, FIGHTING, UPGRADING, BREAK,
	BOSS_PENDING, BOSS_FIGHT, FINISHED, WEAPON_UPGRADING
}

var state: WaveState = WaveState.FINISHED
var current_wave: int = 0
var max_waves: int = 0 # 0 representa modo sin limite.
var enemies_to_spawn: int = 0
var spawned_enemies: int = 0
var timer: float = 0.0
var is_endless: bool = true
var is_boss_wave: bool = false
var normal_remaining: int = 0
var bosses_remaining: int = 0
var bosses_defeated: int = 0
var waves_cleared: int = 0
var total_normals_spawned: int = 0

# Compatibilidad con interfaces que consultan un solo jefe.
var boss: CharacterBody2D:
	get:
		for enemy in enemies.get_children():
			if enemy is CharacterBody2D and enemy.is_in_group("boss"):
				if not enemy.is_queued_for_deletion():
					return enemy
		return null


func _ready() -> void:
	for scene in [enemy_scene, fast_enemy_scene, tank_enemy_scene, ranged_enemy_scene, boss_scene]:
		if scene == null:
			push_error("ENDLESS: asigna las cinco escenas en el Inspector")
			return

	if not upgrade_menu.validate_upgrades():
		return

	upgrade_menu.upgrade_selected.connect(apply_upgrade)
	reward_chest.chest_opened.connect(open_upgrade_menu)
	weapon_upgrade_menu.weapon_selected.connect(apply_weapon_upgrade)

	EndlessStats.begin_run(starting_wave)
	current_wave = starting_wave - 1
	start_wave()


func _exit_tree() -> void:
	EndlessStats.cancel_run()


func _physics_process(delta: float) -> void:
	match state:
		WaveState.SPAWNING:
			timer -= delta
			if timer <= 0.0:
				if enemies.get_child_count() < max_active_enemies:
					spawn_enemy()
				timer = spawn_interval
				if spawned_enemies >= enemies_to_spawn:
					state = WaveState.BOSS_FIGHT if is_boss_wave else WaveState.FIGHTING

		WaveState.FIGHTING, WaveState.BOSS_FIGHT:
			if enemies.get_child_count() == 0:
				complete_wave()

		WaveState.BREAK:
			timer -= delta
			if timer <= 0.0:
				start_wave()

		_:
			return


func start_wave() -> void:
	current_wave += 1
	is_boss_wave = current_wave % 10 == 0
	spawned_enemies = 0

	if is_boss_wave:
		normal_remaining = 5
		bosses_remaining = mini(floori(current_wave / 10.0), 5)
	else:
		normal_remaining = 5 + (current_wave - 1) * 2
		bosses_remaining = 0

	enemies_to_spawn = normal_remaining + bosses_remaining
	timer = 0.0
	state = WaveState.SPAWNING
	print("ENDLESS WAVE ", current_wave, " | NORMAL: ", normal_remaining, " | BOSSES: ", bosses_remaining)


# Seleccionar tipos variados segun la ronda.
func choose_enemy_scene() -> PackedScene:
	var roll: float = randf()
	if current_wave >= 4 and roll < 0.20:
		return ranged_enemy_scene
	if current_wave >= 3 and roll < 0.40:
		return tank_enemy_scene
	if current_wave >= 2 and roll < 0.65:
		return fast_enemy_scene
	return enemy_scene


func spawn_enemy() -> void:
	if normal_remaining <= 0 and bosses_remaining <= 0:
		return

	var spawn_position = get_safe_spawn_position()
	if spawn_position == null:
		return

	# Los jefes se generan primero, sin esperar a derrotar los anteriores.
	var spawning_boss: bool = bosses_remaining > 0
	var scene: PackedScene = boss_scene if spawning_boss else choose_enemy_scene()
	var enemy = scene.instantiate()

	if spawning_boss:
		# Limites de los escombros propios de esta arena.
		enemy.arena_min = arena_min
		enemy.arena_max = arena_max
		enemy.boss_defeated.connect(on_boss_defeated)
	elif scene == ranged_enemy_scene:
		if "arena_min" in enemy and "arena_max" in enemy:
			enemy.arena_min = arena_min
			enemy.arena_max = arena_max
		else:
			push_warning("ENDLESS: faltan arena_min y arena_max en enemy_ranged.gd")

	# Posicionar antes de _ready para evitar apariciones en el origen.
	enemy.position = enemies.to_local(spawn_position)
	enemies.add_child(enemy)

	if spawning_boss:
		bosses_remaining -= 1
	else:
		normal_remaining -= 1
		total_normals_spawned += 1
		# En Endless todos los enemigos deben perseguir al jugador.
		if enemy.has_method("notice_player"):
			enemy.notice_player()

	spawned_enemies += 1


func on_boss_defeated() -> void:
	# No terminar la partida ni desbloquear el modo principal.
	bosses_defeated += 1
	print("ENDLESS BOSSES DEFEATED: ", bosses_defeated)


func get_enemies_left() -> int:
	var alive: int = 0
	for enemy in enemies.get_children():
		if not enemy.is_queued_for_deletion():
			alive += 1
	return normal_remaining + bosses_remaining + alive


func get_safe_spawn_position() -> Variant:
	var player = get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(player):
		return null

	# Preferir marcadores cercanos para que la arena grande no quede vacia.
	var points = spawn_points.get_children()
	points.shuffle()
	for point in points:
		if point is Node2D:
			var candidate: Vector2 = point.global_position
			if candidate.distance_to(player.global_position) <= 420.0:
				if is_spawn_position_free(candidate):
					return candidate

	# Generar alrededor del jugador sin superponer enemigos.
	for i in range(48):
		var direction: Vector2 = Vector2.RIGHT.rotated(randf() * TAU)
		var candidate: Vector2 = player.global_position + direction * randf_range(220.0, 420.0)
		candidate = candidate.clamp(arena_min, arena_max)
		if is_spawn_position_free(candidate):
			return candidate

	# Si hay demasiados enemigos cerca, buscar por toda la arena.
	for point in points:
		if point is Node2D and is_spawn_position_free(point.global_position):
			return point.global_position

	for i in range(30):
		var candidate = Vector2(randf_range(arena_min.x, arena_max.x), randf_range(arena_min.y, arena_max.y))
		if is_spawn_position_free(candidate):
			return candidate

	return null


func is_spawn_position_free(spawn_position: Vector2) -> bool:
	if spawn_position.x < arena_min.x or spawn_position.x > arena_max.x:
		return false
	if spawn_position.y < arena_min.y or spawn_position.y > arena_max.y:
		return false

	var player = get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player):
		if player.global_position.distance_to(spawn_position) < minimum_player_separation:
			return false

	for enemy in enemies.get_children():
		if enemy is Node2D and not enemy.is_queued_for_deletion():
			if enemy.global_position.distance_to(spawn_position) < minimum_spawn_separation:
				return false

	return true


func complete_wave() -> void:
	clear_projectiles()
	waves_cleared = current_wave
	print("ENDLESS WAVE COMPLETED: ", current_wave)

	var player = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player) or player.is_dead:
		state = WaveState.FINISHED
		return

	player.recover_wave_resources()
	state = WaveState.WEAPON_UPGRADING

	if player.weapon_level >= 6 and player.arm_level >= 4:
		apply_weapon_upgrade("skip")
	else:
		weapon_upgrade_menu.open_menu(player)


func apply_weapon_upgrade(upgrade: String) -> void:
	if state != WaveState.WEAPON_UPGRADING:
		return

	var player = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player):
		get_tree().paused = false
		return

	match upgrade:
		"melee_weapon":
			if player.weapon_level < 6:
				player.upgrade_weapon()
				EndlessStats.record_upgrade()
		"robotic_arm":
			if player.arm_level < 4:
				player.upgrade_arm()
				EndlessStats.record_upgrade()
		"skip":
			pass
		_:
			weapon_upgrade_menu.open_menu(player)
			return

	state = WaveState.UPGRADING
	spawn_reward_chest()
	get_tree().paused = false


func spawn_reward_chest() -> void:
	var player = get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(player):
		return

	reward_chest.spawn_chest()
	var chest_position: Vector2 = player.global_position + Vector2(90, 0)
	if chest_position.x > arena_max.x:
		chest_position = player.global_position - Vector2(90, 0)
	reward_chest.global_position = chest_position.clamp(arena_min, arena_max)


func open_upgrade_menu() -> void:
	if state != WaveState.UPGRADING:
		return
	if not upgrade_menu.validate_upgrades():
		spawn_reward_chest()
		return
	upgrade_menu.open_menu()


func apply_upgrade(upgrade: String, value: float) -> void:
	if state != WaveState.UPGRADING:
		return

	var player = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player):
		get_tree().paused = false
		return

	match upgrade:
		"health":
			var extra_health: int = roundi(value) * player.health_per_segment
			player.max_health += extra_health
			player.health = mini(player.health + extra_health, player.max_health)
		"damage":
			player.attack_damage += roundi(value)
		"speed":
			player.speed += value
		"attack_speed":
			player.attack_cooldown = maxf(player.attack_cooldown * (1.0 - value / 100.0), 0.1)
		"attack_range":
			var rectangle = player.attack_shape.shape as RectangleShape2D
			if rectangle != null:
				rectangle.size.x += value
				player.attack_shape.position.x += value / 2.0
		"overdrive":
			player.cranked_duration += value
		_:
			push_error("ENDLESS: mejora desconocida: " + upgrade)
			spawn_reward_chest()
			get_tree().paused = false
			return

	EndlessStats.record_upgrade()
	state = WaveState.BREAK
	timer = time_between_waves
	get_tree().paused = false


func clear_projectiles() -> void:
	for projectile in projectiles.get_children():
		projectile.queue_free()
