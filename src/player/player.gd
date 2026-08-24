extends CharacterBody2D
## Player — CharacterBody2D + kamera + animacje + maszyna stanów.
##
## Odpowiedzialności:
## - odczyt inputu (wektor ruchu)
## - fizyka (move_and_slide)
## - kierunek 4-way dla animacji
## - budowanie SpriteFrames z spritesheetu 65x64 (skull knight.png)
## - synchronizacja z GameState / EventBus

class_name Player

@export var stats: PlayerStats

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var state_machine: StateMachine = $StateMachine
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var hurtbox_shape: CollisionShape2D = $CollisionShape2D
@onready var camera: Camera2D = $Camera2D

var input_dir: Vector2 = Vector2.ZERO
var last_dir: Vector2 = Vector2.DOWN  # ostatni niezerowy kierunek dla uniku gdy brak myszki
var aim_dir: Vector2 = Vector2.DOWN  # kierunek do myszki (używany do facing + atak)
var facing: String = "down"  # down/up/side — side = left/right z flip_h

var _attack_cooldown: float = 0.0
var _dodge_cooldown: float = 0.0
# Stamina (Drova)
var stamina: float = 100.0
var _stamina_regen_timer: float = 0.0
var _was_stamina_full: bool = true

const SHEET_PATH := "res://assets/characters/player/skull knight.png"
const CELL_W := 65
const CELL_H := 64
const COLS := 6

func _ready() -> void:
	if stats == null:
		stats = PlayerStats.new()

	stamina = stats.max_stamina

	# Jesli SpriteFrames jest juz podpięty w edytorze (narzedzie Godota), nie nadpisuj
	if sprite.sprite_frames == null or sprite.sprite_frames.get_animation_names().is_empty():
		_build_sprite_frames()
	else:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		print("[Player] Uzywam SpriteFrames z edytora: %s" % str(sprite.sprite_frames.get_animation_names()))
	_setup_hitbox()
	_setup_camera()

	# Startowa animacja
	_play_anim("idle_down")

	# Reakcja na faze pauzy — blokuj maszynę stanów
	GameState.phase_changed.connect(_on_phase_changed)
	EventBus.player_spawned.emit(global_position)
	EventBus.stamina_changed.emit(stamina, stats.max_stamina)


func _process(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)

	# Regeneracja staminy jak w Drova — delay po użyciu, potem stały regen
	if _stamina_regen_timer > 0.0:
		_stamina_regen_timer = maxf(0.0, _stamina_regen_timer - delta)
	elif stamina < stats.max_stamina:
		var prev: float = stamina
		stamina = minf(stats.max_stamina, stamina + stats.stamina_regen_per_sec * delta)
		if not is_equal_approx(prev, stamina):
			EventBus.stamina_changed.emit(stamina, stats.max_stamina)
			if stamina >= stats.max_stamina and not _was_stamina_full:
				_was_stamina_full = true
				EventBus.stamina_full.emit()

	# Aktualizuj GameState pozycją (bez spamowania sygnałami gdy stoi)
	if global_position.distance_squared_to(GameState.player_position) > 1.0:
		GameState.player_position = global_position


func _physics_process(_delta: float) -> void:
	# Input wektor (8-way, znormalizowany) — musi byc tu bo Parent _physics_process wywoluje sie PRZED dziecmi
	input_dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length() > 0.1:
		last_dir = input_dir.normalized()

	# Celowanie myszką — priorytet, fallback to last_dir gdy myszka w martwej strefie
	var mouse_pos: Vector2 = get_global_mouse_position()
	var to_mouse: Vector2 = mouse_pos - global_position
	if to_mouse.length() > 8.0:
		aim_dir = to_mouse.normalized()
	else:
		# gdy kursor dokładnie na graczu, nie zmieniaj facing (unik jitter)
		if input_dir.length() > 0.1:
			aim_dir = last_dir
	_update_facing()

	# Sync z GameState faza — jesli PAUSED, nie ruszaj
	if GameState.is_paused():
		velocity = Vector2.ZERO
		return
	# Uwaga: velocity ustawiaja stany, a move_and_slide() wywoluja stany bezposrednio
	# (Parent _physics_process wykonuje sie PRZED dziecmi, wiec centralny move_and_slide bylby o klatke spozniony)

# ─── Animacje ───────────────────────────────────────────────────

func _update_facing() -> void:
	# 4-way bazujący na pozycji myszki (nie na WASD), żeby postać patrzyła tam gdzie kursor
	# side animacje bazują na tagach RunLeft/IdleLeft -> bazowo w lewo, flip_h = w prawo
	var dir: Vector2 = aim_dir
	# Fallback gdy aim_dir zerowy (środek postaci)
	if dir == Vector2.ZERO:
		dir = last_dir
	if absf(dir.x) > absf(dir.y):
		facing = "side"
		sprite.flip_h = dir.x > 0.0
	else:
		facing = "down" if dir.y > 0.0 else "up"
		sprite.flip_h = false

func _anim_name(base: String) -> String:
	# base = "idle" / "run" / "slash"
	# Dla side używamy jednego zestawu (flip_h rozstrzyga kierunek)
	match facing:
		"side": return base + "_side"
		"up": return base + "_up"
		_: return base + "_down"

func _play_anim(base: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var name := _anim_name(base)
	if sprite.sprite_frames.has_animation(name):
		if sprite.animation != name:
			sprite.play(name)
	else:
		# fallback — sprobuj down
		var fallback := base + "_down"
		if sprite.sprite_frames.has_animation(fallback):
			sprite.play(fallback)

func play_idle() -> void:
	_play_anim("idle")

func play_run() -> void:
	_play_anim("run")

func play_slash() -> void:
	_play_anim("slash")
	sprite.frame = 0
	sprite.play()

# ─── Hitbox ─────────────────────────────────────────────────────

func _setup_hitbox() -> void:
	if hitbox_shape:
		hitbox_shape.disabled = true
	if hitbox:
		hitbox.monitoring = false
		hitbox.monitorable = false
		# Sygnal zadawania obrazen — podpina sie Enemy/Hurtbox
		hitbox.body_entered.connect(_on_hitbox_body_entered)
		hitbox.area_entered.connect(_on_hitbox_area_entered)

func enable_hitbox() -> void:
	if hitbox_shape:
		hitbox_shape.disabled = false
	if hitbox:
		hitbox.monitoring = true
		# Offset hitboxu w strone facing
		_position_hitbox()

func disable_hitbox() -> void:
	if hitbox_shape:
		hitbox_shape.disabled = true
	if hitbox:
		hitbox.monitoring = false

func _position_hitbox() -> void:
	if hitbox == null:
		return
	# Precyzyjnie w stronę myszki — 20px zasięg (wcześniej 16, za blisko trzeba było nos w nos)
	var offset: Vector2 = aim_dir * 20.0
	offset.y += -2.0
	if offset.length() > 24.0:
		offset = offset.normalized() * 20.0
	hitbox.position = offset

func _on_hitbox_body_entered(_body: Node) -> void:
	# Placeholder — wrogowie implementuja Hurtbox. Wysylamy EventBus.
	EventBus.damage_dealt.emit(_body, stats.attack_damage, self)

func _on_hitbox_area_entered(area: Area2D) -> void:
	EventBus.damage_dealt.emit(area, stats.attack_damage, self)

# ─── HP ─────────────────────────────────────────────────────────

func take_damage(amount: int, source: Node = null) -> void:
	GameState.player_health -= amount
	EventBus.damage_dealt.emit(self, amount, source)
	print("[Player] dmg %d -> %d/%d" % [amount, GameState.player_health, GameState.player_max_health])
	modulate = Color(1, 0.4, 0.4)
	await get_tree().create_timer(0.08).timeout
	modulate = Color(1, 1, 1)

# ─── Cooldowny + Stamina ────────────────────────────────────────

func can_attack() -> bool:
	return _attack_cooldown <= 0.0

func can_dodge() -> bool:
	return _dodge_cooldown <= 0.0 and stamina >= stats.dodge_stamina_cost

func is_dodge_just_pressed() -> bool:
	return Input.is_action_just_pressed("dodge")

func trigger_attack_cooldown() -> void:
	_attack_cooldown = stats.attack_cooldown

func trigger_dodge_cooldown() -> void:
	_dodge_cooldown = stats.dodge_cooldown

func consume_stamina_for_dodge() -> bool:
	if stamina < stats.dodge_stamina_cost:
		EventBus.stamina_depleted.emit()
		return false
	stamina = maxf(0.0, stamina - stats.dodge_stamina_cost)
	_stamina_regen_timer = stats.stamina_regen_delay
	_was_stamina_full = false
	EventBus.stamina_changed.emit(stamina, stats.max_stamina)
	if stamina <= 0.01:
		EventBus.stamina_depleted.emit()
	return true

func get_stamina_percent() -> float:
	if stats.max_stamina <= 0.0:
		return 0.0
	return stamina / stats.max_stamina

# ─── Kamera ─────────────────────────────────────────────────────

func _setup_camera() -> void:
	if camera == null:
		return
	camera.enabled = true
	camera.position_smoothing_enabled = true
	camera.drag_horizontal_enabled = true
	camera.drag_vertical_enabled = true
	camera.limit_smoothed = true
	# Dla zamknietej areny mozna ustawic limity z World — na razie brak

func _on_phase_changed(_old: GameState.Phase, new_phase: GameState.Phase) -> void:
	if state_machine:
		state_machine.enabled = (new_phase == GameState.Phase.PLAYING)
		if new_phase == GameState.Phase.PLAYING:
			if sprite.sprite_frames and sprite.animation != "":
				if sprite.is_playing():
					pass
				else:
					sprite.play()
			# jesli pauza, zatrzymaj animacje
		else:
			if sprite.is_playing():
				sprite.pause()

# ─── SpriteFrames builder ───────────────────────────────────────

func _build_sprite_frames() -> void:
	var tex: Texture2D = load(SHEET_PATH)
	if tex == null:
		push_warning("[Player] Sheet not found: %s" % SHEET_PATH)
		return

	var sf := SpriteFrames.new()

	# Mapowanie tagów z aseprite (frame index w sheet row-major 6x9)
	# Wartości zweryfikowane z .aseprite (55 frames, 65x64 canvas)
	var anims: Dictionary = {
		"idle_down": [27, 28, 29, 30, 31, 32],
		"idle_side": [33, 34, 35, 36, 37, 38],
		"idle_up": [39, 40, 41, 42, 43],
		"run_down": [8, 9, 10, 11, 12, 13],
		"run_side": [15, 16, 17, 18, 19, 20],
		"run_up": [21, 22, 23, 24, 25, 26],
		"slash_down": [44, 45, 46, 47, 48],
		"slash_side": [44, 45, 46, 47, 48], # brak osobnego side — reuse down, flip_h zrobi robotę
		"slash_up": [49, 50, 51, 52],
	}

	var atlas_textures: Array[AtlasTexture] = []

	for anim_name in anims.keys():
		sf.add_animation(anim_name)
		sf.set_animation_loop(anim_name, anim_name.begins_with("idle") or anim_name.begins_with("run"))
		# slash nie loopuje — idle celowo wolno (breathing), run 8fps, slash 14fps
		if anim_name.begins_with("idle"):
			sf.set_animation_speed(anim_name, 3.0)
		elif anim_name.begins_with("run"):
			sf.set_animation_speed(anim_name, 8.0)
		else:
			sf.set_animation_speed(anim_name, 14.0)

		var indices: Array = anims[anim_name]
		for idx in indices:
			var col: int = idx % COLS
			var row: int = idx / COLS
			var region := Rect2(col * CELL_W, row * CELL_H, CELL_W, CELL_H)
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = region
			sf.add_frame(anim_name, atlas)

	# Fallback jeśli jakiś indeks transparentny — Godot pokaże puste, ale nie crashuje
	sprite.sprite_frames = sf
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
