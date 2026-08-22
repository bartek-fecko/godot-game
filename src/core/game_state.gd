extends Node
## GameState — scentralizowany stan gry (autoload).
##
## Przechowuje dane, które muszą przetrwać zmianę sceny:
## pozycja gracza, flagi fabularne, aktualna lokacja, faza gry.
##
## Zasady clean code:
## - Zmiana stanu TYLKO przez metody (set_flag, change_phase).
## - Każda zmiana emituje sygnał + EventBus dla obserwatorów.
## - Brak bezpośredniego modyfikowania słowników z zewnątrz.

# ─── Faza gry ───────────────────────────────────────────────────
enum Phase {
	BOOT,
	MENU,
	PLAYING,
	PAUSED,
	DIALOG,
	CUTSCENE,
}

signal phase_changed(old_phase: Phase, new_phase: Phase)
signal flag_changed(flag: String, value: Variant)
signal location_changed(old_id: String, new_id: String)
signal player_position_changed(new_position: Vector2)

# ─── Stan ───────────────────────────────────────────────────────
var current_phase: Phase = Phase.BOOT:
	set(value):
		if value == current_phase:
			return
		var old := current_phase
		current_phase = value
		phase_changed.emit(old, value)
		EventBus.game_paused.emit(value == Phase.PAUSED)

var current_location_id: String = "":
	set(value):
		if value == current_location_id:
			return
		var old := current_location_id
		current_location_id = value
		location_changed.emit(old, value)
		if not value.is_empty():
			EventBus.location_entered.emit(value)
		if not old.is_empty():
			EventBus.location_exited.emit(old)

var player_position: Vector2 = Vector2.ZERO:
	set(value):
		player_position = value
		player_position_changed.emit(value)
		EventBus.player_moved.emit(value)

## Flagi fabularne / questowe: {"quest_wolf_hunt_started": true, ...}
var flags: Dictionary = {}

## Dane gracza — placeholder, docelowo Resource `PlayerStats`.
var player_max_health: int = 100
var player_health: int = 100:
	set(value):
		player_health = clampi(value, 0, player_max_health)
		EventBus.player_health_changed.emit(player_health, player_max_health)
		if player_health == 0:
			EventBus.player_died.emit()

var gold: int = 0:
	set(value):
		gold = maxi(value, 0)
		EventBus.inventory_changed.emit()

# ─── API flag ───────────────────────────────────────────────────

func set_flag(flag: String, value: Variant) -> void:
	var old = flags.get(flag, null)
	if old == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)
	EventBus.flag_changed.emit(flag, value)

func get_flag(flag: String, default: Variant = null) -> Variant:
	return flags.get(flag, default)

func has_flag(flag: String) -> bool:
	return flags.has(flag) and bool(flags[flag])

func clear_flag(flag: String) -> void:
	if flags.has(flag):
		flags.erase(flag)
		flag_changed.emit(flag, null)
		EventBus.flag_changed.emit(flag, null)

# ─── API fazy ───────────────────────────────────────────────────

func change_phase(new_phase: Phase) -> void:
	current_phase = new_phase

func is_playing() -> bool:
	return current_phase == Phase.PLAYING

func is_paused() -> bool:
	return current_phase == Phase.PAUSED

# ─── Reset / Save placeholder ───────────────────────────────────

func reset_run() -> void:
	flags.clear()
	player_health = player_max_health
	gold = 0
	current_location_id = ""
	player_position = Vector2.ZERO
	change_phase(Phase.PLAYING)

## Zwraca serializowalny snapshot do zapisu (na przyszłość SaveSystem).
func to_dict() -> Dictionary:
	return {
		"phase": current_phase,
		"location_id": current_location_id,
		"player_position": player_position,
		"flags": flags.duplicate(true),
		"player_health": player_health,
		"player_max_health": player_max_health,
		"gold": gold,
	}

func from_dict(data: Dictionary) -> void:
	current_phase = data.get("phase", Phase.PLAYING)
	current_location_id = data.get("location_id", "")
	player_position = data.get("player_position", Vector2.ZERO)
	flags = (data.get("flags", {}) as Dictionary).duplicate(true)
	player_max_health = data.get("player_max_health", 100)
	player_health = data.get("player_health", player_max_health)
	gold = data.get("gold", 0)
