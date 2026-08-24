extends WolfState
## Attack — telegraf (pomarańczowy) + opcjonalny skok + kłapnięcie

var _timer: float = 0.0
var _has_hit: bool = false
var _phase: String = "telegraph" # telegraph -> leap? -> attack
var _is_leap: bool = false
var _leap_dir: Vector2 = Vector2.ZERO

func enter(_prev: String, data: Dictionary) -> void:
	_is_leap = data.get("leap", false) as bool
	_has_hit = false
	wolf.velocity = Vector2.ZERO
	wolf.move_and_slide()
	# Sygnalizacja: pomarańczowy jak w Dark Souls/Drova
	wolf.modulate = Color(1.0, 0.55, 0.15)
	wolf.play_anim("idle")
	_timer = wolf.stats.telegraph_duration
	_phase = "telegraph"
	if _is_leap and wolf.player:
		_leap_dir = (wolf.player.global_position - wolf.global_position).normalized()
	else:
		_leap_dir = Vector2.ZERO
	wolf.trigger_attack_cooldown()


func physics_update(delta: float) -> void:
	_timer -= delta

	match _phase:
		"telegraph":
			wolf.velocity = Vector2.ZERO
			wolf.move_and_slide()
			# Patrz na gracza w trakcie telegrafu
			if wolf.player:
				var dir := (wolf.player.global_position - wolf.global_position).normalized()
				wolf._update_facing(dir)
			if _timer <= 0.0:
				if _is_leap:
					_phase = "leap"
					_timer = 0.18
					wolf.modulate = Color(1.0, 0.7, 0.3)
				else:
					_phase = "attack"
					_timer = wolf.stats.attack_duration
					wolf.play_attack()
					wolf.modulate = Color(1, 1, 1)
			return
		"leap":
			# Skok w stronę gracza
			wolf.velocity = _leap_dir * wolf.stats.leap_speed
			wolf.move_and_slide()
			if _timer <= 0.0:
				_phase = "attack"
				_timer = wolf.stats.attack_duration
				wolf.play_attack()
				wolf.modulate = Color(1, 1, 1)
				_has_hit = false
			return
		"attack":
			wolf.velocity = Vector2.ZERO
			wolf.move_and_slide()
			var mid_start := wolf.stats.attack_duration * 0.3
			var mid_end := wolf.stats.attack_duration * 0.75
			var elapsed := wolf.stats.attack_duration - _timer
			if elapsed >= mid_start and elapsed <= mid_end and not _has_hit:
				wolf.enable_hitbox()
				_has_hit = true
			elif elapsed > mid_end:
				wolf.disable_hitbox()

			if _timer <= 0.0:
				wolf.disable_hitbox()
				wolf.modulate = Color(1, 1, 1)
				if wolf.player == null:
					finished.emit("patrol", {})
				elif wolf.can_see_player():
					finished.emit("chase", {})
				else:
					finished.emit("patrol", {})


func exit() -> void:
	wolf.disable_hitbox()
	wolf.modulate = Color(1, 1, 1)
