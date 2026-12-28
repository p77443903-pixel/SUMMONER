# SUMMONER — Development Roadmap

## Milestone 1 — Playable 3D Prototype Core (Completed)
- [x] Godot 4.8 project structure, cel/toon shader, third-person character, camera, walk/run/jump, melee combat, `HealthComponent`, `SentinelEnemy` AI, mobile HUD, `34/34` headless tests, Android debug APK (`v0.1.0-milestone1`).

## Milestone 2 — 3D World Exploration Upgrade (Completed)
- [x] Continuous procedural 5-region fantasy island (`IslandTerrain` + `IslandWorld`), props library, wooden bridge, Demon Shrine, climbable mountain vista, Ancient Temple with locked `TempleGate`, chests/seals/health orbs, minimap, discovery toasts, Android optimization, `36/36` tests, manifest authority fix (`v0.2.1-milestone2`).

## Milestone 3 — Asset Pipeline, Animations, VFX & Audio (Completed)
- [x] Installed **Blender 4.0.2** headless pipeline (`tools/blender/` + `.gdignore` keeping source `.blend` files out of Godot/CI imports)
- [x] Authored & exported rigged **`summoner.glb`** (157 KB, 38 meshes, `Idle`/`Walk`/`Run`/`Jump`/`Attack`) and **`sentinel.glb`** (91 KB, 24 meshes, `Idle`/`Chase`/`Telegraph`/`Attack`/`Stagger`/`Death`)
- [x] Built `RigToonApplier` converting imported glTF materials to PI-normalized `toon_cel.gdshader` with hit-flash and Sentinel Core glow telegraph
- [x] Replaced primitive meshes in `player.tscn` and `sentinel_enemy.tscn` with skeletal `AnimationPlayer`-driven rigs
- [x] Synthesized 9 lightweight procedural WAV SFX streams (260 KB total) + pooled `AudioManager` + functional **`SFX: ON/OFF`** HUD toggle
- [x] Added `VFXManager` (`CPUParticles3D` hit sparks, heal/seal bursts, sprint dust puffs, Demon Shrine rising crimson embers, floating `Label3D` damage numbers)
- [x] Verified `36/36` Milestone 2 regressions + `25/25` Milestone 3 tests (`61/61` total) + close-up OpenGL visual renders

## Milestone 4 — Combat Depth & Core Summoning System (Next)
- [ ] 3-hit melee combo chain with input buffering & dodge roll with i-frames
- [ ] Target lock-on toggle for mobile camera ergonomics
- [ ] Spirit energy / mana resource & reusable `SummonBase` companion AI
- [ ] First playable Spirit Summon & mobile quick-command wheel

## Milestone 5 — Boss Encounter, Save System & Release
- [ ] Multi-phase Boss encounter inside the unsealed Ancient Temple **Boss Sanctum**
- [ ] Persistent save/load (`ConfigFile` / JSON) for exploration, seals, chests, audio & graphics settings
- [ ] Hardware profiling on target Android devices & signed Play Store AAB release pipeline
