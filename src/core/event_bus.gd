extends Node
## EventBus — globalny autobus zdarzeń.
##
## Zasada: zamiast `get_node()` i bezpośrednich referencji,
## systemy komunikują się przez sygnały. Zero spaghetti.
##
## Użycie:
##   EventBus.player_health_changed.emit(70, 100)
##   EventBus.connect("player_health_changed", _on_health_changed)
##
## Dodawanie nowego eventu = dodaj sygnał + helper emit_* (opcjonalnie).
## Typowanie sygnałów wymusza clean contract między modułami.

# ─── Gracz ──────────────────────────────────────────────────────
signal player_health_changed(current: int, max_health: int)
signal player_died
signal player_moved(position: Vector2)
signal player_spawned(position: Vector2)

# ─── Walka ──────────────────────────────────────────────────────
signal damage_dealt(target: Node, amount: int, source: Node)
signal entity_died(entity: Node)
signal enemy_died(enemy_id: String, position: Vector2)

# ─── Questy / Fabuła ────────────────────────────────────────────
signal quest_started(quest_id: String)
signal quest_progress(quest_id: String, step: int)
signal quest_completed(quest_id: String)
signal quest_failed(quest_id: String)
signal dialog_started(npc_id: String)
signal dialog_finished(npc_id: String)
signal flag_changed(flag: String, value: Variant)

# ─── Świat / Sceny ──────────────────────────────────────────────
signal scene_change_requested(target_path: String, params: Dictionary)
signal scene_changed(new_path: String)
signal location_entered(location_id: String)
signal location_exited(location_id: String)

# ─── Stamina / Dodge (Drova-like) ────────────────────────────────
signal stamina_changed(current: float, max_stamina: float)
signal stamina_depleted
signal stamina_full

# ─── UI / System ────────────────────────────────────────────────
signal inventory_changed
signal item_picked(item_id: String, amount: int)
signal game_paused(is_paused: bool)
signal notification_requested(text: String, type: String)

# ─── Helpers (opcjonalne, dla wygody i autouzupełniania) ───────

func emit_player_health_changed(current: int, max_health: int) -> void:
	player_health_changed.emit(current, max_health)

func emit_damage_dealt(target: Node, amount: int, source: Node) -> void:
	damage_dealt.emit(target, amount, source)

func emit_enemy_died(enemy_id: String, position: Vector2) -> void:
	enemy_died.emit(enemy_id, position)
	entity_died.emit(null) # keep generic compatibility if needed

func emit_quest_started(quest_id: String) -> void:
	quest_started.emit(quest_id)

func emit_quest_completed(quest_id: String) -> void:
	quest_completed.emit(quest_id)

func emit_flag_changed(flag: String, value: Variant) -> void:
	flag_changed.emit(flag, value)

func emit_scene_change_requested(target_path: String, params: Dictionary = {}) -> void:
	scene_change_requested.emit(target_path, params)

func emit_notification(text: String, type: String = "info") -> void:
	notification_requested.emit(text, type)

func emit_stamina_changed(current: float, max_stamina: float) -> void:
	stamina_changed.emit(current, max_stamina)
