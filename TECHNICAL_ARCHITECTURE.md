# SUMMONER — Technical Architecture

## 1. Engine & Renderer Configuration
- **Godot Version**: `4.8.stable.official` (GDScript, typed where practical).
- **Renderer**: `gl_compatibility` (Android landscape `1280x720`, stretch `canvas_items`/`expand`, ETC2/ASTC textures).
- **Physics Layers**:
  - `1 (1)` World | `2 (2)` Player | `3 (4)` Enemy | `4 (8)` PlayerAttack | `5 (16)` EnemyAttack | `6 (32)` PlayerHurtbox | `7 (64)` EnemyHurtbox | `8 (128)` Interactable

## 2. Project Organization
```text
SUMMONER/
├── assets/shaders/
│   ├── toon_cel.gdshader              # Shared object cel/toon shader (PI-normalized)
│   ├── toon_vertex_color.gdshader     # Seamless biome vertex-color terrain shader
│   └── stylized_water.gdshader        # Animated lightweight ocean shader
├── components/
│   ├── health_component.gd            # Reusable HP, i-frames, heal, reset, signals
│   └── hitbox_hurtbox/                # Signal-safe Hitbox / Hurtbox Area3D pair
├── entities/
│   ├── player/                        # PlayerController + stylized cel-shaded Summoner
│   └── enemies/sentinel/              # SentinelEnemy FSM AI + Corrupted Sentinel scene
├── environment/props/
│   ├── prop_materials.gd              # Cached shared ShaderMaterials (minimal state changes)
│   ├── fantasy_tree.gd                # Forest & Alpine multi-tier tree variants + LOD cull
│   ├── corrupted_tree.gd              # Twisted obsidian demon trees + ember crystals
│   ├── stylized_rock.gd               # Moss / Granite / Obsidian rock clusters
│   ├── bush_cluster.gd                # Shrubs + glowing spirit mushrooms
│   ├── ruined_house.gd                # Walk-in ruined village cottages
│   ├── wooden_bridge.gd               # Walkable plank bridge + side rails + pilings
│   ├── demon_shrine.gd                # Obsidian horned archway + crimson brazier
│   └── ancient_temple.gd              # Monumental colonnade, pediment & Boss Sanctum
├── interactions/
│   ├── interactable.gd                # Base Area3D on Layer 8
│   ├── collectible_item.gd            # Ancient Seals & Spirit Shards
│   ├── health_pickup.gd               # Emerald Life Orbs (+HP via HealthComponent.heal)
│   ├── treasure_chest.gd              # Animated hinged chests (seals/shards/healing)
│   └── temple_gate.gd                 # Locked gate requiring 3 Ancient Seals
├── world/
│   ├── island_terrain.gd              # Continuous procedural heightfield + trimesh collider
│   ├── island_world.gd                # Five-region world assembler + boundary + MultiMesh grass
│   └── island_world.tscn              # World lighting, sky, fog, and terrain node
├── systems/
│   ├── input_bindings.gd              # Autoload desktop test actions (incl. interact X/Enter)
│   ├── enemy_spawner.gd               # Demon Territory spawn points + nearest target lookup
│   ├── exploration_tracker.gd         # Region discovery, seals, shards, chests, checkpoints
│   └── graphics_settings.gd           # Real LOW / MED / HIGH Android scalability preset manager
├── scenes/
│   ├── camera/                        # Smooth SpringArm3D orbit + multi-touch look
│   ├── arenas/                        # Preserved Milestone 1 test_arena.tscn + floating_crystal.gd
│   └── main/                          # Entry scene integrating IslandWorld, Player, Spawner, HUD
├── ui/
│   ├── virtual_joystick.gd            # Multi-touch TouchJoystick
│   ├── minimap.gd                     # Lightweight _draw() circular compass/minimap
│   ├── hud.gd / hud.tscn              # Responsive mobile HUD, toast, contextual INTERACT button
└── tests/
    ├── test_milestone1.gd             # Milestone 1 combat suite (preserved)
    └── test_milestone2.gd             # Full 5-region exploration, interaction & regression suite
```

## 3. Single Source of Truth Grounding
`IslandTerrain.get_height_at(x, z)` defines both the rendered `ArrayMesh` (with matching `create_trimesh_shape()` collision) and the exact vertical placement of every tree, rock, ruined house, chest, pickup, shrine, enemy spawn, and player spawn.

## 4. Android Optimization Decisions
- **Zero SubViewport Minimap**: `ExplorationMinimap` renders directly via 2D `_draw()` primitives.
- **Shared Material Cache**: `PropMaterials` reuses `ShaderMaterial` instances across dozens of trees/rocks/buildings.
- **MultiMesh Foliage**: `ForestGrassMultiMesh` batches 180 stylized grass tufts in a single draw call with `visibility_range_end = 52m`.
- **Distance Culling**: Props use `visibility_range_end` (`70m–110m`).
- **Scalable Graphics Presets** (`GraphicsSettings`):
  - `LOW`: Shadows off, fog off, `far = 120m`, `scaling_3d_scale = 0.72`
  - `MED` (default): Shadows on (`58m`), fog on, `far = 180m`, `scaling_3d_scale = 0.88`
  - `HIGH`: Shadows on (`85m`), fog on, `far = 260m`, `scaling_3d_scale = 1.0`
- **World Safety**: 24-segment circular `StaticBody3D` boundary ring at `r = 51m` + automatic fall respawn when `player.y < -4.5m`.

## 5. Sprint 1: SUMMONER: Worlds Collide Architecture (`v0.4.0`)
The active entry point (`scenes/main/main.tscn` + `main.gd`) boots into the modular arena framework:
- **Data Registries (`data/`)**:
  - `champion_registry.gd` (`ChampionRegistry`) — specs for all 5 Champions + `get_matchup_info(champ_id, arena_id)`.
  - `arena_registry.gd` (`ArenaRegistry`) — specs for all 5 Arenas + `RESERVED_ARENAS["hell_realm"]` placeholder for Sprint 4.
- **Shared Fighter Base (`entities/fighters/`)**:
  - `fighter.gd` (`Fighter`) — reusable controller for human players and future AI Rival Champions (movement, coyote/buffer jump, `DASH` burst + cooldown + evasion, melee/ranged attack execution, affinity damage scaling, hit-flash, HP/death).
  - `player_fighter.gd` + `player_fighter.tscn` — thin input wrapper extending `Fighter`.
  - `champion_visual_builder.gd` (`ChampionVisualBuilder`) — stylized low-poly cel-shaded silhouettes & signature weapons for all 5 Champions (includes pelvis connector for non-skirted fighters).
  - `projectile.gd` (`FighterProjectile`) — fast energy/ballistic bullets for Vance.
- **Arena Pipeline (`world/`)**:
  - `arena_builder.gd` (`ArenaBuilder`) — procedural bounded ~52–54m arenas, cover props, emissive landmarks, ambient embers, and invisible boundary walls.
  - `arena_manager.gd` (`ArenaManager`) — dynamic arena loading, sky/fog/sun lighting, 3 realm-themed `SentinelEnemy` spawns, `all_mobs_defeated` tracking, and Sprint 4 `hell_realm` registration hooks.
- **UI (`ui/`)**:
  - `summon_gate_lobby.gd` (`SummonGateLobby`) — dark anime glassmorphism start screen (`SUMMON GATE`), Champion/Arena cards, live Matchup Banner, `ENTER ARENA`.
  - `battle_hud.gd` (`BattleHUD`) — mobile HUD (`ATK`, `DASH`, `JUMP`, space for 3 Sprint 2 skill buttons, `SFX`/`RESET`/`LOBBY`), `REALM CONQUERED` victory modal, `CHAMPION FALLEN` defeat modal.
- **Godot 4.8 Android Export Fix**:
  - `tools/fix_godot48_manifest.py` patches the duplicate `<provider>` `android:authorities` bug in Godot 4.8's prebuilt exporter (restoring `com.summoner.game.androidx-startup`), followed by `zipalign -f -p 4`, `apksigner sign`, and `aapt2` assertions in CI.

