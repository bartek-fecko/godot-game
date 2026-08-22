extends PlayerState
## Walk — ruch 8-way, prędkość ze PlayerStats.move_speed.

func enter(_prev: String, _data: Dictionary) -> void:
	player.play_run()

func physics_update(delta: float) -> void:
	if player.is_dodge_just_pressed():
		print("[Walk] dodge pressed, can_dodge=%s stamina=%.1f" % [player.can_dodge(), player.stamina])
	if Input.is_action_just_pressed("attack") and player.can_attack():
		finished.emit("attack", {})
		return
	if player.is_dodge_just_pressed():
		if player.can_dodge():
			print("[Walk] -> dodge")
			finished.emit("dodge", {})
		else:
			print("[Walk] dodge blocked")
		return

	var dir: Vector2 = player.input_dir
	if dir.length() < 0.2:
		finished.emit("idle", {})
		return

	# Ruch znormalizowany — stała prędkość w każdym kierunku
	var vel: Vector2 = dir.normalized() * player.stats.move_speed
	player.velocity = vel
	player.move_and_slide()

	# Aktualizuj animację jeśli zmienił się facing
	var want: String = player._anim_name("run")
	if player.sprite.animation != want and player.sprite.sprite_frames.has_animation(want):
		player.sprite.play(want)

func exit() -> void:
	pass
