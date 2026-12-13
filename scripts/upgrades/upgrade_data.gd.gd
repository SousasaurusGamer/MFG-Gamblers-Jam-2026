
extends Resource

class_name UpgradeData

@export var upgrade_id: String = ""
@export var upgrade_name: String = ""
@export var description: String = ""
@export var icon: Texture2D

@export_group("Rarity Values")

@export var common_value: float = 0.0
@export var rare_value: float = 0.0
@export var epic_value: float = 0.0
@export var legendary_value: float = 0.0


func get_value(rarity: int) -> float:

	match rarity:
		0:
			return common_value
		1:
			return rare_value
		2:
			return epic_value
		3:
			return legendary_value
		_:
			return common_value
