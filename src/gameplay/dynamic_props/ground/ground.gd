class_name Ground
extends StaticBody2D

const GROUND_REPOSITION_MARGIN: float = 150.0

var camera: Camera2D
var viewport_width: float
var ground_width: float

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	# Get camera and ground dimensions.
	camera = get_viewport().get_camera_2d()
	viewport_width = get_viewport_rect().size.x
	ground_width = sprite.texture.get_width() * sprite.scale.x

func _process(_delta):
	if camera == null:
		return
	
	# Calculate the camera's left edge position and the ground's right edge position.
	var camera_left_edge = camera.global_position.x - (viewport_width / 2)
	var ground_right_edge = global_position.x + (ground_width / 2)

	# As the ground texture width is double the viewport width, we can move it forward
	# by the viewport width when it gets close to leaving the camera's view on the left edge
	# adjusted by small margin so you don't see a gap between the movements
	if camera_left_edge + GROUND_REPOSITION_MARGIN >= ground_right_edge:
		global_position.x += ground_width / 2
