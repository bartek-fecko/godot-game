extends State
## WolfState — baza dla wilka, trzyma referencję do Wolf
class_name WolfState

var wolf: Wolf

func _ready() -> void:
	var sm := get_parent()
	if sm:
		var p := sm.get_parent()
		if p is Wolf:
			wolf = p as Wolf
