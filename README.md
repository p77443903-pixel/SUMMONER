# SUMMONER

An anime-inspired 3D fantasy action RPG built with **Godot 4.8** and **GDScript**, targeting **Android** first.

## Current Release — Milestone 2: 3D World Exploration Upgrade (`v0.2.0`)
Explore a seamless, stylized five-region fantasy island surrounded by animated ocean waves:
- **Ancient Forest**: Spawn overlook, layered fantasy trees, glowing mushrooms, batched grass, Health Orb, and **Forest Grove Seal Chest (1/3)**.
- **Abandoned Village**: Walk-in ruined cottages, stone well, **walkable wooden bridge** over a creek ravine, and hidden loot chest.
- **Demon Territory**: Dark obsidian-crimson biome, twisted corrupted trees with ember buds, **Demon Shrine**, 3 balanced **Sentinel** spawns, and **Demon Shrine Seal (2/3)**.
- **Mountain Region**: Climbable granite ridge, alpine conifers, summit vista crystal, and **Mountain Summit Seal Chest (3/3)**.
- **Ancient Temple**: Monumental colonnade, **interactive locked Temple Gate** (unlocks with all 3 Ancient Seals), and inner **Boss Sanctum**.

## Controls

| Action | Android Touch | Desktop Test |
| --- | --- | --- |
| Move | Left virtual joystick | `W` `A` `S` `D` / Arrows |
| Run | `RUN` toggle button | Hold `Shift` |
| Jump | `JUMP` button | `Space` |
| Melee Attack | `ATK` button | `Left Click` / `F` / `J` |
| Interact | Contextual `INTERACT` button | `X` / `Enter` |
| Camera Orbit | Drag right side of screen | Right-click drag / `Q` & `E` |
| Safe Respawn | `RESPAWN` button | Auto below `y = -4.5` |
| Graphics Preset | `GFX: LOW / MED / HIGH` | Click button |
| Reset World | `RESET` button | `R` |

## Documentation
- [GDD.md](GDD.md) — World design, controls, pillars, and scope
- [TECHNICAL_ARCHITECTURE.md](TECHNICAL_ARCHITECTURE.md) — Modules, physics layers, grounding, Android optimizations
- [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md) — Full 5-milestone roadmap
- [PROGRESS_LOG.md](PROGRESS_LOG.md) — Session logs, test results, bug fixes, known limitations

## Running Automated Tests
```bash
godot4 --headless --path . --import --quit
godot4 --headless --path . -s res://tests/test_milestone2.gd
```

## Installing on Android
Download `SUMMONER-milestone2-debug.apk` from the repository's **Releases** page (`v0.2.0-milestone2`), enable *Install unknown apps*, and install directly.
