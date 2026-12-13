extends Node

const SAVE_PATH = "user://endless_record.cfg"

var best_waves: int = 0
var active: bool = false
var has_result: bool = false
var new_record: bool = false
var record_saved: bool = true
var starting_wave: int = 1
var wave_reached: int = 1
var waves_cleared: int = 0
var enemies_defeated: int = 0
var bosses_defeated: int = 0
var perfect_parries: int = 0
var highest_combo: int = 0
var upgrades_obtained: int = 0
var elapsed_time: float = 0.0
var melee_level: int = 1
var arm_level: int = 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_waves = maxi(0, int(config.get_value("record", "best_waves", 0)))

func _process(delta: float) -> void:
	if active:
		elapsed_time += delta

func begin_run(first_wave: int) -> void:
	active = true
	has_result = false
	new_record = false
	record_saved = true
	starting_wave = first_wave
	wave_reached = first_wave
	waves_cleared = 0
	enemies_defeated = 0
	bosses_defeated = 0
	perfect_parries = 0
	highest_combo = 0
	upgrades_obtained = 0
	elapsed_time = 0.0
	melee_level = 1
	arm_level = 1

func cancel_run() -> void:
	active = false

func record_parry() -> void:
	if active:
		perfect_parries += 1

func record_combo(amount: int) -> void:
	if active:
		highest_combo = maxi(highest_combo, amount)

func record_upgrade() -> void:
	if active:
		upgrades_obtained += 1

func finish_run(manager, player) -> void:
	if not active:
		return
	active = false
	has_result = true
	wave_reached = manager.current_wave
	waves_cleared = maxi(manager.waves_cleared - starting_wave + 1, 0)
	bosses_defeated = manager.bosses_defeated
	var normals_alive: int = 0
	for enemy in manager.enemies.get_children():
		if not enemy.is_in_group("boss") and not enemy.is_queued_for_deletion():
			normals_alive += 1
	enemies_defeated = maxi(manager.total_normals_spawned - normals_alive, 0)
	melee_level = player.weapon_level
	arm_level = player.arm_level
	if starting_wave == 1 and waves_cleared > best_waves:
		best_waves = waves_cleared
		new_record = true
		var config = ConfigFile.new()
		config.set_value("record", "best_waves", best_waves)
		record_saved = config.save(SAVE_PATH) == OK
		if not record_saved:
			push_warning("Could not save Endless record")

func get_time_text() -> String:
	var seconds: int = int(elapsed_time)
	return "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
