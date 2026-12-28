# SUMMONER — Development Roadmap

## Milestone 1 — Playable 3D Prototype Core (Completed)
- [x] Godot 4.8 project structure, cel/toon shader, third-person character, camera, walk/run/jump, melee combat, `HealthComponent`, `SentinelEnemy` AI, mobile HUD, 34/34 headless tests, Android debug APK (`v0.1.0-milestone1`).

## Milestone 2 — 3D World Exploration Upgrade (Completed)
- [x] Continuous procedural fantasy island terrain (`IslandTerrain`) with vertex-colored biome blending & trimesh collision
- [x] Five connected regions: **Ancient Forest**, **Abandoned Village**, **Demon Territory**, **Mountain Region**, **Ancient Temple**
- [x] Reusable environment prop library (forest/alpine/corrupted trees, rock styles, bushes, walk-in ruined houses, wooden bridge, Demon Shrine, Ancient Temple)
- [x] Interaction system (`Interactable` base, `CollectibleItem`, `HealthPickup`, `TreasureChest`, locked `TempleGate` requiring 3 Ancient Seals)
- [x] Exploration system (region discovery toasts, `AREAS X/5 | SEALS X/3 | SHARDS X`, coordinates, lightweight `_draw()` minimap, world boundary, fall/stuck respawn)
- [x] Relocated primary `SentinelEnemy` into Demon Territory + 2 balanced additional spawns (`EnemySpawner` + dynamic nearest-enemy HP bar)
- [x] Android optimization (shared `PropMaterials`, `MultiMeshInstance3D` grass, `visibility_range_end` culling, real `GFX: LOW/MED/HIGH` scalability toggle)
- [x] Automated Milestone 2 verification suite (`36/36 passed`) & 5-region OpenGL visual inspection

## Milestone 3 — Asset Pipeline & Anime Character Upgrade
- [ ] Install/configure Blender 4.0.2 headless `bpy` pipeline for rigged anime Summoner, Sentinel, and prop `.glb` models
- [ ] Add `AnimationTree` skeletal locomotion & attack animations
- [ ] Add combat/exploration VFX (slash ribbons, hit sparks, embers, discovery chime aura) and audio SFX/ambience

## Milestone 4 — Combat Depth & Core Summoning System
- [ ] 3-hit melee combo chain, dodge roll with i-frames, target lock-on toggle, floating damage numbers
- [ ] Spirit energy / mana resource & reusable `SummonBase` companion AI
- [ ] First playable Spirit Summon & mobile quick-command wheel

## Milestone 5 — Boss Encounter, Save System & Release
- [ ] Multi-phase Boss encounter inside the unsealed Ancient Temple **Boss Sanctum**
- [ ] Persistent save/load (`ConfigFile` / JSON) for exploration, seals, chests, and graphics settings
- [ ] Hardware profiling on target Android devices & signed Play Store AAB release pipeline
