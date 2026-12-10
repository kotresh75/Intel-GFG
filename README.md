# Guardian Protocol

**Game for Good 2026 (CMRIT × Intel) — Track 2: AI Remake (Reinvent a Classic in 3D)**

**Guardian Protocol** is a 3D open-world action, rescue, and pursuit game built in **Godot 4.3 (GDScript)** paired with an offline **Intel OpenVINO** FastAPI + WebSocket AI server (`ws://127.0.0.1:8000/infer`). Switch seamlessly between on-foot hero combat (with jetpack & EMP pulse) and a high-speed Cyber-Cruiser vehicle while rescuing citizens and battling rogue AI bots whose squad tactics adapt to your playstyle in real time.

---

## Project Structure

```text
intel/
├── .gitignore                             # Excludes .venv, tools/godot4, ov_cache, .godot
├── GEMINI.md                              # Always-on rule: docs sync & git maintenance
├── .agents/skills/
│   ├── keep-docs-updated/                 # Skill for maintaining README & build guide
│   └── git-workflow/                      # Skill for clean Git commits & pushes to origin
├── ai_server/
│   ├── build_models.py                    # Generates ONNX + OpenVINO IR (.xml/.bin) models
│   ├── server.py                          # FastAPI + WebSocket (/infer, /health) server
│   └── models/                            # Compiled playstyle & squad_tactics models
├── game/
│   ├── project.godot                      # Godot 4.3 project & Input Map
│   ├── scenes/Main.tscn                   # Main 3D world scene
│   └── scripts/
│       ├── CityBuilder.gd                 # Procedural 3D neon city + collision + beacons
│       ├── Player.gd                      # On-foot hero, jetpack, EMP blaster, pulse wave
│       ├── Vehicle.gd                     # Cyber-Cruiser driving, boost, bot ramming
│       ├── RescueBeacon.gd                # Citizen rescue zones
│       ├── RogueBot.gd                    # Adaptive AI bots (Intercept/Flank/Ambush/Swarm)
│       ├── EMPProjectile.gd               # Player & enemy energy projectiles
│       ├── OpenVINOClient.gd              # Godot WebSocketPeer client -> 127.0.0.1:8000
│       ├── HUD.gd                         # Cyber HUD + live Intel OpenVINO telemetry
│       └── GameManager.gd                 # Core loop, wave spawning, AI-vs-Scripted toggle
├── docs/
│   └── BUILD_FROM_SCRATCH.md              # Step-by-step guide to rebuild from zero
├── run_linux.sh                           # Start OpenVINO server + Godot 4.3 on Linux
├── setup_windows.bat                      # Create .venv, install OpenVINO, build models (Win)
└── launch_windows.bat                     # Start OpenVINO server + game on Windows
```

---

## Controls

| Key / Input | Action |
| :--- | :--- |
| `W A S D` | Move on foot / Drive & steer Cyber-Cruiser |
| `Space` | Jump (tap) / Jetpack Boost (hold in air) |
| `Shift` | Sprint (on foot) / Nitro Boost (in vehicle) |
| `Left Mouse` | Fire EMP Blaster (on foot) |
| `Right Mouse` | Toggle Mouse-Look Camera Capture |
| `E` | Enter / Exit Cyber-Cruiser (when nearby) |
| `Q` | Discharge EMP Pulse Wave (AOE damage) |
| `Tab` | **Toggle Intel OpenVINO AI vs. Scripted Baseline** |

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
   Takes 6 normalized telemetry features `[speed, jetpack_ratio, vehicle_ratio, fire_rate, rescue_focus, bot_proximity]` and classifies the player into `SPEEDSTER`, `AERIAL_ACE`, `BRAWLER`, or `GUARDIAN`.
2. **Squad Tactical Coordinator (`squad_tactics_model.xml`):**  
   Takes the 4 playstyle probabilities + 6 city/player context values `[chaos, bots_norm, rel_x, rel_z, beacon_dist, hp_norm]` and outputs tactical weights `[intercept, flank, ambush_beacon, swarm, hazard_intensity]`.
3. **Live Demonstration:**  
   The top-right HUD displays the active Intel device (`GPU` / `CPU` / `AUTO`), inference latency in `ms`, detected playstyle, tactical weights, and current AI directive. Press `Tab` at any time to compare OpenVINO adaptive tactics against naive scripted pursuit.
