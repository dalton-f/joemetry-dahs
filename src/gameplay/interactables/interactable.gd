class_name Interactable
extends Node2D

enum ActivationType {
	COLLISION,
	INPUT
}

@export var activation_type: ActivationType = ActivationType.COLLISION

@warning_ignore("unused_parameter")
func interact(player: Player) -> void:
	pass
