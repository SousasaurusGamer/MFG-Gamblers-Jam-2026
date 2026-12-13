extends AnimatedSprite2D

# Este script pertenece a AnimatedSprite2D2, hijo directo de Player.
@onready var player = get_parent()
@onready var old_visual = player.get_node_or_null("Visual")

const REQUIRED_ANIMATIONS = [
	"idle", "walk", "jump", "shoot", "death",
	"attack_1", "attack_2", "attack_3",
	"attack_4", "attack_5", "attack_6"
]

var action_active: bool = false
var death_active: bool = false
var configured: bool = false
var base_position: Vector2


func _ready() -> void:
	base_position = position

	if sprite_frames == null:
		push_warning("Player animation: falta SpriteFrames.")
		hide()
		return

	# Configurar los loops sin cambiar el FPS elegido en el editor.
	for anim_name in REQUIRED_ANIMATIONS:
		if not has_frames(anim_name):
			push_warning("Player animation: faltan frames en " + anim_name)
			continue

		sprite_frames.set_animation_loop(
			anim_name,
			anim_name == "idle" or anim_name == "walk"
		)

	if not has_frames("idle"):
		hide()
		return

	configured = true
	if not animation_finished.is_connected(on_animation_finished):
		animation_finished.connect(on_animation_finished)

	show()
	play("idle", 1.0)


func has_frames(anim_name: String) -> bool:
	return (
		sprite_frames != null
		and sprite_frames.has_animation(anim_name)
		and sprite_frames.get_frame_count(anim_name) > 0
	)


func is_configured() -> bool:
	return configured


func _process(_delta: float) -> void:
	if not configured or death_active or player.is_dead:
		return

	# El salto del jugador ya calcula su propia altura.
	position = base_position + Vector2(0.0, -player.jump_height)
	update_visual_effects()

	# No interrumpir el ataque o disparo con idle, walk o jump.
	if action_active:
		return

	update_direction()

	if player.is_jumping:
		if has_frames("jump"):
			if animation != &"jump":
				play("jump", 1.0)
				set_frame_and_progress(0, 0.0)
			return

	if player.velocity.length() > 1.0:
		play_movement("walk")
	else:
		play_movement("idle")


func update_visual_effects() -> void:
	# Mantener el arte original; usar un tinte leve para los estados.
	var tint: Color = Color.WHITE

	if player.is_blocking:
		tint = Color.WHITE.lerp(Color("#22D3EE"), 0.25)
	elif player.is_cranked:
		tint = Color.WHITE.lerp(Color.GOLD, 0.25)

	# El ColorRect oculto sigue controlando el parpadeo original.
	if is_instance_valid(old_visual):
		tint.a = old_visual.self_modulate.a

	self_modulate = tint


func play_movement(anim_name: String) -> void:
	if not has_frames(anim_name):
		anim_name = "idle"

	if animation != StringName(anim_name) or not is_playing():
		play(anim_name, 1.0)


func update_direction() -> void:
	if player.velocity.x > 1.0:
		flip_h = false
	elif player.velocity.x < -1.0:
		flip_h = true


func face_mouse() -> void:
	var direction: Vector2 = (
		player.get_global_mouse_position() - player.global_position
	)

	if absf(direction.x) > 1.0:
		flip_h = direction.x < 0.0


func play_melee() -> void:
	if not configured or death_active:
		return

	var level: int = clampi(player.weapon_level, 1, 6)
	var anim_name: String = "attack_%d" % level
	var duration: float = player.attack_cooldown

	if player.is_cranked:
		duration *= player.cranked_cooldown_multiplier

	face_mouse()
	play_action(anim_name, duration)


func play_shoot() -> void:
	if not configured or death_active:
		return

	var duration: float = player.get_shot_cooldown()

	if player.is_cranked:
		duration *= player.cranked_cooldown_multiplier

	face_mouse()
	play_action("shoot", duration)


func play_action(anim_name: String, duration: float) -> void:
	if not has_frames(anim_name):
		return

	var fps: float = sprite_frames.get_animation_speed(anim_name)
	var normal_duration: float = 0.0

	# Incluir las duraciones individuales de los fotogramas.
	for i in range(sprite_frames.get_frame_count(anim_name)):
		normal_duration += sprite_frames.get_frame_duration(anim_name, i)

	normal_duration /= maxf(fps, 0.01)

	var playback_speed: float = (
		normal_duration / maxf(duration, 0.01)
	)

	action_active = true
	speed_scale = 1.0
	play(anim_name, maxf(playback_speed, 0.01))
	set_frame_and_progress(0, 0.0)


func play_death() -> void:
	if not configured or death_active:
		return

	death_active = true
	action_active = true
	self_modulate = Color.WHITE
	position = base_position

	# El jugador pausa la partida durante los 0.8 s de derrota.
	process_mode = Node.PROCESS_MODE_ALWAYS

	if has_frames("death"):
		play_action("death", 0.7)
	else:
		stop()


func on_animation_finished() -> void:
	if death_active:
		return

	action_active = false
