extends Node
## SceneManager — jedyne miejsce, które przełącza sceny.
##
## Zapewnia:
## - transition fade in/out (bez migania),
## - blokadę równoległych przełączeń,
## - sygnały dla UI / audio,
## - aktualizację GameState.current_location_id.
##
## Użycie:
##   SceneManager.change_scene("res://scenes/world/test_map.tscn")
##   SceneManager.change_scene("res://scenes/world/village.tscn", {"spawn": "gate_north"})
##   SceneManager.reload_current_scene()

signal transition_started
signal transition_finished
signal scene_changed(new_path: String)

const DEFAULT_FADE_DURATION: float = 0.35
const MIN_TRANSITION_TIME: float = 0.15

var _is_transitioning: bool = false
var _current_path: String = ""
var _overlay: CanvasLayer = null
var _fade_rect: ColorRect = null
var _params: Dictionary = {}

func _ready() -> void:
	_current_path = get_tree().current_scene.scene_file_path if get_tree().current_scene else ""
	_create_overlay()
	# Pozwól innym systemom żądać zmiany sceny przez EventBus.
	if Engine.has_singleton("EventBus") or has_node("/root/EventBus"):
		EventBus.scene_change_requested.connect(_on_scene_change_requested)

func _create_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "SceneTransitionOverlay"
	_overlay.layer = 128
	add_child(_overlay)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fade_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_overlay.add_child(_fade_rect)

	# Upewnij się, że overlay pokrywa cały viewport.
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

# ─── Public API ─────────────────────────────────────────────────

## Zmień scenę z fade. `params` przekazywane do nowej sceny (np. spawn point).
func change_scene(target_path: String, params: Dictionary = {}, fade_duration: float = DEFAULT_FADE_DURATION) -> void:
	if _is_transitioning:
		push_warning("[SceneManager] Transition already in progress — ignored: %s" % target_path)
		return
	if target_path.is_empty():
		push_error("[SceneManager] Empty target_path")
		return
	if not ResourceLoader.exists(target_path):
		push_error("[SceneManager] Scene not found: %s" % target_path)
		return

	_is_transitioning = true
	_params = params
	transition_started.emit()
	EventBus.scene_changed.emit(target_path) # sygnał wczesny dla systemów, które chcą się przygotować

	await _fade(0.0, 1.0, fade_duration * 0.5)

	var err := get_tree().change_scene_to_file(target_path)
	if err != OK:
		push_error("[SceneManager] change_scene_to_file failed: %d (%s)" % [err, target_path])
		await _fade(1.0, 0.0, fade_duration * 0.5)
		_is_transitioning = false
		transition_finished.emit()
		return

	# Poczekaj jedną klatkę aż nowa scena wejdzie do drzewa.
	await get_tree().process_frame
	_current_path = target_path
	GameState.current_location_id = target_path.get_file().get_basename()
	scene_changed.emit(target_path)

	await _fade(1.0, 0.0, fade_duration * 0.5)
	_is_transitioning = false
	transition_finished.emit()

func reload_current_scene(fade_duration: float = DEFAULT_FADE_DURATION) -> void:
	var path := _current_path if not _current_path.is_empty() else get_tree().current_scene.scene_file_path
	if path.is_empty():
		push_warning("[SceneManager] No current scene to reload")
		return
	await change_scene(path, _params, fade_duration)

func get_current_params() -> Dictionary:
	return _params.duplicate(true)

func get_current_path() -> String:
	return _current_path

func is_transitioning() -> bool:
	return _is_transitioning

# ─── Internal ───────────────────────────────────────────────────

func _on_scene_change_requested(target_path: String, params: Dictionary) -> void:
	change_scene(target_path, params)

func _fade(from_alpha: float, to_alpha: float, duration: float) -> void:
	if _fade_rect == null:
		return
	duration = maxf(duration, MIN_TRANSITION_TIME * 0.5)
	_fade_rect.color.a = from_alpha
	_fade_rect.visible = true

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_fade_rect, "color:a", to_alpha, duration)
	await tween.finished

	if to_alpha == 0.0:
		# Ukryj żeby nie blokować inputu.
		_fade_rect.color.a = 0.0
