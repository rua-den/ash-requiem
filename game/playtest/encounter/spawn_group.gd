class_name AshSpawnGroup
extends Resource
## One batch of enemies inside a wave. `kind` is resolved by the arena (grunt, caster, elite).

enum Trigger { WAVE_START, PREVIOUS_DOWN, REINFORCE }

@export var kind: StringName = &"grunt"
@export var count := 1
## Seconds after the trigger before the first enemy appears.
@export var delay := 0.0
## Seconds between enemies of this group.
@export var stagger := 0.0
## WAVE_START: timer starts with the wave. PREVIOUS_DOWN: starts once earlier groups are spawned and nothing is alive.
## REINFORCE: like PREVIOUS_DOWN, but starts as soon as at most `alive_at_most` enemies are left.
@export var trigger: Trigger = Trigger.WAVE_START
@export var alive_at_most := 0
