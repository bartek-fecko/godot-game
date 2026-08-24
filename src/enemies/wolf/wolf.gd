extends CharacterBody2D
## Wolf — przeciwnik z FSM patrol/chase/attack, sprite via SpriteFrames (edytor)
## Uzywa tego samego StateMachine co Player — czysta baza Character

class_name Wolf

@export var stats: WolfStats

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var state_machine: StateMachine = $StateMachine
@onready var hurtbox: Area2D = $Hurtbox
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var vision: Area2D = $Vision
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var health: int
var is_dead: bool = false
var player: Node2D = null
var last_known_player_pos: Vector2 = Vector2.ZERO
var facing: String = "down"
var _attack_cooldown: float = 0.0

func _ready() -> void:
	if stats == null:
		stats = WolfStats.new()
	health = stats.max_health

	# SpriteFrames powinien byc podpięty w tscn (narzedzie Godota) — fallback jeśli brak
	if sprite and sprite.sprite_frames == null:
		push_warning("[Wolf] Brak sprite_frames — uzyj assets/characters/wolf/wolf_sprite_frames.tres")

	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled = true
	add_to_group("enemies")

	# Vision — wykrywanie gracza
	if vision:
		var shape := vision.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape and shape.shape is CircleShape2D:
			(shape.shape as CircleShape2D).radius = stats.detection_range
		vision.body_entered.connect(_on_vision_body_entered)
		vision.body_exited.connect(_on_vision_body_exited)

	# Hurtbox — przyjmuje ciosy od gracza
	if hurtbox:
		hurtbox.area_entered.connect(_on_hurtbox_area_entered)
		hurtbox.body_entered.connect(_on_hurtbox_body_entered)

	# Hitbox — zadaje ciosy, start wyłączony
	if hitbox_shape:
		hitbox_shape.disabled = true
	if hitbox:
		hitbox.monitoring = false
		hitbox.body_entered.connect(_on_hitbox_body_entered)
		hitbox.area_entered.connect(_on_hitbox_area_entered)

	# Znajdź gracza (może jeszcze nie istnieć w _ready, więc defer)
	call_deferred("_find_player")
	play_anim("idle")


func _find_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0] as Node2D


func _process(delta: float) -> void:
	if _attack_cooldown > 0.0:
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)

func _physics_process(_delta: float) -> void:
	if is_dead:
		return
	# Aktualizuj facing na podstawie velocity (jak w Player)
	if velocity.length() > 1.0:
		_update_facing(velocity.normalized())
	# Utrzymuj player ref jeśli zgubiony
	if player == null or not is_instance_valid(player):
		_find_player()
	elif player:
		last_known_player_pos = player.global_position


func _update_facing(dir: Vector2) -> void:
	if absf(dir.x) > absf(dir.y):
		facing = "side"
		sprite.flip_h = dir.x < 0.0  # baza wilka w prawo? Sprawdzone: flip gdy w lewo
		# Wolf sheet side baza w lewo? Dla bezpieczeństwa: lewo = flip
		# Jeśli odwrotnie, zmień na dir.x > 0
	else:
		facing = "down" if dir.y > 0.0 else "up"
		sprite.flip_h = false


func _anim_name(base: String) -> String:
	match facing:
		"side": return base + "_side"
		"up": return base + "_up"
		_: return base + "_down"


func play_anim(base: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var name := _anim_name(base)
	if sprite.sprite_frames.has_animation(name):
		if sprite.animation != name:
			sprite.play(name)
	else:
		var fb := base + "_down"
		if sprite.sprite_frames.has_animation(fb):
			sprite.play(fb)


func play_attack() -> void:
	var name := _anim_name("attack")
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(name):
		sprite.play(name)
	else:
		sprite.play(_anim_name("walk"))


# ─── HP / Damage ────────────────────────────────────────────────

func take_damage(amount: int, source: Node = null) -> void:
	if is_dead:
		return
	health -= amount
	EventBus.damage_dealt.emit(self, amount, source)
	print("[Wolf] dmg %d -> %d/%d" % [amount, health, stats.max_health])
	modulate = Color(1, 0.5, 0.5)
	await get_tree().create_timer(0.08).timeout
	modulate = Color(1, 1, 1)
	if health <= 0:
		die()


func die() -> void:
	if is_dead:
		return
	is_dead = true
	print("[Wolf] died at %s" % global_position)
	EventBus.enemy_died.emit("wolf_black", global_position)
	EventBus.entity_died.emit(self)
	velocity = Vector2.ZERO
	collision_shape.disabled = true
	# Zatrzymaj FSM
	if state_machine:
		state_machine.enabled = false
	sprite.play("howl") if sprite.sprite_frames.has_animation("howl") else sprite.stop()
	await get_tree().create_timer(0.6).timeout
	queue_free()


func can_see_player() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	return global_position.distance_to(player.global_position) <= stats.detection_range


func distance_to_player() -> float:
	if player == null:
		return INF
	return global_position.distance_to(player.global_position)

func can_attack() -> bool:
	return _attack_cooldown <= 0.0

func trigger_attack_cooldown() -> void:
	_attack_cooldown = stats.attack_cooldown


func enable_hitbox() -> void:
	if hitbox_shape:
		hitbox_shape.disabled = false
	if hitbox:
		hitbox.monitoring = true
		_position_hitbox()


func disable_hitbox() -> void:
	if hitbox_shape:
		hitbox_shape.disabled = true
	if hitbox:
		hitbox.monitoring = false


func _position_hitbox() -> void:
	if hitbox == null:
		return
	match facing:
		"side":
			hitbox.position = Vector2(14 if not sprite.flip_h else -14, -2)
		"up":
			hitbox.position = Vector2(0, -16)
		_:
			hitbox.position = Vector2(0, 8)


# ─── Sygnały ────────────────────────────────────────────────────

func _on_vision_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player = body as Node2D


func _on_vision_body_exited(body: Node) -> void:
	if body == player:
		# nie zerujemy od razu — chase użyje last_known
		pass


func _on_hurtbox_area_entered(area: Area2D) -> void:
	print("[Wolf] hurtbox area_entered area=", area.name, " parent=", area.get_parent().name if area.get_parent() else "null", " layer=", area.collision_layer, " pos=", global_position, " area_global=", area.global_position)
	# Gracz Hitbox (layer 8) wchodzi w Hurtbox wilka
	if area.is_in_group("player_hitbox") or area.get_parent() is Player:
		var dmg := 15
		if area.get_parent() is Player:
			dmg = (area.get_parent() as Player).stats.attack_damage
		print("[Wolf] -> take_damage ", dmg)
		take_damage(dmg, area.get_parent())
		# Jeśli żyje, przełącz na chase
		if not is_dead and state_machine and state_machine.current_name != "attack":
			state_machine.transition_to("chase")
	else:
		print("[Wolf] hurtbox ignored area")


func _on_hurtbox_body_entered(_body: Node) -> void:
	pass


func _on_hitbox_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(stats.attack_damage, self)
		elif body is Player:
			(body as Player).take_damage(stats.attack_damage, self)
		print("[Wolf] hit player body for %d" % stats.attack_damage)


func _on_hitbox_area_entered(area: Area2D) -> void:
	# Hurtbox gracza (Area2D) - area to Hurtbox, parent to Player
	var target: Node = area.get_parent() if area.get_parent() is Player else area
	if area.is_in_group("player_hurtbox") or target.is_in_group("player"):
		var p: Node = target
		if p.has_method("take_damage"):
			p.take_damage(stats.attack_damage, self)
			print("[Wolf] hit player hurtbox for %d" % stats.attack_damage)
