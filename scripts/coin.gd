extends Area2D

## Custom signal emitted when the player touches this coin.
## Signals let scenes communicate cleanly without being tightly coupled.
signal collected

@onready var visual: Polygon2D = $Visual
var _time: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	# Gentle pulse animation so the coin stands out.
	_time += delta
	var pulse := 1.0 + sin(_time * 5.0) * 0.1
	visual.scale = Vector2(pulse, pulse)


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		collected.emit()
		queue_free()
