extends Resource
## PlayerStats — dane balansu jako Resource (clean data-driven).
## Mozna tworzyc warianty: res://resources/player/knight_stats.tres
class_name PlayerStats

@export var max_health: int = 100
@export var move_speed: float = 90.0
@export var dodge_speed: float = 220.0
@export var dodge_duration: float = 0.28
@export var dodge_cooldown: float = 0.0
@export var attack_damage: int = 15
@export var attack_duration: float = 0.28
@export var attack_cooldown: float = 0.20
# ─── Stamina (Drova-like) ─────────────────────────────────────
@export var max_stamina: float = 100.0
@export var dodge_stamina_cost: float = 33.0  # ~3 uniki do wyczerpania
@export var stamina_regen_per_sec: float = 40.0  # pełna regeneracja ~2.5s
@export var stamina_regen_delay: float = 0.8  # opóźnienie po użyciu jak w Drova
