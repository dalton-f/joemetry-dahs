class_name Portal
extends Interactable

@export var change_speed: bool = false
@export var speed_multiplier: float = 1.0

@export var change_gravity: bool = false
@export var gravity_direction: int = 1

func interact(player: CharacterBody2D) -> void:
	if change_speed:
		player.speed_multiplier = speed_multiplier

	if change_gravity:
		if player.gravity_direction != gravity_direction:
			player.flip_gravity()
