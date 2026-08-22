extends PlayerState
## Dodge — dash w kierunku last_dir, krótka invuln.

var _timer: float = 0.0
var _dir: Vector2 = Vector2.ZERO

func enter(_prev: String, _data: Dictionary) -> void:
	# Drova-like: koszt staminy, jeśli brak — przerwij unik
	if not player.consume_stamina_for_dodge():
		finished.emit("idle", {})
		return
	_timer = player.stats.dodge_duration
	# Kierunek uniku: input_dir jeśli porusza się, inaczej w stronę myszki (aim_dir)
	if player.input_dir.length() > 0.1:
		_dir = player.input_dir.normalized()
	else:
		_dir = player.aim_dir.normalized()
	if _dir == Vector2.ZERO:
		_dir = player.last_dir.normalized()
	if _dir == Vector2.ZERO:
		_dir = Vector2.DOWN
	player.trigger_dodge_cooldown()
	player.play_run()
	# Tu można dodać i-frames: player.set_collision_mask_value / modulacja
	player.modulate.a = 0.7

func exit() -> void:
	player.modulate.a = 1.0
	player.velocity = Vector2.ZERO

func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		if player.input_dir.length() > 0.2:
			finished.emit("walk", {})
		else:
			finished.emit("idle", {})
		return

	# Dash — prędkość malejąca (ease out)
	var t: float = 1.0 - (_timer / player.stats.dodge_duration) # 0→1
	var curve: float = 1.0 - t * 0.5 # 1.0 → 0.5
	player.velocity = _dir * player.stats.dodge_speed * curve
	player.move_and_slide()
