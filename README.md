# SUMMONER: Worlds Collide

An anime-inspired 3D Action RPG / PvPvE Arena game built with **Godot 4.8** and **GDScript**, targeting **Android** first.

## Current Release — 220m × 220m Battle Royale Arenas (`v0.7.0-br-arenas`)
Native Godot 4.8 Android upgrade transforming all 5 arenas into **`220m × 220m` anime-inspired tactical battle royale maps** with ~30×30 central hot-drop landmarks, 4 elevated watchtowers, 8–11 walkable ramps & bridges, 2 concealed passages, 6 interactive loot chests, `MultiMesh` bamboo/pine instancing, authoritative shrinking **Playzone**, and `GFX: LOW / MED / HIGH` presets.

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
| Active Skill 1 | `S1` radial button | `1` / `U` |
| Active Skill 2 | `S2` radial button | `2` / `I` |
| Ultimate | `ULT` radial button | `3` / `O` |
| Camera Orbit | Drag right side of screen | Right-click drag / `Q` & `E` |
| Reset Match | `RESET` button | `R` |
| Audio Toggle | `SFX: ON / OFF` | Click button |
| Lobby | `LOBBY` button | Click button |

### Sprint 2 Highlights
- **3 Circular Mobile Skill Buttons** (`ui/skill_button.gd`) arranged cleanly around `ATK`/`DASH`/`JUMP` with live radial sweep + numeric cooldowns and outlined labels for bright/dark arena contrast.
- **7 New Procedural Ability SFX WAVs** (`tools/generate_ability_sfx.py` → `assets/audio/ability_*.wav`, 16 total SFX in `AudioManager`).
- **Camera Anti-Clipping Raycast & Shake** (`scenes/camera/third_person_camera.gd`): pulls forward immediately when obstructed by bunkers/crates/pillars and eases back out smoothly when clear.
- **Lobby Polish** (`ui/summon_gate_lobby.gd`): clean `B. CHOOSE YOUR ARENA` header and selected Champion `S1`/`S2`/`ULT` names in the info bar.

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
godot4 --headless --path . -s res://tests/test_br_arenas.gd
```

## Installing on Android
Download `SUMMONER-worlds-collide-br-debug.apk` from the repository's **Releases** page (`v0.7.0-br-arenas`). If you installed an earlier CI build, uninstall it first (CI generates a fresh debug keystore per run), enable *Install unknown apps*, and install directly.
