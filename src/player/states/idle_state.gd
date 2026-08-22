extends PlayerState
## Idle — stoi, odtwarza idle_* i nasłuchuje wejść do Walk/Attack/Dodge.

func enter(_prev: String, _data: Dictionary) -> void:
	player.velocity = Vector2.ZERO
	player.play_idle()

func physics_update(_delta: float) -> void:
	if player.is_dodge_just_pressed():
		print("[Idle] dodge pressed, can_dodge=%s stamina=%.1f/%s" % [player.can_dodge(), player.stamina, player.stats.max_stamina])
	if not player.can_attack() and Input.is_action_just_pressed("attack"):
		# cooldown blokuje spam, ale Idle nie przechodzi jeśli cooldown
		pass

	if Input.is_action_just_pressed("attack") and player.can_attack():
		finished.emit("attack", {})
		return

	if player.is_dodge_just_pressed():
		if player.can_dodge():
			print("[Idle] -> dodge")
			finished.emit("dodge", {})
		else:
			print("[Idle] dodge blocked (cooldown/stamina)")
		return

	if player.input_dir.length() > 0.2:
		finished.emit("walk", {})
		return

	# Bez ruchu — wyzeruj velocity (już zero) i aktualizuj facing jeśli input się zmienił
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	# Jeśli gracz zmienił facing stojąc (np. wcisnął kierunek i puścił), odśwież animację
	var cur_anim: String = player.sprite.animation
	var want: String = player._anim_name("idle")
	if cur_anim != want and player.sprite.sprite_frames.has_animation(want):
		player.sprite.play(want)
