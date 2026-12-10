"""Build and export dual ONNX + OpenVINO IR models for Guardian Protocol."""

from pathlib import Path
import numpy as np
import onnx
from onnx import TensorProto, helper, numpy_helper
import openvino as ov

MODELS_DIR = Path(__file__).resolve().parent / "models"


def _make_mlp_onnx(
    name: str,
    input_name: str,
    output_name: str,
    w1: np.ndarray,
    b1: np.ndarray,
    w2: np.ndarray,
    b2: np.ndarray,
    final_activation: str = "Softmax",
) -> onnx.ModelProto:
    """Create a 2-layer MLP ONNX model (MatMul -> Add -> Relu -> MatMul -> Add -> Act)."""
    in_dim = w1.shape[0]
    out_dim = w2.shape[1]

    initializers = [
        numpy_helper.from_array(w1.astype(np.float32), "W1"),
        numpy_helper.from_array(b1.astype(np.float32), "B1"),
        numpy_helper.from_array(w2.astype(np.float32), "W2"),
        numpy_helper.from_array(b2.astype(np.float32), "B2"),
    ]

    nodes = [
        helper.make_node("MatMul", [input_name, "W1"], ["h1_lin"]),
        helper.make_node("Add", ["h1_lin", "B1"], ["h1_bias"]),
        helper.make_node("Relu", ["h1_bias"], ["h1"]),
        helper.make_node("MatMul", ["h1", "W2"], ["h2_lin"]),
        helper.make_node("Add", ["h2_lin", "B2"], ["logits"]),
    ]

    if final_activation == "Softmax":
        nodes.append(helper.make_node("Softmax", ["logits"], [output_name], axis=1))
    else:
        nodes.append(helper.make_node("Sigmoid", ["logits"], [output_name]))

    graph = helper.make_graph(
        nodes,
        name,
        [helper.make_tensor_value_info(input_name, TensorProto.FLOAT, [1, in_dim])],
        [helper.make_tensor_value_info(output_name, TensorProto.FLOAT, [1, out_dim])],
        initializer=initializers,
    )
    model = helper.make_model(graph, opset_imports=[helper.make_opsetid("", 13)])
    model.ir_version = 8
    onnx.checker.check_model(model)
    return model


def build_playstyle_model() -> Path:
    """
    Input (1, 6):
      [speed_norm, jetpack_ratio, vehicle_ratio, fire_rate_norm, rescue_focus, bot_proximity]
    Output (1, 4) Softmax:
      [SPEEDSTER, AERIAL_ACE, BRAWLER, GUARDIAN]
    """
    # Hand-crafted + structured prototype weights for clear, responsive classification
    w1 = np.array(
        [
            [2.4, 0.8, 0.2, 0.1, -0.5, 0.0, 0.5, -0.2],   # speed_norm
            [-0.4, 3.2, -0.5, -0.2, 0.3, 0.1, 0.2, 0.0],  # jetpack_ratio
            [3.1, -0.6, -0.3, 0.0, -0.4, 0.2, 0.1, -0.3], # vehicle_ratio
            [0.0, 0.1, 2.9, -0.3, 0.4, -0.2, -0.1, 0.6],  # fire_rate_norm
            [-0.2, 0.2, -0.4, 3.1, -0.2, 0.8, 0.1, -0.1], # rescue_focus
            [0.1, -0.2, 2.5, -0.1, 0.5, -0.3, 0.2, 0.4],  # bot_proximity
        ],
        dtype=np.float32,
    )
    b1 = np.array([-0.4, -0.3, -0.4, -0.3, 0.1, 0.1, 0.0, 0.0], dtype=np.float32)

    w2 = np.array(
        [
            [2.2, -0.5, -0.4, -0.3],  # h0 -> SPEEDSTER
            [-0.5, 2.4, -0.3, -0.2],  # h1 -> AERIAL_ACE
            [-0.4, -0.3, 2.3, -0.4],  # h2 -> BRAWLER
            [-0.3, -0.2, -0.4, 2.4],  # h3 -> GUARDIAN
            [0.3, 0.2, 0.4, -0.2],
            [-0.2, 0.1, -0.3, 0.7],
            [0.4, 0.3, 0.0, 0.1],
            [-0.1, 0.0, 0.5, -0.1],
        ],
        dtype=np.float32,
    )
    b2 = np.array([0.0, 0.0, 0.0, 0.05], dtype=np.float32)

    onnx_path = MODELS_DIR / "playstyle_model.onnx"
    xml_path = MODELS_DIR / "playstyle_model.xml"
    model = _make_mlp_onnx("PlaystyleClassifier", "features", "playstyle_probs", w1, b1, w2, b2, "Softmax")
    onnx.save(model, onnx_path)

    ov_model = ov.convert_model(onnx_path)
    ov.save_model(ov_model, xml_path)
    return xml_path


def build_squad_tactics_model() -> Path:
    """
    Input (1, 10):
      [p_speed, p_aerial, p_brawler, p_guardian, chaos, bots_norm, rel_x, rel_z, beacon_dist, hp_norm]
    Output (1, 5) Sigmoid:
      [intercept, flank, ambush_beacon, swarm, hazard_intensity]
    """
    rng = np.random.default_rng(42)
    w1 = rng.normal(0.0, 0.15, size=(10, 12)).astype(np.float32)
    # Strong interpretable pathways
    w1[0, 0] = 2.5   # Speedster -> intercept
    w1[1, 1] = 2.4   # Aerial -> flank
    w1[2, 2] = 2.5   # Brawler -> flank + swarm
    w1[3, 3] = 2.6   # Guardian -> ambush_beacon
    w1[4, 4] = 2.2   # Chaos -> swarm & hazard
    w1[8, 5] = -1.8  # Close to beacon -> ambush_beacon
    w1[9, 6] = 1.4   # High HP -> swarm

    b1 = np.full(12, -0.1, dtype=np.float32)

    w2 = rng.normal(0.0, 0.1, size=(12, 5)).astype(np.float32)
    w2[0, 0] = 2.2   # intercept
    w2[1, 1] = 2.0   # flank
    w2[2, 1] = 1.3   # flank
    w2[2, 3] = 1.5   # swarm
    w2[3, 2] = 2.4   # ambush_beacon
    w2[4, 3] = 1.4   # swarm
    w2[4, 4] = 2.2   # hazard_intensity
    w2[5, 2] = 1.6   # ambush_beacon
    w2[6, 3] = 1.0   # swarm

    b2 = np.array([-0.4, -0.3, -0.5, -0.5, -0.8], dtype=np.float32)

    onnx_path = MODELS_DIR / "squad_tactics_model.onnx"
    xml_path = MODELS_DIR / "squad_tactics_model.xml"
    model = _make_mlp_onnx("SquadTacticsCoordinator", "state", "tactics", w1, b1, w2, b2, "Sigmoid")
    onnx.save(model, onnx_path)

    ov_model = ov.convert_model(onnx_path)
    ov.save_model(ov_model, xml_path)
    return xml_path


def main() -> None:
    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    p1 = build_playstyle_model()
    p2 = build_squad_tactics_model()

    core = ov.Core()
    device = "GPU" if "GPU" in core.available_devices else "AUTO"
    try:
        cfg = {"INFERENCE_PRECISION_HINT": "f32"} if device == "GPU" else {}
        m1 = core.compile_model(str(p1), device, cfg)
        m2 = core.compile_model(str(p2), device, cfg)
    except RuntimeError as exc:
        print(f"GPU compile fallback to CPU ({exc})")
        device = "CPU"
        m1 = core.compile_model(str(p1), device)
        m2 = core.compile_model(str(p2), device)

    test_f = np.array([[0.8, 0.1, 0.9, 0.2, 0.1, 0.4]], dtype=np.float32)
    probs = m1(test_f)[m1.output(0)][0]
    test_s = np.concatenate([probs, [0.4, 0.5, 0.2, -0.3, 0.2, 0.9]]).astype(np.float32)[None, :]
    tactics = m2(test_s)[m2.output(0)][0]

    print(f"Available devices: {core.available_devices} | Compiled on: {device}")
    print(f"Playstyle test probs: {np.round(probs, 3).tolist()}")
    print(f"Squad tactics test:   {np.round(tactics, 3).tolist()}")


if __name__ == "__main__":
    main()
