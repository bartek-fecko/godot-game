extends PlayerState
## Attack — odtwarza slash_*, blokuje ruch, włącza hitbox.

var _timer: float = 0.0

func enter(_prev: String, _data: Dictionary) -> void:
	_timer = player.stats.attack_duration
	player.velocity = Vector2.ZERO
	player.enable_hitbox()
	var w := player.get_tree().get_first_node_in_group("enemies") as Node2D
	var dist := Vector2.ZERO
	if w:
		dist = w.global_position - player.global_position
	# Fallback: jeśli kolizja zawiedzie, zadaj dmg bezpośrednio w zasięgu 40px
	if w and dist.length() < 40.0:
		if w.has_method("take_damage"):
			w.take_damage(player.stats.attack_damage, player)
	player.play_slash()
	player.trigger_attack_cooldown()
	# Dźwięk / efekt można podpiąć przez EventBus

func exit() -> void:
	player.disable_hitbox()

func physics_update(delta: float) -> void:
	_timer -= delta
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	if _timer <= 0.0:
		# Jeśli trzyma kierunek, od razu walk, inaczej idle
		if player.input_dir.length() > 0.2:
			finished.emit("walk", {})
		else:
			finished.emit("idle", {})
		return

func update(_delta: float) -> void:
	# Timer hitboxu — aktywny tylko w środku animacji (feel)
	# Pierwsze 60% czasu hitbox aktywny, potem wyłącz
	if _timer < player.stats.attack_duration * 0.35:
		player.disable_hitbox()
