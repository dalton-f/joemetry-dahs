class_name Orb
extends Interactable

enum OrbType {
	PINK,
	YELLOW,
	RED,
	BLUE,
	BLACK,
	GREEN
}

@export var orb_type: OrbType = OrbType.PINK

func interact(player: CharacterBody2D) -> void:
	match orb_type:
		OrbType.PINK:
			player.handle_jump(0.75)

		OrbType.YELLOW:
			player.handle_jump(1.0)

		OrbType.RED:
			player.handle_jump(1.4)
		
		OrbType.BLUE:
			player.set_gravity(0)
		
		OrbType.BLACK:
			player.handle_jump(-1.4)
		
		OrbType.GREEN:
			player.set_gravity(0)
			player.handle_jump(1.15)
