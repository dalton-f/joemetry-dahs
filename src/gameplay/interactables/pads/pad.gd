class_name Pad
extends Interactable

enum PadType {
	PINK,
	YELLOW,
	RED,
	BLUE
}

@export var pad_type: PadType = PadType.PINK

func interact(player: CharacterBody2D) -> void:
	match pad_type:
		PadType.YELLOW:
			player.handle_jump(1.5)
		
		PadType.PINK:
			player.handle_jump(0.8)
		
		PadType.RED:
			player.handle_jump(1.8)#
		
		PadType.BLUE:
			player.set_gravity(0)
