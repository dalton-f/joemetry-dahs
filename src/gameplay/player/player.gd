class_name Player
extends CharacterBody2D

# Normal speed value comes from 96 * 10.386 where 96 is the standardised width of each tile in game
# and 10.386 represents how many tiles we expect the player to pass in a second
const SPEED = 997.056

# Gravity and jump velocity have a relationship defined by h = v^2 / 2g
# where h = 2.148 * 96 = 206.208 (just over 2 tiles in pixels) meaning it can be rearranged
# and solved for either velocity or gravity
const GRAVITY = 9000.0
const JUMP_VELOCITY = -1926.19

# 360 degrees in radians
const ROTATION_SPEED = PI * 2.0
# 90 degrees in radians
const ROTATION_STEP = PI / 2.0
const ROTATION_SNAP_SPEED: float = 20.0

const RESPAWN_DELAY: float = 0.5

var gravity_direction: int = 1

var is_dead: bool = false

var jump_buffered: bool = false
var buffer_time: float = 0.15
var buffer_timer: float = 0.0

var nearby_interactable: Interactable = null

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta: float) -> void:
	var grounded = is_on_floor() 
	
	# Standard jump (no buffering).
	if Input.is_action_just_pressed("jump") and grounded:
		handle_jump()

	# Buffer input only while airborne.
	if Input.is_action_just_pressed("jump") and not grounded:
		jump_buffered = true
		buffer_timer = buffer_time

	_handle_buffered_input(delta)
	
	# Add the gravity.
	if not grounded:
		velocity.y += (GRAVITY * gravity_direction) * delta
		
		# Rotate while airborne
		sprite.rotation += (ROTATION_SPEED * gravity_direction) * delta
	else:
		# Snap when landing
		var target_rotation = round(sprite.rotation / ROTATION_STEP) * ROTATION_STEP
		sprite.rotation = lerp_angle(sprite.rotation, target_rotation, ROTATION_SNAP_SPEED * delta)
		
	# Handle jump.
	if Input.is_action_pressed("jump") and grounded:
		handle_jump()
		
	velocity.x = SPEED
	
	move_and_slide()

func handle_jump(multiplier: float = 1.0) -> void:
	velocity.y = JUMP_VELOCITY * multiplier * gravity_direction

func _handle_death() -> void:
	if is_dead:
		return

	is_dead = true

	var tree = get_tree()

	if tree.current_scene:
		tree.paused = true

		await tree.create_timer(RESPAWN_DELAY, true, false, true).timeout

		tree.paused = false
		tree.reload_current_scene()

func _handle_buffered_input(delta: float) -> void:
	if not jump_buffered:
		return

	# Activate nearby INPUT interactables.
	if nearby_interactable:
		nearby_interactable.interact(self)
		jump_buffered = false
		return

	# Decrease buffer timer.
	buffer_timer -= delta

	if buffer_timer <= 0:
		jump_buffered = false

func _on_surface_safe_hitbox_body_entered(_body: Node2D) -> void:
	_handle_death()
	
func _on_omnidirectional_detection_area_body_entered(body: Node2D) -> void:
	if body is not Interactable:
		_handle_death()
		return
	
	if body.activation_type == Interactable.ActivationType.COLLISION:
		body.interact(self)
		
	if body.activation_type == Interactable.ActivationType.INPUT:
		nearby_interactable = body

func _on_omnidirectional_detection_area_body_exited(body: Node2D) -> void:
	if body == nearby_interactable:
		nearby_interactable = null
