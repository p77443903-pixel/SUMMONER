# SUMMONER

An anime-inspired 3D fantasy action RPG built with **Godot 4.8** and **GDScript**, targeting **Android** first.

## Milestone 1 — Playable 3D Prototype
- **3D Test Arena**: Circular fantasy sandstone courtyard with glowing cyan/gold rune rings, 8 crystal pillars, 3 stepped jump platforms, floating sky crystals, and cel-shaded lighting.
- **Third-Person Character**: Stylized cel-shaded Summoner with procedural locomotion, scarf bob, jump squash/stretch, rune blade, and slash arc VFX.
- **Smooth Camera Follow**: `SpringArm3D` third-person orbit camera with pitch clamping, collision avoidance, keyboard/mouse orbit, and simultaneous multi-touch right-side look.
- **Movement & Combat**: Camera-relative walk/run, jump with coyote time & jump buffer, melee attack with active hitbox gating, single-hit deduplication, knockback, and hit-flash feedback.
- **Health System & Enemy AI**: Reusable `HealthComponent` / `Hitbox` / `Hurtbox` architecture powering both the Player and the **Corrupted Sentinel** FSM enemy (`IDLE`, `CHASE`, `TELEGRAPH`, `ATTACK`, `RECOVER`, `STAGGER`, `DEAD`).
- **Mobile-Friendly HUD**: Real HP bars, state labels, multi-touch virtual joystick, `RUN` toggle, `JUMP`, `ATK`, and `RESET` controls.

## Controls

| Action | Android Touch | Desktop Test |
| --- | --- | --- |
| Move | Left virtual joystick | `W` `A` `S` `D` / Arrows |
| Run | `RUN` toggle button | Hold `Shift` |
| Jump | `JUMP` button | `Space` |
| Melee Attack | `ATK` button | `Left Click` / `F` / `J` |
| Camera Orbit | Drag right side of screen | Right-click drag / `Q` & `E` |
| Reset Arena | `RESET` button | `R` |

## Documentation
- [GDD.md](GDD.md) — Game design pillars, controls, Milestone 1 scope
- [TECHNICAL_ARCHITECTURE.md](TECHNICAL_ARCHITECTURE.md) — Scene tree, collision matrix, components, test strategy
- [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md) — 5-milestone roadmap
- [PROGRESS_LOG.md](PROGRESS_LOG.md) — Session logs, test results, bug fixes

## Running Automated Tests
```bash
godot4 --headless --path . --import --quit
godot4 --headless --path . -s res://tests/test_milestone1.gd
```

## Installing on Android
Download the latest debug APK from the repository's **Releases** page (when published), allow *Install unknown apps* for your browser/file manager, and install `SUMMONER-milestone1-debug.apk`.
