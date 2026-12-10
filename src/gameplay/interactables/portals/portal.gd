class_name Portal
extends Interactable

@export var change_speed: bool = false
@export var speed_multiplier: float = 1.0

@export var change_gravity: bool = false
@export var gravity_direction: int = 1

@export var change_gamemode: bool = false
@export var gamemode: Player.GameMode = Player.GameMode.CUBE

func interact(player: Player) -> void:
	if change_speed:
		player.speed_multiplier = speed_multiplier

	if change_gravity:
		player.set_gravity(gravity_direction)
		player.handle_jump(0.6)
	
	if change_gamemode:
		player.set_gamemode(gamemode)
