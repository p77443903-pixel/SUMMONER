# SUMMONER — Game Design Document (GDD)

## 1. High Concept
**SUMMONER** is a stylized, anime-inspired 3D fantasy action RPG built for **Android** using **Godot 4.8 (GDScript)**. Players explore a connected floating fantasy island, uncover **3 Ancient Seals**, battle corrupted Sentinels in Demon Territory, and unseal the **Ancient Temple** gateway leading to the future Boss Sanctum.

## 2. Core Pillars
1. **Responsive Mobile-First Exploration & Combat**: Dual-thumb controls (left virtual joystick + right-side touch camera look) paired with crisp `RUN`, `JUMP`, `ATK`, and contextual `INTERACT` buttons.
2. **Stylized Anime 3D Fantasy Aesthetic**: Consistent cel/toon shading (`toon_cel.gdshader` + `toon_vertex_color.gdshader`), vivid region palettes, animated ocean waves, fog depth, and readable landmarks visible across the island.
3. **Cohesive Interconnected World**: Five seamless regions linked by natural trails, a creek plank bridge, mountain switchbacks, and temple steps—never disconnected flat boxes.
4. **Modular Foundation for Future Milestones**: Decoupled components (`HealthComponent`, `Hitbox`/`Hurtbox`, `Interactable`, `EnemySpawner`, `ExplorationTracker`, `GraphicsSettings`).

## 3. World Regions (Milestone 2 Fantasy Island)

| Region | Identity & Visuals | Gameplay & Landmarks |
| --- | --- | --- |
| **A. Ancient Forest** | Sunlit emerald meadow, layered fantasy trees, mossy boulders, bushes, glowing mushrooms, batched grass tufts | Safe player spawn overlook, Health Orb, Spirit Shard, **Forest Grove Seal Chest (Seal 1/3)** |
| **B. Abandoned Village** | Dusty clearing, 3 walk-in ruined cottages (partial walls, broken roofs, chimneys), stone well | **Walkable Wooden Bridge** over creek ravine, hidden **Village Relic Chest**, Health Orb, Spirit Shard |
| **C. Demon Territory** | Scorched obsidian-crimson terrain, twisted corrupted trees with ember buds, basalt boulders | **Demon Shrine archway + brazier**, 3 balanced **Sentinel** spawn points, **Demon Shrine Seal (Seal 2/3)** |
| **D. Mountain Region** | Climbable terraced granite ridge, tall alpine conifers, flat elevated overlook (`~8.2m`) | Island-wide panoramic viewpoint, glowing vista crystal, **Mountain Summit Seal Chest (Seal 3/3)** |
| **E. Ancient Temple** | Elevated sacred sandstone plateau (`4.0m`), colonnade, pediment, twin glowing obelisks | **Interactive Locked Temple Gate** (`LOCKED X/3` → `UNSEAL GATE`) opening into the **Inner Boss Sanctum** |

## 4. Controls

| Action | Android Touch | Desktop Test |
| --- | --- | --- |
| Move | Left virtual joystick | `W` `A` `S` `D` / Arrows |
| Run | `RUN` toggle button | Hold `Shift` |
| Jump | `JUMP` button | `Space` |
| Melee Attack | `ATK` button | `Left Click` / `F` / `J` |
| Interact (Chest / Seal / Orb / Gate) | Contextual `INTERACT` button | `X` / `Enter` |
| Camera Orbit | Drag right side of screen | Right-click drag / `Q` & `E` |
| Safe Respawn | `RESPAWN` button | Automatic below `y = -4.5` |
| Reset World | `RESET` button | `R` |
| Graphics Preset | `GFX: LOW / MED / HIGH` button | Click button |

## 5. Out of Scope for Milestone 2
- Spirit summoning mechanics, mana economy, multi-hit melee combos, dodge roll.
- Boss encounter AI inside the newly unsealable Boss Sanctum.
- Save/load persistence, audio soundtrack/SFX suite, custom rigged Blender `.glb` character meshes.
