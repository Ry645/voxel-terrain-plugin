## tests how bind() works with signals

## VERDICT: the signal arguments go first, and the bind() arguments go after.
extends Control

func _ready() -> void:
	var button = $Button
	button.toggled.connect(_on_toggled.bind(button))

var create_error:bool = false
func _on_toggled(toggled_on, button):
	if create_error:
		assert(toggled_on is Button)
		assert(button is bool)
	else:
		assert(toggled_on is bool)
		assert(button is Button)
