# SUMMONER: Worlds Collide — Progress Log

## 2026-12-28 — Session 7: 220m × 220m Battle Royale Arenas & Shrinking Playzone (`v0.7.0`)
- Expanded all 5 Dimensional Arenas in Godot 4.8 (native Android — keeping existing `SummonGateLobby`, all 5 Champions, all 15 abilities, and touch controls untouched) to **`220m × 220m`** (`radius = 110.0`).
- Every arena now includes a **~30×30 central hot-drop landmark**, **4 elevated watchtower/rooftop high grounds**, **8–11 interconnected walkable ramps & bridges**, **2 concealed underpass tactical passages**, **6 interactive `ArenaLootChest` pickups (+25 HP)**, batched **`MultiMeshInstance3D`** foliage, and distant skybox landmarks:
  1. **Heaven Kingdom** — *The Celestial Throne* (golden halo, waterfalls, floating kingdoms, celestial bridges, golden dust/feathers).
  2. **Dark Haunted World** — *The Forgotten Bell Tower* (crimson moon, ruined castles, crypt passages, lightning flashes, ground fog planes, blue spirits/ash).
  3. **Shadow Guild** — *The Obsidian Guild Sanctum* (original red-black fortress, pale moon, instanced bamboo forests, rooftop bridges, sakura petals/embers/smoke).
  4. **Military Forest** — *The Abandoned Command Base* (rotating radar dish, 4 watchtowers, 3 abandoned APCs, craters with smoke, instanced 72-pine forest, red beacons).
  5. **Ancient Temple** — *The Jade Dragon Shrine* (original jade/black/gold motif, twin jade waterfalls, mountain silhouettes, instanced bamboo gardens, sunrise particles).
- Built authoritative shared **`PlayzoneManager`** (`systems/playzone_manager.gd`) with configurable phases (`104 → 74 → 48 → 28 → 14m`), grace period, periodic damage outside safe zone, white inner safe ring, cyan-blue energy wall, 8 vertical sky beams, and rim particles.
- Wired live Playzone status pill & real **`GFX: LOW / MED / HIGH`** button (`GraphicsSettings` scaled for 220m draw distances: `far = 210 / 310 / 440m`) inside `BattleHUD`.
- Re-routed Heaven Kingdom & Ancient Temple South bridges onto West/East flanks after visual inspection so South spawn approaches stay unobstructed.
- Verified **`41/41`** (`test_br_arenas.gd`, incl. all **25/25** Champion × Arena matchups) + **`25/25`** Sprint 1 + **`47/47`** Sprint 2 (**`113/113` passing**) and visually inspected all 6 OpenGL 3 renders.

---

## 2026-12-28 — Session 6: Handcrafted "Anime × BGMI" ~65×65 Arenas Upgrade (`v0.6.0`)
- Upgraded all **5 Dimensional Arenas** from basic flat circles into **~65×65 tactical battlegrounds** (`radius = 32.5`) with central high-stakes landmarks, 2+ elevated high-ground platforms/ramps, waist-high cover walls/crates, flanking lanes, dramatic per-realm sun angles/sky/fog, ambient floating particles, and glowing translucent **Playzone Boundary** energy walls.
- Modularized arena geometry cleanly across:
  - `data/arena_registry.gd` (`player_spawn`, `playzone_color`, `sun_rot_x`/`sun_rot_y`, 65m bounds)
  - `world/arena_drifter.gd` (lightweight bob/drift/rotate animator for sky-islands, clouds, crystals, hitodama, lanterns)
  - `world/arena_builder.gd` (shared Playzone energy wall, exact flush `static_ramp()` with `is_ramp` metadata, `waist_cover()`, `remove_child` cleanup before `queue_free()`)
  - `world/arena_realms_a.gd` (**Heaven Kingdom**, **Dark Haunted World**, **Shadow Guild**)
  - `world/arena_realms_b.gd` (**Military Forest**, **Ancient Temple**)
- Fixed 3 real polish/physics items caught during testing & visual inspection:
  - Removed old arena children with `remove_child()` before `queue_free()` so rapid lobby switches never mangle sibling names or leave stale colliders.
  - Matched Sunfire Altar & Dragon Ring cylinder top/bottom radii to exact colliders so staircases connect flush with zero invisible step lip.
  - Cleared the South perimeter pine canopy behind Military Forest spawn, deepened Heaven Kingdom marble contrast, framed Shadow Guild's full moon beneath the top HUD, and moved lobby preview spawns to `arena_manager.get_player_spawn()`.
- Verified **`29/29`** arena tests (`test_arenas_upgrade.gd`: all 5 arena loads/returns, walkable staircase/ramp climbs onto Sunfire Altar `y=1.85` & Command Bunker `y=2.61`, solid wall block `z=4.74`, real bunker camera pull-in `1.54m < 6.20m`) + **`25/25`** Sprint 1 + **`47/47`** Sprint 2 (**`101/101` passing**) and visually inspected all 6 OpenGL 3 renders.

---

## 2026-12-28 — Session 5: Sprint 2 — Full Champion Ability Kits, Camera Fix & Lobby Polish (`v0.5.0`)
- Registered all **15 signature Champion abilities** (`S1`, `S2`, `ULT`) in `data/champion_registry.gd` (`Aurelius`, `Vesper`, `Kurogane`, `Vance`, `Renji`).
- Built modular **`AbilityExecutor`** (`systems/ability_executor.gd`) executing all 15 abilities with GL-Compatibility 3D VFX, persistent traps/decoys/fog zones, camera shake, WeakRef tween cleanup (zero freed-lambda errors), and Affinity damage scaling.
- Extended **`Fighter`** (`entities/fighters/fighter.gd`), **`Hurtbox`** (`guard_callback`), and **`SentinelEnemy`** (`entities/enemies/sentinel/sentinel_enemy.gd`) with clean reusable status hooks: shield dome block, parry counterstance, brief invulnerability, speed buffs, stealth/semi-transparency, fire-rate doubling, stun, slow, poison DoT, stealth lose-aggro, and decoy targeting.
- Synthesized **7 new procedural ability SFX WAVs** via `tools/generate_ability_sfx.py` (`ability_slam`, `ability_shield`, `ability_beam`, `ability_pulse`, `ability_explosion`, `ability_dash_slash`, `ability_parry`) → `AudioManager` now loads **16 SFX**.
- Built circular **`SkillButton`** (`ui/skill_button.gd`) with live radial sweep overlay, numeric cooldown countdown, ready glow pulse, and outlined slot/name labels; placed `S1`, `S2`, `ULT` cleanly in a thumb-friendly arc around `ATK`/`DASH`/`JUMP` in `BattleHUD` (plus desktop test keys `1`/`U`, `2`/`I`, `3`/`O`).
- Added explicit raycast **camera anti-clipping solver** + `trigger_shake()` in `ThirdPersonCamera` (`scenes/camera/third_person_camera.gd`). Fixed a `SpringArm3D` child-position override issue caught during visual inspection (`spring_arm.spring_length = current_distance`, `camera.position = Vector3.ZERO`).
- Polished `SummonGateLobby`: removed the internal Sprint 4 dev note from the Arena header (`B. CHOOSE YOUR ARENA`) and displayed each selected Champion's `S1`, `S2`, and `ULT` names in the info bar.
- Verified **`25/25`** Sprint 1 regression tests + **`47/47`** Sprint 2 automated tests (**`72/72` passing**, zero script/lambda errors) and visually inspected all 5 OpenGL 3 renders (`s2_lobby.png`, `s2_aurelius_skills.png`, `s2_vesper_domain.png`, `s2_vance_artillery.png`, `s2_renji_dragon.png`).

---

## 2026-12-28 — Session 4: Sprint 1 Foundation — 5-Champion × 5-Arena Architecture (`v0.4.0`)
- Refactored main game flow from solo shard/seal exploration into **SUMMONER: Worlds Collide** (3D Action RPG / PvPvE Arena foundation).
- Created modular data registries:
  - `data/champion_registry.gd` (`CHAMPIONS`): **Aurelius** (GOD, 140 HP), **Vesper** (GHOST, 95 HP), **Kurogane** (ASSASSIN, 100 HP), **Vance** (SOLDIER, 110 HP, ranged rifle), **Renji** (MARTIAL ARTIST, 120 HP).
  - `data/arena_registry.gd` (`ARENAS`): **Heaven Kingdom**, **Dark Haunted World**, **Shadow Guild**, **Military Forest**, **Ancient Temple**, plus reserved Sprint 4 slot **`hell_realm`**.
- Built shared future-proof **`Fighter`** base class (`entities/fighters/fighter.gd`), **`PlayerFighter`** input wrapper, **`FighterProjectile`** (Vance's Tactical Assault Rifle bullets + muzzle flash), and **`ChampionVisualBuilder`** (distinct low-poly anime cel-shaded silhouettes & signature weapons for all 5 Champions).
- Built **`ArenaManager`** + **`ArenaBuilder`** generating all 5 compact `~54–56m` bounded arenas with unique lighting/fog/skyboxes, cover props, and realm-themed **`SentinelEnemy`** mobs (3 per arena).
- Built dark anime glassmorphism **`SummonGateLobby`** (`SUMMONER: WORLDS COLLIDE`, 5 Champion cards, 5 Arena cards, live **`NATIVE AFFINITY (+10% Power)`** gold badge / **`CROSS-REALM CHALLENGE (+50% Bonus Rewards)`** cyan-purple badge, **`ENTER ARENA`**).
- Built Sprint 1 **`BattleHUD`** (Champion Name/Class/HP/Affinity tag, `MOBS X/3`, `LOBBY`/`RESET`/`SFX`, virtual joystick, `ATK`/`DASH`/`JUMP` leaving arc space for 3 Sprint 2 skill buttons, and **`REALM CONQUERED`** victory modal).
- Fixed issues caught during verification: removed invalid `Environment.fog_color` property, added solid pelvis/hip block for Vance & Kurogane, and balanced Heaven Kingdom marble platform contrast.
- Verified **`25/25`** automated Sprint 1 tests (`res://tests/test_worlds_collide_s1.gd`) + visually inspected all **7** `1280×720` OpenGL 3 renders (Native Lobby, Cross-Realm Lobby, all 5 Champion × Arena pairings).

---

## 2026-12-28 — Session 3: Milestone 3 — Blender 4.0.2 Asset Pipeline, Animations, VFX & Audio
- Installed **Blender 4.0.2** (`+ python3-numpy`) in the cloud VM and created headless `bpy` generators under `tools/blender/` (protected with `tools/.gdignore` so Godot/Android/CI never need Blender).
- Generated & exported two lightweight rigged `.glb` characters:
  - `assets/models/summoner.glb` (157 KB, 38 meshes, `Idle`, `Walk`, `Run`, `Jump`, `Attack`)
  - `assets/models/sentinel.glb` (91 KB, 24 meshes, `Idle`, `Chase`, `Telegraph`, `Attack`, `Stagger`, `Death`)
- Added `entities/shared/rig_toon_applier.gd` converting imported glTF materials to `toon_cel.gdshader` with hit-flash & Sentinel Core telegraph glow support.
- Replaced primitive meshes in `player.tscn` and `sentinel_enemy.tscn` with skeletal `AnimationPlayer`-driven rigs while preserving all movement, combat, collision, and FSM systems.
- Synthesized 9 lightweight 16-bit PCM WAV SFX (`tools/generate_sfx.py` → `assets/audio/`, 260 KB total) and wired pooled `AudioManager` + real **`SFX: ON/OFF`** HUD toggle.
- Added `VFXManager` (`CPUParticles3D` hit sparks, heal/seal bursts, sprint dust puffs, Demon Shrine rising crimson embers, floating `Label3D` damage numbers).
- Fixed two issues caught during verification: moved `.blend` source files into `tools/` with `.gdignore`, and fixed `add_child(label)` ordering inside `VFXManager.spawn_damage_number()`.
- Polished Summoner anime eyes with deep sapphire-cyan contrast (`Summoner_Eye`).
- Verified **36/36** Milestone 2 regression tests + **25/25** Milestone 3 tests (**61/61 passing**) and inspected close-up OpenGL 3 renders.

---

## 2026-12-28 — Session 2: Milestone 2 — 3D World Exploration Upgrade

### Project Audit
- Verified existing Milestone 1 `SUMMONER` project (`56d3812`) with working player controller, third-person camera, melee combat, `HealthComponent`/`Hitbox`/`Hurtbox`, `SentinelEnemy` AI, `TouchJoystick`, and Android CI workflow.
- Preserved `scenes/arenas/test_arena.tscn` and `tests/test_milestone1.gd` alongside all working combat systems.

### Completed (Milestone 2)
- Added collision layer 8 (`Interactable`) in `project.godot` without modifying layers 1–7.
- Created `toon_vertex_color.gdshader` and `stylized_water.gdshader` (GL Compatibility / Android-friendly).
- Built continuous procedural island heightfield `IslandTerrain` (`120m × 120m` grid, 5 biome blends, carved natural paths, creek ravine, trimesh collider) with static `get_height_at(x, z)` grounding.
- Built reusable environment modules under `environment/props/` (`PropMaterials`, `FantasyTree` forest/alpine, `CorruptedTree`, `StylizedRock` moss/granite/obsidian, `BushCluster`, walk-in `RuinedHouse`, walkable `WoodenBridge`, `DemonShrine`, `AncientTemple`).
- Built `IslandWorld` assembling all 5 connected regions, ocean plane, 24-segment circular world boundary, and batched `ForestGrassMultiMesh` (180 tufts in 1 draw call).
- Built modular interaction suite (`Interactable`, `CollectibleItem`, `HealthPickup`, `TreasureChest`, locked `TempleGate` requiring 3 Ancient Seals).
- Built `ExplorationTracker`, `EnemySpawner`, `GraphicsSettings` (`LOW/MED/HIGH`), and lightweight `_draw()` `ExplorationMinimap`.
- Relocated existing `SentinelEnemy` into Demon Territory + 2 extra balanced spawns with dynamic nearest-enemy HP HUD.
- Added contextual Android `INTERACT` button, `RESPAWN` button, `GFX` toggle, region/coords/progress HUD, and discovery toasts (plus desktop `X`/`Enter` interact bindings).
- Added and passed `res://tests/test_milestone2.gd` (**36 passed, 0 failed**, zero errors).
- Rendered and visually inspected all 5 regions at `1280×720` via `xvfb-run` OpenGL 3.

### Visual Polish Fixed During Inspection
- Increased `TempleGate` door slab height (`5.1 → 5.75`) and blocker height (`5.2 → 5.9`) to seal cleanly against the temple lintel header with zero sky gap.
- Deepened `PropMaterials.stone_temple()` warm sandstone tone so temple columns and pediment show richer sunlight contrast.

### Android Install Package Error Fix (`v0.2.1-milestone2`)
- **Root Cause Found**: Godot `4.8-stable` prebuilt Android exporter (`use_gradle_build=false`) rewrites **both** `<provider>` `android:authorities` entries in binary `AndroidManifest.xml` to `com.summoner.game.fileprovider`, duplicating the authority that should remain `com.summoner.game.androidx-startup` on `androidx.startup.InitializationProvider`. Android rejects APKs with duplicate provider authorities at install time.
- **Fix Implemented**: Added `tools/fix_godot48_manifest.py` to surgically patch `InitializationProvider`'s AXML string pool entry back to `com.summoner.game.androidx-startup`, re-align with `zipalign -f -p 4`, and re-sign with `apksigner` (`v2` + `v3`). Integrated into `.github/workflows/build-android.yml` with strict `aapt2 dump xmltree` assertions.
- **Verified**: `aapt2 dump xmltree` confirms distinct authorities (`com.summoner.game.fileprovider` & `com.summoner.game.androidx-startup`), `zipalign -c -p 4` passed, `apksigner verify` passed (`versionCode=3`, `versionName=0.2.1`, `minSdkVersion=24`, `targetSdkVersion=36`).

### Known Limitations & Pending Work
- World props, characters, and enemies currently use procedural stylized geometry inside Godot rather than rigged Blender `.glb` exports (Milestone 3).
- Audio/SFX, particle systems, and Boss encounter AI inside the unsealable Boss Sanctum are deferred to later milestones.
- Physical Android device FPS/memory profiling and touch ergonomics testing still need to be performed directly on your phone after installing `SUMMONER-milestone2-debug.apk`.

---

## 2026-12-28 — Session 1: Environment Audit & Milestone 1 Prototype
- Installed Godot 4.8-stable (`/home/antigravity/.local/bin/godot4`), built core combat prototype (`34/34` tests passed), configured Android export templates & `build-tools;36.1.0`, built signed `SUMMONER-milestone1-debug.apk` (`v0.1.0-milestone1`), created private GitHub repo `p77443903-pixel/SUMMONER`, and added automated GitHub Actions release CI.

## Session — v0.8.0 Complete Battle Royale World Upgrade (`2026-12-28`)
- **Engine Note**: Built natively on **Godot 4.8 + GDScript (Android APK)** — did NOT rewrite to Three.js/web. Preserved `ui/summon_gate_lobby.gd` untouched, all 5 Champions, 15 abilities, third-person camera controls, and mobile touch controls.
- **400m × 400m Battle Royale Worlds**: Expanded all 5 arenas (`radius = 200.0`) with 7 named POIs per realm, outer settlements/compounds, connecting road strips, enterable buildings with front/back doorways, climbable hills, and pushed distant sky props/mountains beyond `r = 250m`.
- **Distinct Arena-Specific Enemy Ecosystems + Bosses**: Added `data/enemy_registry.gd` and `entities/enemies/realm_enemy_builder.gd` (18 unique low-poly cel-shaded archetypes across Normal/Elite/Heavy/Special/Boss tiers; 8 patrol/compound mobs + 1 unique Arena Boss per realm). Defeating the Boss spawns a Mythic `boss_reward` chest.
- **Weapon Collection, 6 Loot Containers & Inventory**: Added `data/weapon_registry.gd` (13 original Melee/Ranged/Special weapons, 5 rarities, 6 container types) and `systems/inventory_system.gd` (signature weapon preserved at index 0, auto-equip stronger pickups, swap, medkits, grenades). Updated `Fighter.get_effective_damage()` to apply `bonus_weapon_damage`.
- **Interactive Environmental Traps**: Added `world/arena_trap.gd` (`laser`, `pillar`, `barrel`, `turret`, `landmine`, `spikes`, `poison_dart`, `cursed`) affecting BOTH `Fighter` and `SentinelEnemy` with telegraph rings, recoil animations, SFX, and cooldown resets (5 traps per realm).
- **Audio System Upgrade**: Generated 12 new procedural WAVs via `tools/generate_world_sfx.py` (`amb_heaven`, `amb_haunted`, `amb_shadow`, `amb_military`, `amb_temple` + 7 combat/UI/zone/footstep SFX). `AudioManager` now loads **23 SFX + 5 looping realm ambience beds** with master/SFX/ambient/music volumes and anti-spam gating.
- **Live Minimap & Full-Screen Tactical Map**: Created `ui/battle_minimap.gd` (tappable corner circular radar with POIs, roads, unopened chests, pulsing red detected enemies within fair radar range, gold Boss diamond, white safe zone, cyan-blue Playzone ring) and `ui/tactical_map_overlay.gd` (full-screen zoomable/pannable map with centered POI labels, hotkey `M`).
- **Playzone & Event Banners**: Scaled `PlayzoneManager` to 400m phases (`190→140→96→58→28m`) and added `zone_event_banner` (`PLAYZONE SHRINKING`, `RETURN TO THE SAFE ZONE`, `REALM ENERGY COLLAPSING`).
- **Living Wildlife**: Created `world/arena_wildlife.gd` (6 lightweight birds/bats/deer per arena patrolling & fleeing nearby players with zero physics overhead).
- **Verification**:
  - `tests/test_worlds_collide_s1.gd`: **25/25 PASSED**
  - `tests/test_worlds_collide_s2.gd`: **47/47 PASSED**
  - `tests/test_world_upgrade.gd`: **63/63 PASSED** (**135/135 total**)
  - Visual renders captured & inspected via `xvfb-run` + `view_file` (`v08_heaven`, `v08_haunted`, `v08_shadow`, `v08_military`, `v08_temple`, `v08_tactical_map`, `v08_boss_closeup`); polished MAP pill placement, centered Tactical Map labels, widened Inventory Bar for Aurelius's full weapon name, and raised Ancient Temple jade crystal above Boss.
- **Known Limitations**:
  - Enemy/prop/building/wildlife meshes are stylized procedural cel-shaded geometry (not bespoke rigged Blender `.glb` characters yet).
  - Audio beds and SFX are synthesized procedurally (copyright-safe originals; can be swapped for recorded/orchestral royalty-free beds later).
  - Not yet profiled for sustained 60 FPS on a physical Android handset; `GFX: LOW / MED / HIGH` presets included for hardware scaling.

## Session — v0.9.0 Realistic Game Feel & Credibility Pass (`2026-12-28`)
- Applied the attached `realistic-game` skill/guide (`Realistic-Game-Guide-qaz1if.md`, `Universal-Game-Prompt-maoblr.txt`, `realistic-game-v8lv8e.zip`) directly to `SUMMONER: Worlds Collide` (Godot 4.8 Android) and saved the skill globally.
- **Material Differentiation (`assets/shaders/toon_cel.gdshader`, `world/arena_builder.gd`)**: Replaced `specular_disabled` flat shading with a 3-step anime value ramp + material-distinct cel specular highlight bands (`specular_strength`, `specular_size`, `specular_color`) so matte stone/roads (`0.04`), metallic/gold trim (`0.72` tight glint), and glossy crystals (`0.95` crisp edge) separate clearly in light and shade.
- **Non-Psychic LOS AI Perception, Memory & `SEARCH` (`entities/enemies/sentinel/sentinel_enemy.gd`, `world/arena_manager.gd`)**: Replaced raw distance aggro with throttled Layer-1 raycast line-of-sight (`~8 Hz`), stealth awareness, hearing proximity (`4.8m`), `last_known_pos` memory (`4.0s`), and a new `AIState.SEARCH` state (moves to last known spot, looks around, then returns cleanly to `IDLE`). Updated `ArenaManager.get_detected_enemies()` so radar respects LOS/alerts/Boss instead of wallhacking through solid cover.
- **Physical Weight, Grounding & Interruption (`entities/fighters/fighter.gd`, `sentinel_enemy.gd`)**: Added grounded contact shadow discs under both Fighters (raycast-clamped beneath mid-air jumps!) and Enemies (scaled by tier), `landed(impact_speed)` signal with landing squash/dust/pitch-scaled thud, hit-contact camera punch, and immediate melee/hitbox cancellation on `DASH` (eliminates ghost hitboxes).
- **Accessibility & Mute-Safe Feedback (`scenes/camera/third_person_camera.gd`, `ui/battle_hud.gd`, `scenes/main/main.gd`)**: Added **`MTN: FULL / LOW`** reduced-motion toggle (suppresses camera shake while preserving damage numbers/rings/rim flash) and a red incoming-damage screen rim flash (`HitVignette`). Fixed default zone pill label (`104m -> 190m`).
- **Verification**:
  - `tests/test_worlds_collide_s1.gd`: **25/25 PASSED**
  - `tests/test_worlds_collide_s2.gd`: **47/47 PASSED**
  - `tests/test_world_upgrade.gd`: **63/63 PASSED**
  - `tests/test_realism_feel.gd`: **20/20 PASSED** (**155/155 total**)
  - Visual comparison renders (`v09_heaven`, `v09_military`, `v09_temple`, `v09_jump_shadow_hit`) verified Bosses now start **`IDLE`** behind solid cover (instead of psychic `CHASING`), transition to **`SEARCHING`** when LOS breaks, `MTN: FULL` aligns cleanly on the top-right bar, and gold/crystal specular highlights pop against matte marble.
  - Caught & fixed 2 real issues during verification: (1) missing `MTN` / `HitVignette` lines from a parallel edit race on `battle_hud.gd`, and (2) missing dash-cancel edit from a parallel edit race on `fighter.gd` — both verified fixed in final renders & `20/20` green test run.
- **Untested Conditions**: Physical Android GPU/frame-time profiling (16.7ms budget for 60 FPS) and live multi-touch play feel on a handset remain unverified in this headless VM.

## Session — v0.10.x Docs, Settings Persistence & v0.11.0 AI Rival Champions (`2026-12-29`)
- **Local verification**: Installed Godot 4.8 (`pkg install godot` in Termux, aarch64), ran full headless suite on main (`v0.10.2`): 26 + 47 + 63 + 20 = **156/156 passed**.
- **SaveManager merged**: Fast-forward merged `feat/settings-persistence` into main (`70b040e`) and pushed; GFX preset, audio mute/volumes, and Reduced Motion now persist in `user://summoner_save.cfg`. New `tests/test_save_persistence.gd` passes **21/21**; full suite **177/177**.
- **Sprint 3 — AI Rival Champions (`v0.11.0`)**:
  - New `entities/fighters/rival_champion.gd` (+ `.tscn`): `RivalChampion extends Fighter` AI brain — perception/aggro, leash/home return, chase, strafe, gap-close/evasive dash, stuck recovery, melee swings and ranged rifle projectiles. Rivals pick distinct champions from `ChampionRegistry.ORDER` (excluding the player), use champion stats/visuals, and show a billboard `RIVAL • NAME` tag.
  - PvPvE collision layers: added Layer 9 `RivalAttack` / Layer 10 `RivalHurtbox`; updated player hitbox/projectile and Sentinel attack masks so rivals both deal and take damage from player and mobs; rival ranged projectiles use layer 256 / mask 97.
  - `ArenaManager`: spawns 2 rivals per match on offset spawn positions, clears/resets them with matches, exposes `get_living_rival_count()`, `reset_rivals()`, `spawn_rival_for_test()`, includes rival markers in radar data, freezes rivals during the Summoning Ritual, emits `rival_defeated(name, remaining, pos)` and gates `all_mobs_defeated` victory on mobs **and** rivals.
  - `main.gd`: wires rival attack/damage SFX+VFX feedback, elimination toast (`NAME ELIMINATED • RIVALS LEFT: N`), and rival reset on match reset. Minimap draws rivals as orange ringed markers.
  - New `tests/test_rival_champions.gd`: **25/25 passed** (spawn config, radar markers, chase, melee/ranged damage both ways, elimination feed, rival-gated victory, reset respawn).
  - Updated `tests/test_worlds_collide_s1.gd` and `s2.gd` victory expectations to eliminate rivals too; CI workflow runs the new test; version bumped to `0.11.0` (versionCode 14).
  - Full local suite after changes: 26 + 47 + 63 + 20 + 21 + 25 = **202/202 passed**.
- **Known limitations**: Rivals use basic champion weapons/dash (signature S1/S2/ULT abilities not yet AI-cast); arena mobs do not proactively target rivals (rivals can brawl them and mobs hit rivals via attack masks); no visual OpenGL render captured on device this session.

## Session — MODULE 01 PASS 1: GOD Character + Gold Arena Visual/HUD Foundation (`2026-12-29`)
- **AAA graphics core** (Godot 4.8 equivalents of the Three.js target):
  - `assets/shaders/sky_gradient.gdshader`: procedural biome sky dome (gold/sapphire west → ash twilight horizon → obsidian crimson east) feeding sky-based IBL ambient + PMREM-equivalent reflections.
  - `graphics/lighting_rig.gd` (`LightingRig` node in `main.tscn`): three-point rig — key `SunLight` (2048 shadow map, tight 62m frustum), shadowless `FillLight` hemisphere fill, camera-opposed `RimLight` backlight; ACES Filmic at exposure 1.15; selective glow locked at threshold 0.85 / strength 0.45; biome-reactive fog/sky/sun routed through `ArenaManager._apply_atmosphere()`.
  - `project.godot`: 3D MSAA enabled, directional shadow map 2048 desktop + mobile. `GraphicsSettings` MED/HIGH now use tight shadow distances (62m / 74m).
- **Procedural PBR pipeline**: `assets/shaders/pbr_procedural.gdshader` + `graphics/pbr_materials.gd` (`PBRMaterialFactory`) with presets Royal Ivory Enamel `#F8F6F0` (rough .35 / metal .15), Burnished Royal Gold `#D4A446` (.25 / .88), Divine Sapphire `#1D4ED8`/`#60A5FA` emissive `#3B82F6` @ 2.2, Weathered Temple Stone (.85), Gilded Brick, Obsidian & Molten Demon Plate `#12141C` (.7 / .35) with crimson `#DC2626` lava veins. Procedural albedo + bump-style normal perturbation + roughness variation + emissive pattern from one mobile-safe shader. Arena floor/trim/accent now use these materials (legacy `ArenaBuilder.toon()` untouched for props/tests).
- **Raycast camera**: verified existing spring + sphere shape-cast + centre raycast anti-clipping (World + Enemy/Boss mask, instant pull-forward, smooth recovery); added regression coverage in new test.
- **Mobile HUD redesign** (`ui/battle_hud.gd` + new `ui/covenant_share_wheel.gd`): obsidian glass `#0D1321` + hairline gold `#D4A446`. Top-left Captain panel = HP bar, XP/Divine Energy bar (`update_divine_energy`), Divine Covenant 4/4 Squad Rail (`update_covenant_squad`); bottom-left `TouchJoystick`; bottom-center one-thumb Quick-Share radial wheel (Share HP / Share XP / Send Resources → `share_*_requested` signals, toast placeholder); bottom-right Balanced Combat Arc = Attack, Weapon Swap (Sword ↔ Pistols), Defence Ward/Parry (existing counterstance), Support/Divine Pulse (placeholder heal+shield), plus Dash/Jump/S1/S2/ULT. `MTN/GFX/SFX/RESET/LOBBY` stay collapsed behind the top-right gear; all legacy members, labels and signals preserved.
- **Verification**: new `tests/test_module01_pass1.gd` → **93/93 PASSED**; full local suite 26 + 47 + 63 + 20 + 21 + 25 + 93 = **295/295 PASSED**.
- **Not in PASS 1 (by design)**: GOD character/weapons/Covenant mechanics rebuild, Gold Arena geography/NPCs, bestiary/Demon Fortress/Final Demon Lord. Quick-Share wheel + Divine Energy bar are UI/hook placeholders awaiting PASS 2 wiring.

## Session — MODULE 01 STEP 0: Isolated Gold Arena + GOD Character Scaffold (`2026-12-29`)
- **User decision**: do **not** revert PASS 1 visuals on the 5 legacy arenas; from now on only Gold Arena + GOD Character are changed. Gold Arena gets its own isolated module instead of the shared `ArenaBuilder` template.
- **New `data/gold_arena/gold_arena_config.gd` (`GoldArenaConfig`)**: locked directional geography — WEST Sacred Lands (GOD Temple, Luminous Forest, Ancient Ruins, Celestial Waterfalls, Guardian Grounds), CENTER Golden Kingdom (citadel, palace, council chambers, streets, markets, settlements), NORTH Frostfang Mountains, SOUTH Grand Sea, EAST Ashen Frontier (Golden Gate, bastion, watchtower, battlefield, outpost), FAR EAST progression-gated Demon Territory (Corrupted Wilds, Infernal Wastes, Demon Fortress Approach; barrier at X=530); 33 landmark POIs; unique GOD Temple spawn `Vector3(-390, 0.35, 0)` (`SPAWN_YAW = -PI/2`, not the legacy `(0, 0.35, 38)`); 6-step GOD Temple sequence; 6 fortress zones; 3 fortress bosses; Final Demon Lord 4 phases; `rivals_enabled=false`, `playzone_enabled=false`. Legacy `ArenaRegistry` untouched.
- **New `data/god/god_character_config.gd` (`GodCharacterConfig`)**: locked GOD identity (male royal divine warrior, layered ivory-white + burnished gold plate, sapphire runes, sapphire chest core, split royal cape, royal longsword + dual fantasy sapphire-energy pistols), 3 equal pillars, 39-state animation map across 6 categories, rig spec (sockets, cape, IK, 3 LODs, GLTF hook), Divine Covenant data model (4-member squad, captain→ally HP/XP, ally→captain potions/mana/loot), balance values `TBD_CONFIGURABLE`.
- **New `world/gold_arena/gold_arena_world.gd` (`GoldArenaWorld`)**: Step-0 placeholder only — 6 biome-tinted region slabs at config positions, landmark signposts, walkable GOD Temple ivory stairs + sapphire altar marker at spawn; marked `placeholder`; never calls `ArenaBuilder.build_arena()` or builds legacy rings/boundary/shared spawn.
- **`world/arena_manager.gd`**: `gold_arena` recognized as unlocked via isolated module; loads `GoldArenaConfig` data and builds through `GoldArenaWorld` (legacy 5 arenas still go through `ArenaBuilder` unchanged); skips legacy mob roster/rival spawns for Gold Arena; clears Gold meta on returning to legacy arenas.
- **`scenes/main/main.gd`**: optional per-arena `spawn_yaw` + `playzone_enabled` (legacy defaults `PI` / `true`), so Gold Arena spawns facing east and runs without the shrinking Playzone; legacy arena behaviour unchanged.
- **Verification**: new `tests/test_module01_step0.gd` → **139/139 PASSED**; full local suite 26 + 47 + 63 + 20 + 21 + 25 + 93 + 139 = **434/434 PASSED**. CI workflow file not updated for the new test (PAT lacks `workflow` scope).
- **Next**: PASS 2 (GOD character model/rig/weapons/animations, modular combat controllers, Divine Covenant mechanics + HUD/radial-wheel wiring) after user confirmation.

## Session — MODULE 01 PASS 2: GOD Character + Divine Covenant (`2026-12-29`)
- `modules/god/`: procedural GOD rig (**prototype, not final art**), pose-clip animator, dual-mode kit (sword chain, air attack, dual sapphire pistols with reload, guard/parry), Divine Covenant with 3 **local AI** allies (HP/XP share, supplies, pulse, shield, tethers). All numbers in `god_balance.gd` are TBD.
- GOD kit applies to Aurelius only; the Covenant and 3 passive training constructs (placeholder for PASS 4 enemies) run in Gold Arena only. Gold Arena added to the lobby.
- Model replacement: `res://entities/god/god_character.tscn` or `res://assets/models/god.glb`.
- Not done: real multiplayer, final model/animation assets, temple sequence, arena and enemies (PASS 3/4). Phone performance not measured. The Module 01 PPTX was not available.
- Tests: `test_module01_pass2.gd` 32/32.
