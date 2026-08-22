extends Node
## StateMachine — generyczna maszyna stanów oparta o dzieci typu State.
##
## Użycie:
##   StateMachine
##    ├─ Idle (State)
##    ├─ Walk (State)
##    └─ Attack (State)
## Pierwsze dziecko = stan początkowy. Przejście: state.finished.emit("Walk")
class_name StateMachine

@export var initial_state: NodePath
@export var enabled: bool = true

var _states: Dictionary = {}
var current_state: State = null
var current_name: String = ""

func _ready() -> void:
	for child in get_children():
		if child is State:
			_states[child.name.to_lower()] = child
			child.finished.connect(_on_state_finished)
		else:
			push_warning("[StateMachine] Child %s is not a State" % child.name)

	# Defer initial state, aby Parent (np. Player) zdazyl zbudowac sprite_frames itd.
	call_deferred("_enter_initial")


func _enter_initial() -> void:
	var start: State = null
	if not initial_state.is_empty():
		start = get_node_or_null(initial_state) as State
	if start == null and not _states.is_empty():
		start = _states.values()[0] as State
	if start != null:
		current_state = start
		current_name = start.name.to_lower()
		start.enter("", {})

func _unhandled_input(event: InputEvent) -> void:
	if not enabled or current_state == null:
		return
	current_state.handle_input(event)

func _process(delta: float) -> void:
	if not enabled or current_state == null:
		return
	current_state.update(delta)

func _physics_process(delta: float) -> void:
	if not enabled or current_state == null:
		return
	current_state.physics_update(delta)

func transition_to(state_name: String, data: Dictionary = {}) -> void:
	var key := state_name.to_lower()
	if not _states.has(key):
		push_warning("[StateMachine] State not found: %s" % state_name)
		return
	var previous := current_name
	var next_state: State = _states[key]
	if current_state != null:
		current_state.exit()
	current_state = next_state
	current_name = key
	next_state.enter(previous, data)

func _on_state_finished(next_state: String, data: Dictionary) -> void:
	transition_to(next_state, data)
