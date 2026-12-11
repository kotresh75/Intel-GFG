# Build Guardian Protocol From Scratch

This guide documents every step required to recreate **Guardian Protocol** from an empty folder—including the Python OpenVINO environment, ONNX-to-OpenVINO IR neural networks, FastAPI WebSocket server, and Godot 4.3 3D game.

---

## 1. Prerequisites & Hardware Notes

- **Python:** 3.10+ (tested on Python 3.14.4)
- **Game Engine:** Godot 4.3-stable (Standard GDScript edition)
- **Hardware:** Intel CPU / Intel Iris Xe GPU / Intel Core Ultra NPU
  - Tested on **11th Gen Intel Core i5-11300H** + **Intel Iris Xe Graphics** (`CPU` & `GPU` detected by OpenVINO; no NPU on 11th Gen).
  - For the final hackathon demo, run on an **Intel-powered Windows PC**.

---

## 2. Step-by-Step: Python + OpenVINO Backend

### 2.1 Create Virtual Environment & Install Packages
**Linux:**
```bash
mkdir -p ai_server/models
python3 -m venv .venv
.venv/bin/pip install --upgrade pip
.venv/bin/pip install openvino fastapi "uvicorn[standard]" numpy onnx
```

**Windows:**
```bat
mkdir ai_server\models
python -m venv .venv
.venv\Scripts\activate.bat
pip install --upgrade pip
pip install openvino fastapi "uvicorn[standard]" numpy onnx
```
*(Or simply run `setup_windows.bat`.)*

### 2.2 Train & Export the Dual ONNX + OpenVINO IR Models (`ai_server/train_models.py`)
We train two 2-layer MLP networks using mini-batch gradient descent on a 4,000-sample simulated gameplay telemetry dataset (80/20 train/validation split), log metrics to `ai_server/models/training_metrics.json`, validate with `onnx.checker`, and convert them to OpenVINO IR (`.xml` + `.bin`) with `ov.convert_model` and `ov.save_model`:

1. **`playstyle_model`** (`val_acc = 1.0`, `train_loss = 0.0047`)
   - Input `features`: `float32[1, 6]` = `[speed_norm, jetpack_ratio, vehicle_ratio, fire_rate_norm, explore_focus, ring_proximity]`
   - Output `playstyle_probs`: `float32[1, 4]` (`Softmax`) = `[SPEEDSTER, AERIAL_ACE, BRAWLER, GUARDIAN]`
2. **`squad_tactics_model`** (`val_mse = 0.00118`, `val_mae = 0.0271`)
   - Input `state`: `float32[1, 10]` = `[playstyle_probs(4), chaos, bots_norm, rel_x, rel_z, ring_dist, hp_norm]`
   - Output `tactics`: `float32[1, 5]` (`Sigmoid`) = `[intercept, flank, ambush_beacon, swarm, hazard_intensity]`

Run the trainer:
```bash
.venv/bin/python ai_server/train_models.py
```
This writes `playstyle_model.onnx/.xml/.bin`, `squad_tactics_model.onnx/.xml/.bin`, and `training_metrics.json` inside `ai_server/models/`.

### 2.3 Run & Verify the FastAPI WebSocket Server (`ai_server/server.py`)
`ai_server/server.py` compiles both IR models with `CACHE_DIR="ai_server/ov_cache"`, prefers `NPU` -> `GPU` (with `INFERENCE_PRECISION_HINT="f32"` and automatic `CPU` fallback if GPU kernel compilation fails), and exposes:
- `GET /health` — returns `status`, `default_device`, and `available_devices`.
- `WS /infer` — accepts `{"device": "AUTO", "features": [...6], "context": [...6]}` and returns `device`, `latency_ms`, `playstyle`, `playstyle_probs`, `tactics`, and `directive`.

Start manually:
```bash
.venv/bin/uvicorn ai_server.server:app --host 127.0.0.1 --port 8000
```

---

## 3. Step-by-Step: Godot 4.3 3D Game

### 3.1 Install Godot 4.3
Download `Godot_v4.3-stable_linux.x86_64.zip` (or the Windows 64-bit zip for Windows) from Godot's GitHub releases and extract it into `tools/godot4/`.

### 3.2 Project Configuration (`game/project.godot`)
- Main scene: `res://scenes/Main.tscn`
- Renderer: `Forward Plus`, `msaa_3d = 2`
- Input Map actions:
  - `move_forward` (`W`), `move_back` (`S`), `move_left` (`A`), `move_right` (`D`)
  - `jump_jetpack` (`Space`), `sprint` (`Shift`), `interact_vehicle` (`E`)
  - `pulse_wave` (`Q`), `toggle_ai` (`Tab`), `shoot` (`Left Mouse Button`)
  - `reset_pos` (`R`), `reset_camera` (`C`), `switch_character` (`V`), `toggle_pov` (`F`), `restart_game` (`F5`), `pause_game` (`Esc` / `P`)

### 3.3 Script Architecture (`game/scripts/`)
| Script | Class Name | Responsibility |
| :--- | :--- | :--- |
| `SoundFX.gd` | `SoundFX` | Procedural `AudioStreamWAV` synthesizer for Pulse, Railgun, Rocket, Explosion, Jump, Pickup, and Hit sounds (zero external audio files). |
| `TextureUtils.gd` | `TextureUtils` | Generates seamless `FastNoiseLite` PBR textures, Quake staggered stone masonry (`make_quake_brick_material`), Doom riveted steel panels (`make_doom_panel_material`), and hazard stripes (`make_hazard_stripe_material`). |
| `CityBuilder.gd` | `CityBuilder` | Builds a multi-level Quake/Doom 3D combat arena with central hazard-rimmed steel platform, 4 elevated stone fortresses with walkable ramps, high bridges, Quake Slipgate Archways, tactical pillars, 3D supply crates (`crate.glb`), glowing Jump Pads (`Area3D`), and `ring_points`. |
| `Player.gd` | `PlayerHero` | Multi-character controller (`sophia`, `eve`, `bot`) with 1st/3rd-person toggle (`F`), rounded `CapsuleMesh` FPS forearm/hand (no phone), Right-Click ADS/Sniper Scope (`1` Assault Rifle & `3` Sniper Railgun), Quake `PM_Accelerate` strafe-jumping, Armor, and 5 weapons (`1` Assault Rifle, `2` Combat Shotgun, `3` Sniper Railgun, `4` Heavy Launcher, `5` Sculpted Combat Knife). |
| `EMPProjectile.gd` | `EMPProjectile` | `Area3D` projectile supporting brass rifle tracers (`BULLET`), 7-pellet shotgun buckshot (`PELLET`), splash Rockets (`grenade.glb`), enemy plasma, and ricochet impact sparks. |
| `Vehicle.gd` | `CyberVehicle` | `CharacterBody3D` sunlit Eco-Cruiser with nitro boost and steering. |
| `EnergyRing.gd` | `EnergyRing` | `Area3D` golden solar energy ring that restores +25 Vitality and +200 Score when collected. |
| `SquadUnit.gd` | `SquadUnit` | Rigged, textured `CharacterBody3D` trooper (`res://assets/models/enemy_trooper.glb`) with `Idle`/`Walk`/`Run` animations, glowing tactical role halo, and overhead `Label3D` role badge (`SCRIPTED`, `INTERCEPT`, `FLANK`, `GUARD`, `SWARM`) driven by OpenVINO weights. |
| `OpenVINOClient.gd` | `OpenVINOClient` | `WebSocketPeer` client connecting to `ws://127.0.0.1:8000/infer` with auto-reconnect. |
| `HUD.gd` | `CyberHUD` | Light frosted-glass `CanvasLayer` UI with center Doom/Quake Crosshair, Hero/Vehicle stats, Wave/Score counters, bottom-right **Live AI Radar**, Pause/Game Over overlays, and **Intel OpenVINO Telemetry**. |
| `GameManager.gd` | `GameManager` | Sets up `ProceduralSkyMaterial` + warm sun, wave spawning, 0.25s OpenVINO telemetry ticks, squad role assignment, `Tab` AI toggle, and Game Over handling. |

### 3.4 Main Scene (`game/scenes/Main.tscn`)
A single `Node3D` root named `Main` with `res://scripts/GameManager.gd` attached. Everything else (lighting, world environment, city geometry, hero, vehicle, beacons, bots, HUD) is instantiated cleanly by `GameManager.gd` on `_ready()`.

---

## 4. Verification Checklist

1. **Verify OpenVINO models:**
   ```bash
   .venv/bin/python ai_server/build_models.py
   ```
2. **Verify Godot 4.3 project & GDScript compilation (headless):**
   ```bash
   mkdir -p /tmp/godot_home
   HOME=/tmp/godot_home tools/godot4/Godot_v4.3-stable_linux.x86_64 --headless --editor --quit --path game
   HOME=/tmp/godot_home tools/godot4/Godot_v4.3-stable_linux.x86_64 --headless --quit --path game
   ```
3. **Launch full game + OpenVINO server:**
   ```bash
   ./run_linux.sh
   ```
4. **In-game check:** Confirm the top-right HUD displays `INTEL OPENVINO [...] | <X> ms`, press `Tab` to verify `SCRIPTED` vs `OPENVINO` switching, press `E` near the Cyber-Cruiser to drive, and hold `Space` in mid-air to test the jetpack.
