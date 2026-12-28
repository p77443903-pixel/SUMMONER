# SUMMONER: Worlds Collide

An anime-inspired 3D Action RPG / PvPvE Arena game built with **Godot 4.8** and **GDScript**, targeting **Android** first.

## Current Release — 400m × 400m Complete Battle Royale World Upgrade (`v0.8.0-world-upgrade`)
Native Godot 4.8 Android upgrade transforming all 5 arenas into **`400m × 400m` battle royale worlds** with 7 named POIs per realm, outer settlements & road networks, enterable buildings, climbable hills, distinct **arena-specific enemy ecosystems + unique Bosses** (9 enemies/realm), **6 loot container types & weapon inventory** (5 rarities, medkits, grenades), **interactive environmental traps** affecting both players and enemies, **23 SFX + 5 looping realm ambience beds**, live corner **`BattleMinimap`**, zoomable/pannable full-screen **`TacticalMapOverlay` (`M`)**, Playzone event banners, and lightweight living **wildlife**.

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
| Graphics / Audio / Reset / Lobby | Top-right utility buttons | `R` (Reset) / Click |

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
```

## Installing on Android
Download `SUMMONER-worlds-collide-v08-debug.apk` from the repository's **Releases** page (`v0.8.0-world-upgrade`). If you installed an earlier CI build, uninstall it first (CI generates a fresh debug keystore per run), enable *Install unknown apps*, and install directly.
