# Guardian Protocol

**EchoStrike 3D (Guardian Protocol) — Game for Good 2026 (CMRIT × Intel) — Track 2: AI Remake (Doom × Quake in 3D)**

**EchoStrike 3D** is a sunlit 3D open-world action & tactical arena remake built in **Godot 4.3 (GDScript)** paired with an offline **Intel OpenVINO** FastAPI + WebSocket AI server (`ws://127.0.0.1:8000/infer`). Switch between 3 rigged characters (`Sophia`, `Eve`, `Echo-Bot`) and a drivable Eco-Cruiser while battling **OpenVINO-coordinated AI Squad Units** (`INTERCEPT`, `FLANK`, `GUARD`, `SWARM`) with overhead 3D role badges and a live AI Radar.

---

## Project Structure

```text
intel/
├── .gitignore                             # Excludes .venv, tools/godot4, ov_cache, .godot
├── GEMINI.md                              # Always-on rule: docs sync & git maintenance
├── .agents/skills/
│   ├── keep-docs-updated/                 # Skill for maintaining README & build guide
│   ├── git-workflow/                      # Skill for clean Git commits & pushes to origin
│   └── roadmap-planning/                  # Skill for tracking targets in docs/PLANS.md
├── ai_server/
│   ├── train_models.py                    # Trains MLPs on 4,000-sample dataset -> ONNX/IR
│   ├── build_models.py                    # Quick model generator & OpenVINO smoke test
│   ├── server.py                          # FastAPI + WebSocket (/infer, /health) server
│   └── models/                            # Trained ONNX, OpenVINO IR & training_metrics.json
├── game/
│   ├── project.godot                      # Godot 4.3 project & Input Map
│   ├── assets/models/
│   │   ├── hero.glb                       # Sophia character (Idle/Run/Jump/Fall)
│   │   ├── eve.glb                        # Eve Mixamo character mesh
│   │   ├── eve_idle.glb / eve_walk.glb / eve_run.glb / atlas_jump.glb # Eve mocap clips
│   │   ├── robot.glb                      # Echo-Bot character (Idle/Walking/Running/Jump)
│   │   ├── enemy_trooper.glb              # Textured rigged SquadUnit trooper (Idle/Walk/Run)
│   │   ├── weapon_pulse.glb               # 1: Assault Rifle 3D model
│   │   ├── blaster.glb                    # 2: Combat Shotgun 3D model
│   │   ├── weapon_railgun.glb             # 3: Quake Railgun 3D model
│   │   ├── weapon_rocket.glb              # 4: Rocket Launcher 3D model
│   │   ├── fps_arms.glb                   # Real rigged 3D FPS arms & hands
│   │   ├── grenade.glb                    # 3D rocket/shock projectile model
│   │   └── crate.glb                      # 3D arena supply crate cover
│   ├── scenes/Main.tscn                   # Main 3D world scene
│   └── scripts/
│       ├── SoundFX.gd                     # Procedural Doom/Quake PCM16 audio synthesizer
│       ├── TextureUtils.gd                # Procedural FastNoiseLite PBR & facade textures
│       ├── CityBuilder.gd                 # Quake/Doom multi-level arena, ramps & jump pads
│       ├── Player.gd                      # Rigged 3D human hero, skeletal anims & jump
│       ├── Vehicle.gd                     # Eco-Cruiser driving & boost
│       ├── EnergyRing.gd                  # Collectible solar energy rings (+HP, +Score)
│       ├── SquadUnit.gd                   # OpenVINO AI squad units with 3D role badges
│       ├── EMPProjectile.gd               # Player & squad energy projectiles
│       ├── OpenVINOClient.gd              # Godot WebSocketPeer client -> 127.0.0.1:8000
│       ├── HUD.gd                         # Light HUD, live AI Radar & OpenVINO telemetry
│       └── GameManager.gd                 # Wave loop, combat, Game Over & AI toggle
├── docs/
│   ├── BUILD_FROM_SCRATCH.md              # Step-by-step guide to rebuild from zero
│   └── PLANS.md                           # Upcoming targets, milestones & hackathon roadmap
├── reference_sources/                     # Local git-ignored id-Software/DOOM & Quake repos
├── run_linux.sh                           # Start OpenVINO server + Godot 4.3 on Linux
├── setup_windows.bat                      # Create .venv, install OpenVINO, build models (Win)
└── launch_windows.bat                     # Start OpenVINO server + game on Windows
```

---

## Controls

| Key / Input | Action |
| :--- | :--- |
| `W A S D` | Move on foot / Drive & steer Eco-Cruiser |
| `Space` | Jump |
| `Shift` | Sprint (on foot) / Nitro Boost (in vehicle) |
| `Left Mouse` | Fire Active Weapon / Melee Slash (captures mouse look) |
| `1–5` or `Wheel` | Switch Weapon: Assault Rifle / Combat Shotgun / Railgun / Heavy Launcher / Combat Knife |
| `Right Mouse (Hold)` | Aim Down Sights / Scope Zoom (Assault Rifle & Sniper Railgun) |
| `Left / Right Arrow` | Orbit 3rd-Person Camera (trackpad-friendly) |
| `E` | Enter / Exit Eco-Cruiser (when nearby) |
| `Q` | Discharge Solar Energy Wave |
| `F` | Toggle 1st-Person Doom/Quake FPS View ↔ 3rd-Person View |
| `V` | Switch Playable Character (Sophia / Eve / Echo-Bot) |
| `C` | Center / Reset Camera Behind Hero |
| `R` | Reset Position to Central Plaza |
| `F5` | Restart World (Reset Score & Rings) |
| `Esc` / `P` | Pause / Resume Menu (Resume, Toggle AI, Reset Pos, Restart, Quit) |
| `Tab` | **Toggle Intel OpenVINO Adaptive World vs. Static Baseline** |

---

## Quick Start

### Linux (Development)
```bash
./run_linux.sh
```

### Windows (Hackathon Demo Requirement)
> The hackathon requires all final testing and demonstrations on an **Intel-powered Windows PC**.

1. Run `setup_windows.bat` once (requires Python 3.10+ on Windows).
2. Open `./game/` in **Godot 4.3 for Windows** (or export `GuardianProtocol.exe` to the project root).
3. Run `launch_windows.bat` to start the OpenVINO server and launch the game.

---

## Intel OpenVINO AI Architecture

1. **Playstyle Classifier (`playstyle_model.xml`):**  
   Takes 6 normalized telemetry features `[speed, jetpack_ratio, vehicle_ratio, fire_rate, explore_focus, ring_proximity]` and classifies the player into `SPEEDSTER`, `AERIAL_ACE`, `BRAWLER`, or `GUARDIAN`.
2. **Adaptive World Coordinator (`squad_tactics_model.xml`):**  
   Takes the 4 playstyle probabilities + 6 world/player context values and outputs adaptive weights used to tailor Solar Energy Ring placement (e.g., high rooftop/sky rings for `AERIAL_ACE`, avenue rings for `SPEEDSTER`).
3. **Live Demonstration:**  
   The top-right frosted-glass HUD displays the active Intel device (`GPU` / `CPU` / `AUTO`), inference latency in `ms`, and detected playstyle. Press `Tab` at any time to compare OpenVINO adaptive world placement against static ring placement.
