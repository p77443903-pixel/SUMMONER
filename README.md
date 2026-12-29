# SUMMONER: Worlds Collide

An anime-inspired 3D Action RPG / PvPvE Arena game built with **Godot 4.8** and **GDScript**, targeting **Android** first.

## Current Release — AI Rival Champions & PvPvE (`v0.11.0-rival-champions`)
Built on top of the **Phase 1 polish (`v0.10.x`)** and **Realistic Game Feel (`v0.9.0`)** passes:
- **AI Rival Champions (`RivalChampion` + `rival_champion.tscn`)**: every arena match spawns 2 rival Champions using the shared `Fighter` controller (distinct from the player, champion stats/weapons, 3D model + floating `RIVAL • NAME` tag). They chase, strafe, dash in/out, melee or fire ranged projectiles, and are hostile to the player Champion **and** nearby realm mobs (PvPvE skirmishes).
- **Elimination feed & victory gate**: defeating a rival emits `rival_defeated`, shows `NAME ELIMINATED • RIVALS LEFT: N` toast + VFX/SFX; victory now requires eliminating all realm mobs **and** both rival Champions. Rivals appear as orange markers on the radar/minimap and respawn on Reset.
- **Rival combat layers**: dedicated Layer 9 `RivalAttack` / Layer 10 `RivalHurtbox` so rivals can damage and be damaged by players and mobs without friendly fire; ranged rivals retune projectiles to `RivalAttack`.
- **Settings persistence (`SaveManager` autoload)**: GFX preset, audio mute + mix volumes, and Reduced Motion persist in `user://summoner_save.cfg` and restore on boot.
- **Phase 1 polish (`v0.10.x`)**: Summoning Ritual intro cinematic, 3D lobby pedestal preview, procedural stone/rune cel detail, ACES glow, gear settings HUD, full-range camera shape-cast fix, persistent Android debug signing.
- **Realistic feel (`v0.9.0`)**: 3-step cel shading/material separation, non-psychic LOS/memory/`SEARCH` AI, grounded contact shadows, landing weight, dash cancel, `MTN: FULL / LOW` reduced-motion toggle and incoming-damage rim flash.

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
godot4 --headless --path . -s res://tests/test_save_persistence.gd
godot4 --headless --path . -s res://tests/test_rival_champions.gd
```

## Installing on Android
Download `SUMMONER-worlds-collide-v11.0-debug.apk` from the repository's **Releases** page (`v0.11.0-rival-champions`), or from the latest green GitHub Actions run's Artifacts. Enable *Install unknown apps* and install directly.
