extends Node
## State — bazowa klasa dla maszyny stanów.
## Kazdy stan to Node, zeby mozna go bylo zobaczyc w drzewie sceny i edytowac w Inspectorze.
class_name State

signal finished(next_state: String, data: Dictionary)

## Wywoływane przy wejściu do stanu.
func enter(_previous: String, _data: Dictionary) -> void:
	pass

## Wywoływane przy wyjściu.
func exit() -> void:
	pass

func handle_input(_event: InputEvent) -> void:
	pass

func update(_delta: float) -> void:
	pass

func physics_update(_delta: float) -> void:
	pass
