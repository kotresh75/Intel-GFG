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

### 2.2 Build the Dual ONNX + OpenVINO IR Models (`ai_server/build_models.py`)
We construct two 2-layer MLP networks in ONNX (`MatMul -> Add -> Relu -> MatMul -> Add -> Softmax/Sigmoid`), validate them with `onnx.checker`, and convert them to OpenVINO IR (`.xml` + `.bin`) with `ov.convert_model` and `ov.save_model`:

1. **`playstyle_model`**
   - Input `features`: `float32[1, 6]` = `[speed_norm, jetpack_ratio, vehicle_ratio, fire_rate_norm, rescue_focus, bot_proximity]`
   - Output `playstyle_probs`: `float32[1, 4]` (`Softmax`) = `[SPEEDSTER, AERIAL_ACE, BRAWLER, GUARDIAN]`
2. **`squad_tactics_model`**
   - Input `state`: `float32[1, 10]` = `[playstyle_probs(4), chaos, bots_norm, rel_x, rel_z, beacon_dist, hp_norm]`
   - Output `tactics`: `float32[1, 5]` (`Sigmoid`) = `[intercept, flank, ambush_beacon, swarm, hazard_intensity]`

Run the generator:
```bash
.venv/bin/python ai_server/build_models.py
```
This writes `playstyle_model.onnx/.xml/.bin` and `squad_tactics_model.onnx/.xml/.bin` inside `ai_server/models/`.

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

### 3.3 Script Architecture (`game/scripts/`)
| Script | Class Name | Responsibility |
| :--- | :--- | :--- |
| `CityBuilder.gd` | `CityBuilder` | Builds the 220×220m neon road grid, procedural skyscrapers with emissive strips, open rescue plazas, perimeter walls, and populates `spawn_points` / `beacon_points`. |
| `Player.gd` | `PlayerHero` | 3rd-person `CharacterBody3D` hero with `SpringArm3D` camera, jump + rechargeable jetpack with thruster flame, EMP blaster (`EMPProjectile`), and `Q` pulse wave. |
| `EMPProjectile.gd` | `EMPProjectile` | `Area3D` glowing energy bolt used by both the hero and rogue bots. |
| `Vehicle.gd` | `CyberVehicle` | `CharacterBody3D` Cyber-Cruiser with nitro boost, steering, boost flame, and high-speed ramming damage against rogue bots. |
| `RescueBeacon.gd` | `RescueBeacon` | `Area3D` green light pillar + citizen hologram; standing/parking inside for 2.2s rescues a citizen. |
| `RogueBot.gd` | `RogueBot` | Enemy drone whose visor color and movement AI switch dynamically between `SCRIPTED`, `INTERCEPT` (velocity lead prediction), `FLANK`, `AMBUSH_BEACON`, and `SWARM`. |
| `OpenVINOClient.gd` | `OpenVINOClient` | `WebSocketPeer` client connecting to `ws://127.0.0.1:8000/infer` with auto-reconnect. |
| `HUD.gd` | `CyberHUD` | `CanvasLayer` UI showing Hero/Vehicle stats, Mission/Stability counters, Controls, and the live **Intel OpenVINO Telemetry** panel. |
| `GameManager.gd` | `GameManager` | Instantiates world & entities, manages 0.25s OpenVINO telemetry ticks, maps tactical weights to bot roles, handles `Tab` AI toggle, vehicle enter/exit, and rescues. |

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
