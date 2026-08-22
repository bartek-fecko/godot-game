extends Control
## StaminaBar — HUD jak w Drova (jeden ciągły pasek, regeneracja po rolce)

@onready var bar: ProgressBar = $Bar

var _max_stamina: float = 100.0
var _blink_tween: Tween = null

func _ready() -> void:
	if bar:
		bar.max_value = 100.0
		bar.value = 100.0
		bar.show_percentage = false
		_update_color(1.0)

	EventBus.stamina_changed.connect(_on_stamina_changed)
	EventBus.stamina_depleted.connect(_on_depleted)
	EventBus.stamina_full.connect(_on_full)

	# Początkowo pełna — poczekaj na sygnał z Player._ready
	await get_tree().process_frame
	if has_node("/root/GameState"):
		pass


func _on_stamina_changed(current: float, max_stamina: float) -> void:
	_max_stamina = max_stamina
	var pct: float = 0.0 if max_stamina <= 0.0 else (current / max_stamina) * 100.0
	if bar:
		bar.value = pct
		_update_color(pct / 100.0)

	# Gdy podczas regeneracji, subtelne pulsowanie
	if pct < 99.9 and pct > 0.5:
		modulate.a = 0.95
	else:
		modulate.a = 1.0


func _update_color(pct: float) -> void:
	if bar == null:
		return
	var style: StyleBoxFlat = bar.get_theme_stylebox("fill") as StyleBoxFlat
	# Jeśli theme nie ma custom style, stwórz
	if style == null:
		style = StyleBoxFlat.new()
		style.corner_radius_top_left = 1
		style.corner_radius_top_right = 1
		style.corner_radius_bottom_left = 1
		style.corner_radius_bottom_right = 1
		bar.add_theme_stylebox_override("fill", style)

	# Kolory Drova-like: zielony -> żółty -> czerwony
	var col: Color
	if pct > 0.66:
		col = Color(0.32, 0.78, 0.38)  # zielony
	elif pct > 0.33:
		col = Color(0.95, 0.86, 0.34)  # żółty
	elif pct > 0.05:
		col = Color(0.94, 0.45, 0.25)  # pomarańcz
	else:
		col = Color(0.65, 0.2, 0.2)  # ciemny czerwony / pusta
	style.bg_color = col


func _on_depleted() -> void:
	# Flash czerwony jak w Drova gdy brak staminy
	if _blink_tween and _blink_tween.is_valid():
		_blink_tween.kill()
	_blink_tween = create_tween()
	_blink_tween.set_loops(2)
	_blink_tween.tween_property(self, "modulate:a", 0.4, 0.08)
	_blink_tween.tween_property(self, "modulate:a", 1.0, 0.08)


func _on_full() -> void:
	if _blink_tween and _blink_tween.is_valid():
		_blink_tween.kill()
	modulate.a = 1.0
