# SUMMONER: Worlds Collide

An anime-inspired 3D Action RPG / PvPvE Arena game built with **Godot 4.8** and **GDScript**, targeting **Android** first.

## Current Release — Realistic Game Feel & Credibility Pass (`v0.9.0-realism-feel`)
Applied the attached `realistic-game` diagnostic & credibility workflow on top of the **400m × 400m Godot 4.8 Android** build:
- **3-step cel shading & material separation** (`assets/shaders/toon_cel.gdshader` + `ArenaBuilder.toon()`): matte stone/roads vs. sharp gleaming gold/metal trim vs. glossy glowing crystal energy.
- **Non-psychic LOS AI perception, memory & `SEARCH` state** (`SentinelEnemy`): throttled Layer-1 raycast line-of-sight, stealth awareness, `last_known_pos` tracking, look-around search, and clean return to `IDLE`. Fair radar detection respects LOS & alert state.
- **Physical weight, grounded contact shadows & clean interruption** (`Fighter` + `SentinelEnemy`): raycasted contact shadows beneath jumps, landing squash + dust + pitch-scaled thud, hit-contact camera punch, and immediate melee/hitbox cancellation on `DASH`.
- **Accessibility & mute-safe feedback**: **`MTN: FULL / LOW`** reduced-motion toggle (`ThirdPersonCamera.reduced_motion`) + red screen-edge incoming damage rim flash (`HitVignette`).

### Playable Champions & Ability Kits (`data/champion_registry.gd` + `systems/ability_executor.gd`)
| Champion | Class | Home Realm | HP | S1 | S2 | ULT |
| --- | --- | --- | --- | --- | --- | --- |
| **Aurelius** | GOD | Heaven Kingdom | 140 | Heavenly Smite (6s) | Guardian Bulwark (8s) | Wrath of Heavens (18s) |
| **Vesper** | GHOST | Dark Haunted World | 95 | Curse Tether (6s) | Haunting Illusion (9s) | Nether Realm Domain (18s) |
| **Kurogane** | ASSASSIN | Shadow Guild | 100 | Smoke Bomb (7s) | Trap Wire (8s) | Executioner's Blitz (16s) |
| **Vance** | SOLDIER | Military Forest | 110 | Frag Grenade (6s) | Resupply Box (10s) | Artillery Strike (18s) |
| **Renji** | MARTIAL ARTIST | Ancient Temple | 120 | Palm Blast (5s) | Counterstance (7s) | Dragon Ascension (16s) |

### Controls
| Action | Android Touch | Desktop Test |
| --- | --- | --- |
| Move | Left virtual joystick | `W` `A` `S` `D` / Arrows |
| Attack | `ATK` button | `Left Click` / `F` / `J` |
| Dash | `DASH` button | `Shift` / `K` |
| Jump | `JUMP` button | `Space` |
| Active Skill 1 / 2 / ULT | `S1` / `S2` / `ULT` | `1` / `2` / `3` (`U`/`I`/`O`) |
| Interact / Open Chest | `[ OPEN CHEST ]` | `X` / `Enter` |
| Full Tactical Map | Tap Corner Minimap | `M` |
| Swap Weapon / Medkit / Grenade | Inventory Bar buttons | Click button |
| Camera Orbit | Drag right side of screen | Right-click drag / `Q` & `E` |
| Motion / Graphics / Audio / Reset / Lobby | Top-right utility buttons | `R` (Reset) / Click |

## Documentation
- [GDD.md](GDD.md) — Game design & Worlds Collide overview
- [TECHNICAL_ARCHITECTURE.md](TECHNICAL_ARCHITECTURE.md) — Registries, AbilityExecutor, Fighter/Sentinel status hooks, Android export notes
- [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md) — Sprint roadmap (Sprints 1–5) & Milestone 1–3 history
- [PROGRESS_LOG.md](PROGRESS_LOG.md) — Session logs, test results, bug fixes, known limitations

## Running Automated Tests
```bash
godot4 --headless --path . --import --quit
godot4 --headless --path . -s res://tests/test_worlds_collide_s1.gd
godot4 --headless --path . -s res://tests/test_worlds_collide_s2.gd
godot4 --headless --path . -s res://tests/test_world_upgrade.gd
godot4 --headless --path . -s res://tests/test_realism_feel.gd
```

## Installing on Android
Download `SUMMONER-worlds-collide-v09-debug.apk` from the repository's **Releases** page (`v0.9.0-realism-feel`). If you installed an earlier CI build, uninstall it first (CI generates a fresh debug keystore per run), enable *Install unknown apps*, and install directly.
