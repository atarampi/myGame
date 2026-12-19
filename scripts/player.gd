extends CharacterBody2D

## Movement speed in pixels per second.
## Using @export lets you adjust this value directly in the Godot Inspector!
@export var speed: float = 320.0

const SCREEN_MARGIN := 20.0


func _physics_process(_delta: float) -> void:
	# Input.get_vector reads all four actions and automatically normalizes
	# diagonal movement so you don't move faster diagonally.
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()

	# Keep the player inside the game window.
	var viewport_size := get_viewport_rect().size
	position.x = clampf(position.x, SCREEN_MARGIN, viewport_size.x - SCREEN_MARGIN)
	position.y = clampf(position.y, SCREEN_MARGIN, viewport_size.y - SCREEN_MARGIN)
