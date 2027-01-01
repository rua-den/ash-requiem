extends Resource

@export_group("Shield")
@export var shield_guard_dot: float = 0.55
@export var shield_aim_dot: float = 0.94
@export var shield_bash_start: float = 3.8
@export var shield_bash_distance: float = 3.6
@export var shield_bash_speed: float = 9.0
@export var shield_bash_width: float = 1.05
@export var shield_bash_damage: float = 16.0
@export var shield_recovery_seconds: float = 1.35

@export_group("Hammer")
@export var heavy_slam_start: float = 2.9
@export var heavy_slam_reach: float = 3.55
@export var heavy_slam_damage: float = 23.0
@export var heavy_windup: float = 0.95
@export var heavy_recovery: float = 1.50
@export var boss_slam_reach: float = 4.35
@export var boss_slam_damage: float = 30.0
@export var boss_windup: float = 1.0
@export var boss_recovery: float = 1.60
@export var slam_fan_angle: float = 0.98
@export var slam_gap_angle: float = 0.12
@export var strike_height: float = 1.75
@export var exposed_multiplier: float = 1.40

@export_group("Varkhan rhythm")
@export var varkhan_damage_multiplier: float = 1.15
## Recovery and close-range patience are this share of the elite's.
@export var varkhan_gap_scale: float = 0.75
@export var varkhan_gap_jitter_ticks: int = 8
## Every windup may run this many ticks long; a held swing adds the delay on top.
@export var varkhan_windup_jitter_ticks: int = 10
@export var varkhan_delay_chance: float = 0.30
@export var varkhan_delay_min_ticks: int = 18
@export var varkhan_delay_max_ticks: int = 30
## A bell sweep that sometimes chases the third cut.
@export var varkhan_followup_chance: float = 0.35
@export var varkhan_followup_windup: float = 0.70

@export_group("Foundry")
@export var demo_warning_ticks: int = 36
@export var demo_hot_ticks: int = 24
@export var demo_cooldown_ticks: int = 24
@export var live_warning_ticks: int = 45
@export var live_hot_ticks: int = 24
@export var live_cooldown_ticks: int = 75
@export var hazard_damage: float = 18.0
@export var hazard_floor_tolerance: float = 1.30
