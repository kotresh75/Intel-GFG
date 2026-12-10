"""Local OpenVINO FastAPI + WebSocket inference server for Guardian Protocol."""

from pathlib import Path
import time
import numpy as np
import openvino as ov
from fastapi import FastAPI, WebSocket, WebSocketDisconnect

BASE_DIR = Path(__file__).resolve().parent
MODELS_DIR = BASE_DIR / "models"
PLAYSTYLE_LABELS = ["SPEEDSTER", "AERIAL_ACE", "BRAWLER", "GUARDIAN"]

core = ov.Core()
CACHE_DIR = BASE_DIR / "ov_cache"
CACHE_DIR.mkdir(parents=True, exist_ok=True)
core.set_property({"CACHE_DIR": str(CACHE_DIR)})

available = core.available_devices
if "NPU" in available:
    default_device = "NPU"
elif "GPU" in available:
    default_device = "GPU"
else:
    default_device = "AUTO"

playstyle_ir = core.read_model(str(MODELS_DIR / "playstyle_model.xml"))
tactics_ir = core.read_model(str(MODELS_DIR / "squad_tactics_model.xml"))

compiled_models: dict[str, tuple[ov.CompiledModel, ov.CompiledModel]] = {}


def get_compiled(device: str) -> tuple[ov.CompiledModel, ov.CompiledModel, str]:
    """Compile and cache both OpenVINO models for the requested device."""
    target = device if device in available or device == "AUTO" else default_device
    if target not in compiled_models:
        try:
            cfg = {"INFERENCE_PRECISION_HINT": "f32"} if target == "GPU" else {}
            compiled_models[target] = (
                core.compile_model(playstyle_ir, target, cfg),
                core.compile_model(tactics_ir, target, cfg),
            )
        except RuntimeError:
            target = "CPU"
            if target not in compiled_models:
                compiled_models[target] = (
                    core.compile_model(playstyle_ir, target),
                    core.compile_model(tactics_ir, target),
                )
    return compiled_models[target][0], compiled_models[target][1], target


# Pre-compile default device on startup
_, _, active_default_device = get_compiled(default_device)

app = FastAPI(title="Guardian Protocol OpenVINO AI Server")


def _build_directive(playstyle: str, tactics: np.ndarray) -> str:
    idx = int(np.argmax(tactics[:4]))
    actions = [
        "INTERCEPTING PREDICTED ESCAPE VECTOR",
        "DEPLOYING FLANKER UNITS TO BOX PLAYER",
        "LOCKING DOWN NEAREST RESCUE BEACON",
        "INITIATING COORDINATED SWARM PUSH",
    ]
    return f"{playstyle} DETECTED -> {actions[idx]}"


@app.get("/health")
def health() -> dict:
    return {
        "status": "ok",
        "default_device": default_device,
        "available_devices": available,
    }


@app.websocket("/infer")
async def infer(ws: WebSocket) -> None:
    await ws.accept()
    try:
        while True:
            data = await ws.receive_json()
            req_device = str(data.get("device", active_default_device))
            m_style, m_tactics, actual_device = get_compiled(req_device)

            features = np.asarray(data.get("features", [0.0] * 6), dtype=np.float32).reshape(1, 6)
            context = np.asarray(data.get("context", [0.0] * 6), dtype=np.float32).reshape(1, 6)

            t0 = time.perf_counter()
            probs = m_style(features)[m_style.output(0)][0]
            tactics_in = np.concatenate([probs.reshape(1, 4), context], axis=1).astype(np.float32)
            tactics = m_tactics(tactics_in)[m_tactics.output(0)][0]
            latency_ms = (time.perf_counter() - t0) * 1000.0

            style_idx = int(np.argmax(probs))
            playstyle = PLAYSTYLE_LABELS[style_idx]

            await ws.send_json(
                {
                    "device": actual_device,
                    "available_devices": available,
                    "latency_ms": round(latency_ms, 2),
                    "playstyle": playstyle,
                    "playstyle_probs": [round(float(v), 3) for v in probs],
                    "tactics": {
                        "intercept": round(float(tactics[0]), 3),
                        "flank": round(float(tactics[1]), 3),
                        "ambush_beacon": round(float(tactics[2]), 3),
                        "swarm": round(float(tactics[3]), 3),
                        "hazard_intensity": round(float(tactics[4]), 3),
                    },
                    "directive": _build_directive(playstyle, tactics),
                }
            )
    except WebSocketDisconnect:
        pass
