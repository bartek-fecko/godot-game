extends Node2D
## Main — boot scena gry.
##
## Na tym etapie TYLKO potwierdza, że:
## - viewport 640×360 + stretch viewport/integer działa,
## - autoloady EventBus / GameState / SceneManager żyją,
## - input map jest podpięty.
##
## W następnym kroku stanie się entry-pointem dla World / Player.

func _ready() -> void:
	print("[Main] Viewport %s | stretch=%s | filter=%d" % [
		Vector2(
			ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height")
		),
		ProjectSettings.get_setting("display/window/stretch/mode"),
		ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"),
	])
	print("[Main] Autoloads: EventBus=%s GameState=%s SceneManager=%s" % [
		Engine.has_singleton("EventBus") or has_node("/root/EventBus"),
		Engine.has_singleton("GameState") or has_node("/root/GameState"),
		Engine.has_singleton("SceneManager") or has_node("/root/SceneManager"),
	])
	print("[Main] Phase=%s Location='%s'" % [GameState.current_phase, GameState.current_location_id])

	# Przykład clean komunikacji — nasłuch przez EventBus, nie direct ref.
	EventBus.scene_changed.connect(_on_scene_changed)
	EventBus.player_health_changed.connect(_on_health_changed)

	# Ustaw fazę gry na PLAYING jeśli startujemy z BOOT.
	if GameState.current_phase == GameState.Phase.BOOT:
		GameState.change_phase(GameState.Phase.PLAYING)

	print("[Main] enemies=", get_tree().get_nodes_in_group("enemies").size(), " HP bar nad wilkiem i HEALTH gracza powinny być widoczne")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var next := GameState.Phase.PAUSED if GameState.is_playing() else GameState.Phase.PLAYING
		GameState.change_phase(next)
		print("[Main] Toggle pause -> %s" % GameState.Phase.keys()[next])
		get_tree().paused = GameState.is_paused()


func _on_scene_changed(new_path: String) -> void:
	print("[Main] Scene changed -> %s" % new_path)


func _on_health_changed(current: int, max_health: int) -> void:
	print("[Main] HP %d/%d" % [current, max_health])
