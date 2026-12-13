extends Node2D

signal chest_opened

@export var interaction_distance: float = 65.0

@onready var interaction_label: Label = $InteractionLabel

var player: Node2D = null
var available: bool = false


func _ready() -> void:

	hide()
	interaction_label.hide()


func _physics_process(_delta: float) -> void:

	if not available:
		return

	# Buscar al jugador
	if not is_instance_valid(player):

		player = get_tree().get_first_node_in_group(
			"player"
		) as Node2D

	if not is_instance_valid(player):
		return

	# Calcular distancia al jugador
	var distance: float = global_position.distance_to(
		player.global_position
	)

	# Mostrar mensaje de interaccion
	interaction_label.visible = (
		distance <= interaction_distance
	)

	# Abrir cofre con E
	if distance <= interaction_distance:

		if Input.is_action_just_pressed("interact"):
			open_chest()


# MOSTRAR COFRE
func spawn_chest() -> void:

	available = true

	interaction_label.hide()

	show()

	print("COFRE DISPONIBLE")


# ABRIR COFRE
func open_chest() -> void:

	if not available:
		return

	available = false

	hide()

	print("COFRE ABIERTO")

	chest_opened.emit()
