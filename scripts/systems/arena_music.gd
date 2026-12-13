
extends AudioStreamPlayer

# MUSICA NORMAL
const NORMAL_MUSIC = preload("res://assets/music/arena_01.mp3")

# MUSICA DE JEFES
const BOSS_MUSIC = preload("res://assets/music/arena_02.mp3")

var boss_music_active: bool = false


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	bus = "Music"
	volume_db = -15.0

	finished.connect(repeat_music)

	play_normal_music()


func _process(_delta: float) -> void:

	var boss_alive: bool = false

	for boss in get_tree().get_nodes_in_group("boss"):

		if not is_instance_valid(boss):
			continue

		if boss.is_queued_for_deletion():
			continue

		if boss.is_dead:
			continue

		boss_alive = true
		break

	if boss_alive and not boss_music_active:

		play_boss_music()

	elif not boss_alive and boss_music_active:

		play_normal_music()


func play_normal_music() -> void:

	boss_music_active = false

	stop()

	stream = NORMAL_MUSIC

	play()


func play_boss_music() -> void:

	boss_music_active = true

	stop()

	stream = BOSS_MUSIC

	play()


func repeat_music() -> void:

	play()
