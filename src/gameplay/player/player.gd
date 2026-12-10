class_name Player
extends CharacterBody2D

## Enums

enum GameMode {
	CUBE,
	SHIP,
	BALL,
	UFO,
	WAVE,
	ROBOT,
	SPIDER
}

## Constants

# Normal speed value comes from 96 * 10.386 where 96 is the standardised width of each tile in game
# and 10.386 represents how many tiles we expect the player to pass in a second
const SPEED: float = 997.056

# Gravity and jump velocity have a relationship defined by h = v^2 / 2g
# where h = 2.148 * 96 = 206.208 (just over 2 tiles in pixels) meaning it can be rearranged
# and solved for either velocity or gravity
const GRAVITY: float = 9000.0
const JUMP_VELOCITY: float = -1926.19	

# Rotation values are defined in radians.
const ROTATION_SPEED: float = PI * 2.0
const ROTATION_STEP: float = PI / 2.0
const ROTATION_SNAP_SPEED: float = 20.0

const DEATH_FADE_DURATION: float = 0.25
const DEATH_RESPAWN_DELAY: float = 0.5

const BUFFER_TIME: float = 0.15

const GAMEMODE_SPRITES: Dictionary = {
	GameMode.CUBE: preload("res://assets/textures/individual/icon.png"),
	GameMode.BALL: preload("res://assets/textures/individual/ball.png"),
}

## Variables

# Determines the direction in which gravity is applied.
#  1 = normal gravity
# -1 = inverted gravity
var gravity_direction: int = 1

var speed_multiplier: float = 1.0

# Prevents repeated death handling while the death sequence is in progress.
var is_dead: bool = false

# Tracks buffered jump input and the remaining time before it expires.
var jump_buffered: bool = false
var buffer_timer: float = 0.0

# Stores the interactable currently within the player's detection area.
var nearby_interactable: Interactable = null

var current_gamemode: GameMode = GameMode.CUBE

## onready Variables

@onready var sprite: Sprite2D = $Sprite2D
@onready var surface_safe_hitbox: Area2D = $SurfaceSafeHitbox

## Built-in Virtual Methods

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta: float) -> void:
	match current_gamemode:
		GameMode.CUBE:
			_process_cube(delta)

	move_and_slide()

## Public Methods

# Applies a jump using an optional velocity multiplier.
# The gravity direction determines whether the jump travels upwards or downwards.
func handle_jump(multiplier: float = 1.0) -> void:
	velocity.y = JUMP_VELOCITY * multiplier * gravity_direction

# Changes the direction of gravity and updates the player's orientation accordingly.
# Pass 0 to toggle gravity, 1 for normal gravity or -1 for inverted gravity.
func set_gravity(direction: int = 0) -> void:
	# Determine gravity direction
	if direction == 0:
		gravity_direction *= -1
	else:
		gravity_direction = signi(direction)

	# Rotate the surface-safe hitbox to match the new gravity direction.
	surface_safe_hitbox.global_rotation = PI if gravity_direction == -1 else 0.0

	# Update the player's up direction to oppose gravity.
	var opposite_gravity = gravity_direction * -1
	up_direction = Vector2(0, opposite_gravity)

	# Prevent existing vertical momentum from carrying over after the gravity change.
	velocity.y = 0

func set_gamemode(mode: GameMode) -> void:
	if current_gamemode == mode:
		return

	current_gamemode = mode
	sprite.texture = GAMEMODE_SPRITES[mode]

## Private Methods	

func _process_cube(delta: float) -> void:
	var grounded: bool = is_on_floor()
	
	# Handle immediate jump input when grounded.
	if Input.is_action_pressed("jump") and grounded:
		# Prioritise nearby input interactables over a standard jump.
		if nearby_interactable:
			nearby_interactable.interact(self)
		else:
			handle_jump()

	# Buffer input only while airborne.
	if Input.is_action_just_pressed("jump") and not grounded:
		jump_buffered = true
		buffer_timer = BUFFER_TIME

	_handle_buffered_input(delta)
	
	# Apply gravity while airborne and rotate the sprite in the direction of gravity.
	if not grounded:
		velocity.y += (GRAVITY * gravity_direction) * delta
		
		sprite.rotation += (ROTATION_SPEED * gravity_direction) * delta
	else:
		# Smoothly align the sprite to the nearest 90-degree rotation when grounded.
		var target_rotation: float = round(sprite.rotation / ROTATION_STEP) * ROTATION_STEP
		sprite.rotation = lerp_angle(sprite.rotation, target_rotation, ROTATION_SNAP_SPEED * delta)
		
	# Maintain constant horizontal movement at the current speed multiplier.
	velocity.x = SPEED * speed_multiplier

# Handles the player's death sequence, including the fade-out and scene reload.
func _handle_death() -> void:
	if is_dead:
		return

	is_dead = true
	
	# Fade the sprite to fully transparent.
	var tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(sprite, "modulate:a", 0.0, DEATH_FADE_DURATION)

	var tree = get_tree()

	# Pause gameplay while allowing the death timer and fade tween to continue.
	if tree.current_scene:
		tree.paused = true

		await tree.create_timer(DEATH_RESPAWN_DELAY, true, false, true).timeout

		# Resume the scene tree before reloading the current scene.
		tree.paused = false
		tree.reload_current_scene()

# Processes buffered jump input while it remains valid.
func _handle_buffered_input(delta: float) -> void:
	if not jump_buffered:
		return
		
	# Decrease the remaining buffer duration.
	buffer_timer -= delta

	# Prioritise input interactables while one is within detection range.
	if nearby_interactable:
		nearby_interactable.interact(self)
		jump_buffered = false
		return

	# Discard the buffered input once its duration expires.
	if buffer_timer <= 0:
		jump_buffered = false

## Signal Callbacks

# Handles objects that are only safe to touch on the surface facing against gravity.
# Contact with their sides or the opposite surface results in player death.
func _on_surface_safe_hitbox_body_entered(_body: Node2D) -> void:
	_handle_death()
	
func _on_omnidirectional_detection_area_body_entered(body: Node2D) -> void:
	if is_dead:
		return
		
	# Any non-interactable body entering this area immediately kills the player.
	# This is intended for hazards that are dangerous regardless of contact direction.
	if body is not Interactable:
		_handle_death()
		return
	
	# Automatically activate interactables configured for collision-based activation.
	# eg. pads and portals
	if body.activation_type == Interactable.ActivationType.COLLISION:
		body.interact(self)
	
	# Track interactables configured for input-based activation so they can be
	# activated by the player's jump input while within detection range.
	if body.activation_type == Interactable.ActivationType.INPUT:
		nearby_interactable = body

func _on_omnidirectional_detection_area_body_exited(body: Node2D) -> void:
	# Clear the reference when the tracked interactable leaves detection range.
	if body == nearby_interactable:
		nearby_interactable = null
