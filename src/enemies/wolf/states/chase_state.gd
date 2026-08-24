extends WolfState
## Chase — biegnie w stronę gracza, przechodzi w attack gdy blisko

func enter(_prev: String, _data: Dictionary) -> void:
	wolf.play_anim("walk")


func physics_update(_delta: float) -> void:
	if wolf.player == null or not is_instance_valid(wolf.player):
		finished.emit("patrol", {})
		return

	var dist: float = wolf.distance_to_player()

	# Jeśli zgubił gracza (za daleko + nie widzi)
	if dist > wolf.stats.lose_range and not wolf.can_see_player():
		finished.emit("patrol", {})
		return

	if dist <= wolf.stats.attack_range:
		if wolf.can_attack():
			wolf.velocity = Vector2.ZERO
			wolf.move_and_slide()
			finished.emit("attack", {"leap": false})
		else:
			# Cooldown — stój i czekaj, nie ślizgaj
			wolf.velocity = Vector2.ZERO
			wolf.move_and_slide()
			wolf.play_anim("idle")
		return

	# Skok — jeśli w zasięgu leap_range a nie w bezpośrednim attack, doskocz
	if dist <= wolf.stats.leap_range and dist > wolf.stats.attack_range and wolf.can_attack():
		wolf.velocity = Vector2.ZERO
		wolf.move_and_slide()
		finished.emit("attack", {"leap": true})
		return

	# Biegnij do gracza (bez nawigacji — prosto), hamuj przed zasięgiem
	var dir: Vector2 = (wolf.player.global_position - wolf.global_position).normalized()
	# Zwalniaj gdy blisko zasięgu żeby nie wjechać w gracza
	var speed: float = wolf.stats.chase_speed
	if dist < wolf.stats.attack_range + 24.0:
		speed *= 0.45
	wolf.velocity = dir * speed
	wolf.move_and_slide()
	wolf.play_anim("walk")

	# Utrata celu jeśli stoi w miejscu a gracz daleko
	if wolf.velocity.length() < 1.0 and dist > 30.0:
		# Spróbuj obejść — mała losowa korekta
		wolf.velocity = dir.rotated(randf_range(-0.3, 0.3)) * wolf.stats.chase_speed * 0.7
		wolf.move_and_slide()
