# SUMMONER — Technical Architecture

## 1. Engine & Renderer Configuration
- **Godot Version**: `4.8.stable.official`
- **Language**: Typed GDScript (strict type annotations where practical).
- **Renderer**: `gl_compatibility` (ensures reliable OpenGL ES 3.0 execution across wide Android hardware and software rendering verification in headless/Xvfb CI environments).
- **Viewport**: `1280x720`, stretch mode `canvas_items`, aspect `expand`, handheld orientation `landscape`.

## 2. Directory Layout
```text
SUMMONER/
├── GDD.md
├── TECHNICAL_ARCHITECTURE.md
├── DEVELOPMENT_ROADMAP.md
├── PROGRESS_LOG.md
├── project.godot
├── icon.svg
├── assets/
│   └── shaders/
│       └── toon_cel.gdshader          # Custom cel/toon spatial shader with rim light
├── components/
│   ├── health_component.gd            # Reusable HP, i-frames, damage/heal/death signals
│   └── hitbox_hurtbox/
│       ├── hitbox.gd                  # Reusable melee/projectile damage emitter (Area3D)
│       └── hurtbox.gd                 # Reusable damage receiver bridged to HealthComponent
├── entities/
│   ├── player/
│   │   ├── player.gd                  # Third-person controller, jump buffer, melee attack
│   │   └── player.tscn                # Stylized anime summoner + visual rig + combat areas
│   └── enemies/
│       └── sentinel/
│           ├── sentinel_enemy.gd      # FSM AI (IDLE/CHASE/TELEGRAPH/ATTACK/RECOVER/STAGGER/DEAD)
│           └── sentinel_enemy.tscn    # Stylized corrupted construct + visuals + combat areas
├── scenes/
│   ├── arenas/
│   │   └── test_arena.tscn            # Fantasy rune courtyard with jump platforms & pillars
│   ├── camera/
│   │   ├── third_person_camera.gd     # Smooth follow, SpringArm3D orbit, touch/mouse drag
│   │   └── third_person_camera.tscn
│   └── main/
│       ├── main.gd                    # Wiring arena, player, enemy, camera, HUD & arena reset
│       └── main.tscn                  # Project entry point
├── ui/
│   ├── hud.gd                         # Real HP bars, enemy HP bar, functional touch buttons
│   ├── hud.tscn                       # Mobile-friendly anchor-based UI
│   └── virtual_joystick.gd            # Multi-touch + mouse-testable virtual thumbstick
└── tests/
    └── test_milestone1.gd             # Automated headless verification suite (SceneTree script)
```

## 3. Physics Collision Layer Matrix
Strict separation prevents accidental friendly fire or self-hits:

| Bit | Value | Name | Collides With / Monitors |
| --- | ---: | --- | --- |
| 1 | `1` | `World` | Environment static bodies (floor, platforms, pillars) |
| 2 | `2` | `Player` | Body masks `World (1) | Enemy (4)` |
| 3 | `4` | `Enemy` | Body masks `World (1) | Player (2)` |
| 4 | `8` | `PlayerAttack` | Hitbox masks `EnemyHurtbox (64)` |
| 5 | `16` | `EnemyAttack` | Hitbox masks `PlayerHurtbox (32)` |
| 6 | `32` | `PlayerHurtbox` | Hurtbox masks `EnemyAttack (16)` |
| 7 | `64` | `EnemyHurtbox` | Hurtbox masks `PlayerAttack (8)` |

## 4. Reusable Component Contracts

### `HealthComponent` (`Node`)
- Exports: `max_health: float`, `invulnerability_duration: float`
- Properties: `current_health: float`, `is_dead: bool`, `is_invulnerable: bool`
- Methods: `take_damage(amount: float, source_position: Vector3 = Vector3.ZERO) -> bool`, `heal(amount: float) -> void`, `reset_health() -> void`
- Signals: `health_changed(current: float, maximum: float)`, `damaged(amount: float, source_position: Vector3)`, `died()`

### `Hitbox` (`Area3D`) & `Hurtbox` (`Area3D`)
- `Hitbox` carries `damage`, `knockback_force`, `active`, and per-swing deduplication (`_hit_hurtboxes`) so a single melee swing hits each target **at most once**.
- Calling `set_active(true)` clears the hit cache and enables `monitoring`.
- `Hurtbox` forwards incoming hits to its wired `HealthComponent` and emits `hit_received(damage, knockback_vector, source_position)` so entities react with knockback, stagger, and hit-flash without tight coupling.

## 5. Third-Person Controller & Camera Architecture
- **Input Decoupling**: `Player` accepts both engine input actions (`move_*`, `jump`, `run`, `attack`) AND explicit mobile HUD state (`set_virtual_move()`, `set_run_toggled()`, `trigger_jump()`, `trigger_attack()`). Both paths flow through identical physics logic.
- **Camera-Relative Movement**: Movement direction is projected onto the XZ plane using the camera pivot's `yaw` basis.
- **Game Feel**: Coyote time (`0.12s`), jump buffer (`0.12s`), smooth acceleration/deceleration, attack cooldown with active hitbox window (`0.08s`–`0.24s`), procedural weapon swing + slash arc mesh.
- **Camera**: `ThirdPersonCamera` follows player target position using exponential smoothing, orbits via `yaw`/`pitch` clamped between `-55°` and `+20°`, prevents clipping via `SpringArm3D`, and tracks a dedicated touch finger index so left-thumb joystick and right-thumb camera look operate simultaneously on Android.

## 6. Enemy AI State Machine (`SentinelEnemy`)
States: `IDLE` → `CHASE` → `TELEGRAPH` → `ATTACK` → `RECOVER` → (`CHASE` / `IDLE`).
Interrupt states: `STAGGER` (triggered on hit, brief pause + knockback + flash), `DEAD` (disables collision/hurtbox/hitbox and fades core emission).
- `TELEGRAPH`: Visual glow intensifies to bright warning crimson/white before the swing so mobile players can dodge or jump away.
- All ranges, speeds, cooldowns, and damage values are `@export` properties for easy balancing.

## 7. Automated Verification Strategy
Because this environment runs Linux without a physical Android device attached, verification combines:
1. **Godot Headless Import & Parse Validation**: `godot4 --headless --path SUMMONER --import --quit`
2. **Automated Mechanics Test Suite**: `godot4 --headless --path SUMMONER -s res://tests/test_milestone1.gd` driving real physics ticks to assert:
   - Scene instantiation and node wiring
   - Walking vs running velocity and displacement
   - Jumping vertical impulse and landing recovery
   - Melee attack activation, hitbox hit detection, single-hit-per-swing deduplication, enemy damage, knockback, and stagger
   - Enemy AI transitions (`IDLE` → `CHASE` → `TELEGRAPH` → `ATTACK`) and player HP reduction
   - Invulnerability frames preventing spam damage
   - Death states and clean arena reset restoring HP/positions/AI state
3. **Visual Render Check (Xvfb + OpenGL software driver)**: Captures real rendered frames of the 3D scene if supported by Mesa in this VM.
