# SUMMONER — Game Design Document (GDD)

## 1. High Concept
**SUMMONER** is a high-quality, anime-inspired 3D fantasy action RPG designed initially for **Android** using **Godot 4 (GDScript)**. Players step into the role of a young Summoner fighting through corrupted rune sanctuaries using responsive third-person melee combat, aerial mobility, and (in later milestones) elemental spirit summons.

## 2. Core Pillars
1. **Responsive Mobile-First Action**: Tight third-person movement, crisp attack anticipation/follow-through, and simultaneous dual-thumb controls (movement + camera + action buttons).
2. **Anime-Inspired 3D Fantasy Aesthetic**: Stylized cel-shaded materials, vibrant sky/lighting contrast, bold character silhouettes, and readable glowing combat VFX.
3. **Readable Combat Loops**: Clear enemy telegraphs, snappy hit feedback (hit-flash, knockback, damage numbers/arc VFX), and fair i-frames.
4. **Modular Expansion Toward Summoning**: Clean decoupled components (`HealthComponent`, `Hitbox`/`Hurtbox`, enemy FSM) engineered so spirit summons, elemental skills, and bosses plug in cleanly in future milestones.

## 3. Target Platform & Technical Targets
- **Initial Platform**: Android (landscape orientation, 1280x720 reference canvas with responsive `expand` scaling).
- **Engine**: Godot 4.8-stable (GDScript).
- **Performance Goal**: Smooth 60 FPS on mid-range Android devices using stylized low-to-mid poly assets, toon shaders, and disciplined draw calls (`gl_compatibility` baseline, upgradable to `mobile` Vulkan renderer).
- **Desktop Testing Support**: Full keyboard/mouse bindings mirror mobile touch controls for rapid iteration.

## 4. Visual Direction
- **Palette**: Warm ivory/sandstone ruins, cerulean fantasy sky, royal indigo/gold summoner attire, crimson/violet corruption accents on enemies, cyan-gold arcane rune highlights.
- **Shading**: Custom cel/toon spatial shader (`toon_cel.gdshader`) with stepped diffuse bands, ambient lift, and soft rim lighting for anime silhouette readability.
- **Environment Theme**: Floating rune courtyard sanctuaries suspended over sunlit clouds.

## 5. Controls

| Action | Android Touch | Desktop Test |
| --- | --- | --- |
| Move (Walk) | Left Virtual Joystick | `W` `A` `S` `D` / Arrow Keys |
| Run / Sprint | `RUN` toggle button (or full joystick tilt option later) | Hold `Shift` |
| Jump | `JUMP` button | `Space` |
| Melee Attack | `ATK` button | `Left Click` / `F` / `J` |
| Camera Orbit | Drag right side of screen | Right-click drag / `Q` & `E` |
| Reset Arena | `RESET` button (only active on defeat or HUD utility) | `R` |

## 6. Milestone 1 Scope (Current Prototype)
Milestone 1 intentionally delivers a focused, genuinely playable **core combat vertical slice**:
- **3D Test Arena**: Circular fantasy rune courtyard with boundary pillars, stepped jump platforms, central summon sigil, and floating ambient crystals.
- **Third-Person Character**: Stylized anime summoner with procedural locomotion bob, jump stretch, cloak/scarf accent, rune blade, and melee slash arc.
- **Smooth Camera Follow**: Damped `SpringArm3D` third-person orbit camera with pitch clamping and wall collision avoidance.
- **Movement**: Camera-relative walking and running with smooth turn interpolation and acceleration/deceleration.
- **Jumping**: Crisp jump impulse, gravity, coyote time (`0.12s`), and jump buffering (`0.12s`).
- **Basic Melee Attack**: Cooldown-governed horizontal slash with active hitbox window, arc trail mesh, knockback, and hit-flash feedback.
- **Health System**: Reusable `HealthComponent` with max/current HP, damage/heal API, invulnerability window, and death signaling.
- **Basic Enemy with Simple AI**: Corrupted Sentinel construct using a finite state machine (`IDLE`, `CHASE`, `TELEGRAPH`, `ATTACK`, `RECOVER`, `STAGGER`, `DEAD`).

## 7. Out of Scope for Milestone 1
- Spirit summoning mechanics, mana/stamina economy, elemental affinities.
- Inventory, equipment, quests, dialogue, gacha/monetization.
- Save/load persistence, audio soundtrack/SFX suite, custom rigged Blender character animations (planned in asset pipeline milestones).
- Multiplayer / networking.

## 8. Art & Blender Asset Pipeline Plan
For subsequent milestones, stylized 3D characters, weapons, enemy rigs, and ruin props will be authored in **Blender 4.x** (via headless Python `bpy` scripts in this VM or local Blender MCP when run on a desktop workstation), exported as `.glb` / `.gltf` with clean UVs and skeletal animations, and imported into `res://assets/models/`.
