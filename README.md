# SUMMONER: Worlds Collide

An anime-inspired 3D Action RPG / PvPvE Arena game built with **Godot 4.8** and **GDScript**, targeting **Android** first.

## Current Release — Sprint 1 (`v0.4.0-sprint1`)
A modular **5-Champion × 5-Arena** battle foundation with the dark anime glassmorphism **SUMMON GATE** lobby, live affinity bonuses, ranged & melee combat, and realm-themed enemy mobs.

### Playable Champions (`data/champion_registry.gd`)
| Champion | Class | Role | Home Realm | HP | Weapon & Attack |
| --- | --- | --- | --- | --- | --- |
| **Aurelius** | GOD | Tank/Support | Heaven Kingdom | 140 | Golden Sunfire Greatsword & Aegis Shield (wide melee cleave) |
| **Vesper** | GHOST | Spirit Disruptor | Dark Haunted World | 95 | Purple Phantom Scythe & Soul Lantern (mid-range spectral arc) |
| **Kurogane** | ASSASSIN | High-Mobility Flanker | Shadow Guild | 100 | Twin Neon-Green Poison Daggers (rapid close-range twin slash) |
| **Vance** | SOLDIER | Ranged Tactical DPS | Military Forest | 110 | Tactical Assault Rifle (fast energy/ballistic bullets + muzzle flash) |
| **Renji** | MARTIAL ARTIST | Close-Quarters Brawler | Ancient Temple | 120 | Jade Dragon Staff (fast staff combo sweep) |

### Selectable Dimensional Arenas (`data/arena_registry.gd`)
- **Heaven Kingdom** (Native: Aurelius) — floating marble & gold platform, rune rings, floating crystal pillars, celestial sky
- **Dark Haunted World** (Native: Vesper) — foggy dark stone graveyard, dead trees, glowing spectral gravestones
- **Shadow Guild** (Native: Kurogane) — moonlit slate rooftop courtyard, ninja keep pillars, crimson lanterns
- **Military Forest** (Native: Vance) — tactical clearing, sandbag bunkers, pine trees, stone cover crates
- **Ancient Temple** (Native: Renji) — warm dusk stone courtyard, pagoda pillars, glowing amber/jade braziers
- *Reserved Slot*: `hell_realm` (6th sub-dimension hook for Sprint 4)

### Matchup System
- **Native Affinity** (Champion's home realm = selected arena): Gold badge `NATIVE AFFINITY (+10% Power)` and **+10% attack damage** in-match.
- **Cross-Realm Challenge** (different arena): Cyan/purple badge `CROSS-REALM CHALLENGE (+50% Bonus Rewards)`.

## Controls
| Action | Android Touch | Desktop Test |
| --- | --- | --- |
| Move | Left virtual joystick | `W` `A` `S` `D` / Arrows |
| Attack | `ATK` button | `Left Click` / `F` / `J` |
| Dash | `DASH` button | `Shift` / `K` |
| Jump | `JUMP` button | `Space` |
| Camera Orbit | Drag right side of screen | Right-click drag / `Q` & `E` |
| Reset Match | `RESET` button | `R` |
| Audio Toggle | `SFX: ON / OFF` | Click button |
| Lobby | `LOBBY` button | Click button |

Defeating all 3 realm-themed enemy mobs triggers the **`REALM CONQUERED`** victory modal (`PLAY AGAIN` / `RETURN TO LOBBY`).

## Documentation
- [GDD.md](GDD.md) — Game design & Sprint 1 Worlds Collide overview
- [TECHNICAL_ARCHITECTURE.md](TECHNICAL_ARCHITECTURE.md) — Architecture, registries, fighter base class, Android export notes
- [DEVELOPMENT_ROADMAP.md](DEVELOPMENT_ROADMAP.md) — Sprint roadmap (Sprints 1–5) & Milestone 1–3 history
- [PROGRESS_LOG.md](PROGRESS_LOG.md) — Session logs, test results, bug fixes, known limitations

## Running Automated Tests
```bash
godot4 --headless --path . --import --quit
godot4 --headless --path . -s res://tests/test_worlds_collide_s1.gd
```

## Installing on Android
Download `SUMMONER-worlds-collide-s1-debug.apk` from the repository's **Releases** page (`v0.4.0-sprint1`). If you installed an earlier CI build, uninstall it first (CI generates a fresh debug keystore per run), enable *Install unknown apps*, and install directly.
