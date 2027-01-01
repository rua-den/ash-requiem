class_name AshR2ReaveTuning
extends Resource
## PROVISIONAL, measured G2 trial; no global enemy or grapple tuning.

@export_range(1, 3) var max_targets: int = 3
@export_range(0.1, 1.25, 0.05) var max_distance_m: float = 1.25
@export_range(1, 12) var motion_ticks: int = 12
