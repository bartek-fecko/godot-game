extends Control
## HealthBar gracza — HUD jak stamina, nasłuch EventBus.player_health_changed

@onready var bar: ProgressBar = $Bar

func _ready() -> void:
	if bar:
		bar.max_value = 100.0
		bar.value = 100.0
		bar.show_percentage = false
		_update_color(1.0)

	EventBus.player_health_changed.connect(_on_health_changed)
	# Init z GameState
	_on_health_changed(GameState.player_health, GameState.player_max_health)


func _on_health_changed(current: int, max_health: int) -> void:
	var maxf: float = float(max_health)
	var pct: float = 0.0 if maxf <= 0.0 else (float(current) / maxf) * 100.0
	if bar:
		bar.max_value = 100.0
		bar.value = pct
		_update_color(pct / 100.0)
		# Flash przy low HP
		if pct < 25.0 and pct > 0.0:
			modulate.a = 0.85 + 0.15 * sin(Time.get_ticks_msec() / 120.0)
		else:
			modulate.a = 1.0


func _update_color(pct: float) -> void:
	if bar == null:
		return
	var style: StyleBoxFlat = bar.get_theme_stylebox("fill") as StyleBoxFlat
	if style == null:
		style = StyleBoxFlat.new()
		style.corner_radius_top_left = 1
		style.corner_radius_top_right = 1
		style.corner_radius_bottom_left = 1
		style.corner_radius_bottom_right = 1
		bar.add_theme_stylebox_override("fill", style)
	var col: Color
	if pct > 0.5:
		col = Color(0.85, 0.15, 0.15)  # czerwony Gothic
	elif pct > 0.25:
		col = Color(0.9, 0.55, 0.15)  # pomarańcz
	else:
		col = Color(0.6, 0.15, 0.15)
	style.bg_color = col
