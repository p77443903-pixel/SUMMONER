# SUMMONER — Development Roadmap

## Milestone 1 — Playable 3D Prototype Core (Current)
- [x] Environment inspection & Godot 4 installation verification
- [x] Core project documentation (`GDD.md`, `TECHNICAL_ARCHITECTURE.md`, `DEVELOPMENT_ROADMAP.md`, `PROGRESS_LOG.md`)
- [x] Modular Godot 4 project structure & custom cel/toon shader
- [x] 3D fantasy rune courtyard test arena
- [x] Third-person anime-inspired summoner character & smooth follow camera
- [x] Walk, run, jump (coyote time + jump buffer)
- [x] Basic melee attack with active hitbox window, arc VFX & knockback
- [x] Reusable `HealthComponent`, `Hitbox`, and `Hurtbox` components
- [x] Basic enemy (`SentinelEnemy`) with FSM AI and attack telegraph
- [x] Mobile-friendly HUD (virtual joystick, Run/Jump/Attack/Reset, real HP bars)
- [x] Automated headless verification suite covering Milestone 1 mechanics

## Milestone 2 — Asset Pipeline & Anime Visual Upgrade
- [ ] Install/configure Blender 4.x asset pipeline (`bpy` headless generator scripts or desktop Blender MCP)
- [ ] Replace primitive character & Sentinel meshes with rigged `.glb` anime-styled models
- [ ] Add skeletal animation trees (`AnimationTree`: Idle, Walk, Run, Jump, Fall, Slash Combo, Hit, Death)
- [ ] Add particle VFX (rune slash ribbons, hit sparks, dust puffs, arena floating embers)
- [ ] Add audio foundation (SFX bus, weapon whoosh, hit impact, footsteps, ambient wind)

## Milestone 3 — Combat Depth & Dodge/Combo System
- [ ] 3-hit melee combo chain with input buffering
- [ ] Dodge roll / dash with stamina/cooldown & i-frames
- [ ] Target lock-on toggle for mobile camera ergonomics
- [ ] Damage numbers floating world-space UI
- [ ] Multiple enemy archetypes (melee + ranged caster)

## Milestone 4 — The Summoning System (Core Fantasy)
- [ ] Mana / spirit energy resource system
- [ ] Reusable `SummonBase` architecture & ally AI controller
- [ ] First playable Spirit Summon (companion melee/elemental attacks)
- [ ] Summon command wheel / mobile quick-slots
- [ ] Synergy skills between Summoner and active Spirit

## Milestone 5 — Progression, Boss & Android Release Build
- [ ] Multi-room sanctuary level progression & arena waves
- [ ] First boss encounter with multi-phase telegraphs
- [ ] Save/load system (`ConfigFile` / JSON)
- [ ] Performance profiling & draw-call optimization on target Android devices
- [ ] Godot Android export templates installation & APK/AAB signing pipeline
