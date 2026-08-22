extends State
## PlayerState — baza dla wszystkich stanów gracza.
class_name PlayerState

var player: Player

func _ready() -> void:
	# Auto-bind: zakładamy Player jest 2 poziomy wyżej: StateMachine -> Player
	var sm := get_parent()
	if sm != null:
		var p := sm.get_parent()
		if p is Player:
			player = p as Player
