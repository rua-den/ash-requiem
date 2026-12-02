# Architecture Boundaries — ASH REQUIEM Combat Lab v1

**Status:** protected boundary document

This is not a final class diagram. It defines separations that prevent the combat prototype from turning into a coupled demo or speculative framework. P1 ADRs may refine concrete implementations without weakening these boundaries.

## 1. Architectural priorities

In order:

1. deterministic, inspectable combat behavior;
2. fast tuning and repeatable tests;
3. clear ownership of state;
4. model/animation/art replaceability;
5. small feature-local changes;
6. adequate performance for the vertical slice;
7. reuse only where proven by more than one current use.

Generic engine design, plugin extraction, maximal abstraction, and future-game reuse are not priorities.

## 2. Proposed production layout

```text
res://
├── game/
│   ├── player/
│   │   ├── player.tscn
│   │   ├── player_input.gd
│   │   ├── player_motor.gd
│   │   ├── player_action_controller.gd
│   │   ├── player_targeting.gd
│   │   └── player_animation_driver.gd
│   ├── enemies/
│   │   ├── common/
│   │   ├── melee_grunt/
│   │   ├── second_archetype/
│   │   └── elite/
│   ├── combat/
│   │   ├── combat_action.gd
│   │   ├── action_runner.gd
│   │   ├── hitbox.gd
│   │   ├── hurtbox.gd
│   │   ├── hit_payload.gd
│   │   ├── attack_instance.gd
│   │   ├── combat_clock.gd
│   │   └── style/
│   ├── camera/
│   │   └── combat_camera.gd
│   ├── presentation/
│   │   ├── hit_feedback.gd
│   │   ├── camera_impulse.gd
│   │   └── combat_vfx/
│   ├── arena/
│   └── ui/
├── tests/
│   ├── unit/
│   ├── integration/
│   ├── scenarios/
│   └── fixtures/
├── spikes/
│   ├── camera/
│   ├── targeting/
│   ├── one_hit/
│   └── issen/
└── debug/
```

The exact paths may change through an ADR or a feature-local improvement. The responsibility boundaries below remain mandatory.

## 3. Player composition root

`player.tscn` composes collaborating nodes/components. It must not contain a single script that owns raw input, movement, targeting, animation, attacks, damage, UI, currency, and camera.

Required responsibility split:

### Input collector

Owns:

- raw input mapping;
- timestamped press/release/held intent;
- directional intent and device source;
- bounded buffering and consumption.

Does not own:

- player movement;
- action legality;
- animation;
- target selection;
- damage.

### Player motor

Owns:

- physical movement;
- grounding/gravity;
- collision-safe displacement;
- facing application;
- accepted attack-motion requests.

Does not own:

- input polling;
- combo decisions;
- hit detection;
- animation-state authority.

### Action controller / runner

Owns:

- current combat action;
- startup, active, recovery, and interruption state;
- input consumption;
- authored follow-ups and cancels;
- action-instance lifecycle;
- state cleanup.

Does not own:

- raw input polling;
- camera movement;
- target candidate discovery;
- visual animation as state authority.

### Target selector

Owns:

- candidate discovery;
- scoring;
- persistence/hysteresis;
- invalidation;
- optional hard-lock state;
- debug score explanation.

Does not own:

- attack execution;
- enemy AI;
- camera policy beyond target/framing signals.

### Animation driver

Owns:

- binding logical action state to visual clips/tree parameters;
- normalized action-time presentation;
- locomotion blend presentation;
- model-specific adapters.

Does not own:

- authoritative combat transitions;
- damage timing by relying solely on animation-complete callbacks;
- input decisions.

## 4. CombatAction data contract

A production action is data-driven and validated. The resource may include:

- stable action ID;
- animation binding key;
- startup/active/recovery durations or normalized intervals;
- hit-query windows;
- input queue window;
- allowed follow-ups;
- cancel windows and destinations;
- turn/steer window and maximum correction;
- movement curve or authored displacement request;
- target requirements;
- grounded/airborne source and destination rules;
- damage, poise/posture, hitstun, launch, knockback, hitstop, and style event data;
- tags and eligibility rules;
- multi-hit declaration and reset behavior.

Action resources do not execute themselves. The runner interprets validated data.

Do not add a field for a hypothetical future system unless a current feature needs it. Schema changes require tests and migration of current fixtures.

## 5. Authoritative clocks

Combat uses explicit clocks:

- simulation time for action and enemy attack windows;
- input timestamps that continue to be collected during local hitstop;
- local action/animation pause state for hitstop participants;
- real/process time only for non-gameplay UI when appropriate.

Forbidden as production authority:

- rendered frame numbers;
- animation-finished signals alone;
- global `Engine.time_scale` for ordinary hitstop;
- wall-clock time that varies with pause or machine speed.

## 6. Hit architecture

Every attack execution creates an `attack_instance_id`.

A hit flow is conceptually:

```text
Action active window
→ swept query / accepted hit query
→ candidate Hurtbox
→ filters and eligibility
→ per-instance hit registry
→ immutable HitPayload / result
→ receiver state transition
→ presentation events
```

Rules:

- one normal hurtbox is damaged at most once per attack instance;
- multi-hit actions declare their reset/keying policy explicitly;
- hit logic is correct without VFX, sound, camera shake, or rumble;
- team/faction and dead/disabled filters are centralized or consistently shared;
- hit queries and accepted contacts are visible in debug mode;
- gameplay damage is not triggered directly from arbitrary animation callbacks.

## 7. Enemy architecture

Enemy production code separates:

- decision/AI state;
- navigation and physical motor;
- authored attack definitions;
- action execution;
- health/posture/reaction state;
- precision-defense eligibility;
- presentation.

Multi-enemy pressure uses a bounded coordination mechanism such as attack tokens, slots, or an ADR-approved alternative. The coordination system must not make individual AI depend on scene-tree search order.

## 8. Presentation boundary

Presentation subscribes to resolved combat events. It may request:

- impact VFX;
- sound;
- camera impulse;
- rumble;
- trails;
- flashes;
- UI/style feedback.

Presentation may not decide whether a hit occurred, whether damage applies, or whether an Issen was valid.

All core scenarios must run with presentation disabled.

## 9. Camera boundary

The camera follows the accepted camera ADR and consumes high-level signals such as:

- player anchor;
- current target or relevant target group;
- airborne height/context;
- arena bounds;
- temporary presentation impulse.

It does not read private fields from the player controller. It does not determine combat targets. Camera impulse is additive and bounded, not a replacement for stable framing.

## 10. Spike isolation

- All P1 exploratory code lives under `spikes/`.
- Spike scenes/scripts may use shortcuts clearly marked as disposable.
- Production paths under `game/` may not import, instantiate, preload, or extend anything under `spikes/`.
- P1-F05 records what concepts survive; production code is then written intentionally.
- A validator or test must detect production references to `res://spikes/`.

## 11. Dependency direction

Preferred direction:

```text
input/data → combat domain → actor adapters → presentation/UI
```

Avoid:

- domain code reaching into UI;
- action resources reaching into scene nodes;
- player code searching arbitrary enemies each frame outside the target selector;
- enemy code manipulating player animation/UI directly;
- circular signals that obscure state ownership;
- hidden autoload access from core combat components.

## 12. Global state policy

Autoloads are reserved for truly project-wide infrastructure such as debug configuration or scene-independent test support, and require explicit justification.

Do not use autoloads/service locators for:

- active player combat state;
- target selection;
- style state;
- enemy attack coordination;
- hit registry;
- soul state for the current encounter.

These belong to scene-owned composition with explicit references or signals.

## 13. GDScript quality rules

- Use typed GDScript for public APIs, stored state, and nontrivial local values where practical.
- Treat parser errors, invalid resources, and engine errors as blockers.
- Keep warnings visible; do not suppress them globally to make checks green.
- Prefer small named functions and data resources over deeply nested match/if trees.
- Avoid magic node paths repeated across scripts; bind explicit children or exported dependencies.
- Public functions and non-obvious timing/state rules require documentation comments.
- Random combat behavior accepts an injected or recorded seed.
- Debug behavior is gated and absent/disabled in release configuration.

## 14. Testing seams

Components must support tests without production art:

- primitive collision and mesh fixtures;
- deterministic input event injection;
- deterministic clock stepping where feasible;
- direct inspection of action state and target scores;
- test hurtboxes with hit counters;
- presentation-disabled mode;
- fixed arena coordinates and enemy seeds.

A component that can only be verified by watching a full game scene should be refactored or accompanied by a justified manual-only criterion.

## 15. Change threshold

An ADR is required when changing:

- authoritative combat timing model;
- action-state ownership;
- camera or targeting model chosen in P1;
- hit-query family or duplicate-hit identity model;
- local hitstop architecture;
- global-state policy;
- spike-to-production boundary;
- core directory/responsibility structure in a way that moves state ownership.

Small file moves or refactors that preserve these boundaries need tests and review but not necessarily an ADR.
