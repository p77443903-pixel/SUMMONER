# SUMMONER: Worlds Collide — Development Roadmap

## Sprint 1 — 5-Champion × 5-Arena Battle Foundation (Completed — `v0.4.0`)
- [x] Modular `CHAMPIONS` (Aurelius, Vesper, Kurogane, Vance, Renji) & `ARENAS` (Heaven Kingdom, Dark Haunted World, Shadow Guild, Military Forest, Ancient Temple) registries
- [x] Reserved `hell_realm` 6th sub-dimension slot/hook inside `ArenaRegistry` & `ArenaManager`
- [x] Shared `Fighter` base class (ready for Sprint 3 AI Rival Champions), `PlayerFighter`, `FighterProjectile`, and distinct 3D silhouettes/weapons for all 5 Champions
- [x] Dark anime glassmorphism **SUMMON GATE** lobby with live 3D background preview and **Native Affinity (+10% Power)** / **Cross-Realm Challenge (+50% Bonus Rewards)** banner
- [x] Mobile `BattleHUD` (`ATK`, `DASH` + cooldown, `JUMP`, space reserved for 3 Sprint 2 skills, `LOBBY`, `RESET`, `SFX: ON/OFF`)
- [x] 3 realm-themed enemy mobs per arena using telegraphed red-ring AI FSM + **`REALM CONQUERED`** victory modal
- [x] Verified `25/25` automated tests, 7 OpenGL renders, and manifest-fixed Android debug APK

## Sprint 2 — Active Skills & Ultimates (Completed — `v0.5.0`)
- [x] Populated the 3 reserved right-side skill slots (`S1`, `S2`, `ULT`) with radial cooldown `SkillButton` widgets for all 5 Champions
- [x] Implemented all 15 signature abilities with distinct 3D VFX, 7 new procedural SFX WAVs (16 total), cooldowns, and reusable status hooks (`AbilityExecutor`)
- [x] Fixed third-person camera clipping via explicit raycast pull-in + added `trigger_shake()`
- [x] Polished `SummonGateLobby` (clean `B. CHOOSE YOUR ARENA` header + S1/S2/ULT names in info bar)
- [x] Verified `25/25` Sprint 1 + `47/47` Sprint 2 automated tests and inspected 5 OpenGL renders

## Sprint 3 — AI Rival Champions & Shrinking Zone (Completed — `v0.11.0`)
- [x] AI Rival Champions reusing the shared `Fighter` controller (PvPvE skirmishes, chase/strafe/dash AI, melee + ranged kits, floating name tags)
- [x] Dynamic shrinking dimensional safe zone ring + elimination feed (rival elimination toast + victory gate, `v0.7.0`–`v0.11.0`)

## Sprint 4 — Hell Realm Sub-Dimension
- [ ] Activate the reserved `hell_realm` slot with lava/obsidian arena layout & hazards

## Sprint 5 — Demon Lord & Release Polish
- [ ] Multi-phase **Demon Lord** boss encounter inside Hell Realm
- [ ] Persistent save/progression system (unlocked rewards, gold; settings persistence shipped in `v0.11.0`), Android hardware profiling & Play Store AAB release
