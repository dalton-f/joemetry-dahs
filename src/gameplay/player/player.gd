class_name Player
extends CharacterBody2D

# Normal speed value comes from 96 * 10.386 where 96 is the standardised width of each tile in game
# and 10.386 represents how many tiles we expect the player to pass in a second
const SPEED: float = 997.056

# Gravity and jump velocity have a relationship defined by h = v^2 / 2g
# where h = 2.148 * 96 = 206.208 (just over 2 tiles in pixels) meaning it can be rearranged
# and solved for either velocity or gravity
const GRAVITY: float = 9000.0
const JUMP_VELOCITY: float = -1926.19	

# 360 degrees in radians
const ROTATION_SPEED: float = PI * 2.0
# 90 degrees in radians
const ROTATION_STEP: float = PI / 2.0
const ROTATION_SNAP_SPEED: float = 20.0

const RESPAWN_DELAY: float = 0.5

const BUFFER_TIME: float = 0.15

# Tracks gravity direction for upside gameplay and up vector handling
var gravity_direction: int = 1

var speed_multiplier: float = 1.0

# Tracks if the player is dead to prevent multiple deaths from one killable object
var is_dead: bool = false

var jump_buffered: bool = false
var buffer_timer: float = 0.0

# Tracks current nearby interactable to work with jump buffering system
var nearby_interactable: Interactable = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var surface_safe_hitbox: Area2D = $SurfaceSafeHitbox

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta: float) -> void:
	var grounded = is_on_floor() 
	
	# Standard jump (no buffering).
	if Input.is_action_just_pressed("jump") and grounded:
		if nearby_interactable:
			nearby_interactable.interact(self)
		else:
			handle_jump()

	# Buffer input only while airborne.
	if Input.is_action_just_pressed("jump") and not grounded:
		jump_buffered = true
		buffer_timer = BUFFER_TIME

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
		
		
	velocity.x = SPEED * speed_multiplier
	
	move_and_slide()

# Public function to allow interactables to force the player to jump with
# differing multipliers
func handle_jump(multiplier: float = 1.0) -> void:
	velocity.y = JUMP_VELOCITY * multiplier * gravity_direction

# Changes gravity direction.
# -1 = inverted gravity
#  1 = normal gravity
func set_gravity(direction: int = 0) -> void:
	# Determine gravity direction
	if direction == 0:
		gravity_direction *= -1
	else:
		gravity_direction = direction

	# Flip surface safe hitbox
	surface_safe_hitbox.global_rotation = PI if gravity_direction == -1 else 0.0

	# Update player up direction
	var opposite_gravity = gravity_direction * -1
	up_direction = Vector2(0, opposite_gravity)

	# Reset vertical velocity
	velocity.y = 0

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

	# Activate nearby activation type input interactable
	if nearby_interactable:
		nearby_interactable.interact(self)
		jump_buffered = false
		return

	# Decrease buffer timer
	buffer_timer -= delta

	if buffer_timer <= 0:
		jump_buffered = false

# Due to the layering and hitbox shapes, this just needs to handle death
# Surface safe killables like platforms that should be safe for the player to
# land on their surface (gravity dependant) but kill you otherwise
# ie. if you hit your head into them or crash into the side of them
func _on_surface_safe_hitbox_body_entered(_body: Node2D) -> void:
	_handle_death()
	
func _on_omnidirectional_detection_area_body_entered(body: Node2D) -> void:
	# Kill the player if the detected body isn't an interactable.
	# This handles killable objects that should kill the player no matter the direction
	# (like spikes)
	if body is not Interactable:
		_handle_death()
		return
	
	# Immediately activate any interactables triggered by collision.
	# eg. pads and portals
	if body.activation_type == Interactable.ActivationType.COLLISION:
		body.interact(self)
	
	# Store interactables that require player input for activation.
	# This allows them to be activated by the player's input at any point
	# while the player remains inside the detection area.
	if body.activation_type == Interactable.ActivationType.INPUT:
		nearby_interactable = body

func _on_omnidirectional_detection_area_body_exited(body: Node2D) -> void:
	if body == nearby_interactable:
		nearby_interactable = null
