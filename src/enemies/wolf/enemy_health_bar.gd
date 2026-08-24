extends Control
## Pasek HP nad głową wilka — widoczny po obrażeniach / zawsze lekko

@onready var bar: ProgressBar = $Bar
var _wolf: Wolf = null
var _hide_timer: float = 0.0
const SHOW_TIME: float = 3.0

func _ready() -> void:
	_wolf = get_parent() as Wolf
	if _wolf == null:
		# szukaj wyżej
		var p := get_parent()
		while p and not (p is Wolf):
			p = p.get_parent()
		_wolf = p as Wolf
	if bar:
		bar.max_value = 100.0
		bar.value = 100.0
		bar.show_percentage = false
		_update_color(1.0)
	visible = true  # zawsze widoczny — test, potem możesz ukryć gdy pełne


func _process(delta: float) -> void:
	if _wolf == null or bar == null:
		return
	var maxf: float = float(_wolf.stats.max_health) if _wolf.stats else 40.0
	var cur: float = float(_wolf.health)
	var pct: float = 0.0 if maxf <= 0.0 else cur / maxf * 100.0
	bar.value = pct
	_update_color(pct / 100.0)

	# Zawsze widoczny — gdy pełne HP lekko przygaszony
	if cur < maxf:
		visible = true
		modulate.a = 1.0
		_hide_timer = SHOW_TIME
	else:
		visible = true
		modulate.a = 0.85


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
	pct /= 100.0
	if pct > 0.5:
		col = Color(0.85, 0.2, 0.2)
	elif pct > 0.25:
		col = Color(0.9, 0.5, 0.2)
	else:
		col = Color(0.7, 0.15, 0.15)
	style.bg_color = col
