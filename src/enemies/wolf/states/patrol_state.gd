extends WolfState
## Patrol — losowe punkty w promieniu 80, przerwy idle

var _target: Vector2 = Vector2.ZERO
var _wait_timer: float = 0.0
var _has_target: bool = false
const PATROL_RADIUS: float = 80.0

func enter(_prev: String, _data: Dictionary) -> void:
	_pick_new_target()
	_wait_timer = wolf.stats.idle_time * randf_range(0.5, 1.2)
	wolf.play_anim("walk")


func _pick_new_target() -> void:
	var angle := randf() * TAU
	var dist := randf_range(20.0, PATROL_RADIUS)
	_target = wolf.global_position + Vector2(cos(angle), sin(angle)) * dist
	_has_target = true


func physics_update(delta: float) -> void:
	# Jeśli widzi gracza — goni
	if wolf.can_see_player():
		finished.emit("chase", {})
		return

	if not _has_target:
		_pick_new_target()

	var to_target: Vector2 = _target - wolf.global_position
	if to_target.length() < 6.0:
		# Doszedł — postój
		wolf.velocity = Vector2.ZERO
		wolf.move_and_slide()
		wolf.play_anim("idle")
		_wait_timer -= delta
		if _wait_timer <= 0.0:
			_pick_new_target()
			_wait_timer = wolf.stats.idle_time * randf_range(0.8, 1.5)
			wolf.play_anim("walk")
		return

	# Idź do punktu
	var dir: Vector2 = to_target.normalized()
	wolf.velocity = dir * wolf.stats.patrol_speed
	wolf.move_and_slide()
	wolf.play_anim("walk")

	# Jeśli utknął (velocity 0 mimo celu), wybierz nowy
	if wolf.velocity.length() < 1.0 and to_target.length() > 10.0:
		_pick_new_target()
