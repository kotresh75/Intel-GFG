"""Train playstyle and tactical OpenVINO models on a simulated gameplay dataset."""

import json
from pathlib import Path
import numpy as np
import onnx
from onnx import TensorProto, helper, numpy_helper
import openvino as ov

MODELS_DIR = Path(__file__).resolve().parent / "models"
PLAYSTYLE_LABELS = ["SPEEDSTER", "AERIAL_ACE", "BRAWLER", "GUARDIAN"]


def _relu(x: np.ndarray) -> np.ndarray:
    return np.maximum(0.0, x)


def _softmax(x: np.ndarray) -> np.ndarray:
    e = np.exp(x - np.max(x, axis=1, keepdims=True))
    return e / np.sum(e, axis=1, keepdims=True)


def _sigmoid(x: np.ndarray) -> np.ndarray:
    return 1.0 / (1.0 + np.exp(-np.clip(x, -20.0, 20.0)))


def _make_mlp_onnx(
    name: str,
    input_name: str,
    output_name: str,
    w1: np.ndarray,
    b1: np.ndarray,
    w2: np.ndarray,
    b2: np.ndarray,
    final_activation: str,
) -> onnx.ModelProto:
    in_dim = w1.shape[0]
    out_dim = w2.shape[1]
    initializers = [
        numpy_helper.from_array(w1.astype(np.float32), "W1"),
        numpy_helper.from_array(b1.astype(np.float32).reshape(1, -1), "B1"),
        numpy_helper.from_array(w2.astype(np.float32), "W2"),
        numpy_helper.from_array(b2.astype(np.float32).reshape(1, -1), "B2"),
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


def generate_playstyle_dataset(n_samples: int = 4000, seed: int = 2026) -> tuple[np.ndarray, np.ndarray]:
    """Generate noisy gameplay telemetry features and class labels."""
    rng = np.random.default_rng(seed)
    x_list, y_list = [], []
    per_class = n_samples // 4

    # 0: SPEEDSTER (high speed, high vehicle_ratio)
    for cls in range(4):
        x = rng.uniform(0.05, 0.35, size=(per_class, 6)).astype(np.float32)
        if cls == 0:  # SPEEDSTER
            x[:, 0] = rng.uniform(0.65, 1.0, per_class)
            x[:, 2] = rng.uniform(0.75, 1.0, per_class)
        elif cls == 1:  # AERIAL_ACE
            x[:, 0] = rng.uniform(0.35, 0.75, per_class)
            x[:, 1] = rng.uniform(0.65, 1.0, per_class)
            x[:, 2] = rng.uniform(0.0, 0.25, per_class)
        elif cls == 2:  # BRAWLER
            x[:, 3] = rng.uniform(0.65, 1.0, per_class)
            x[:, 5] = rng.uniform(0.60, 1.0, per_class)
        else:  # GUARDIAN / EXPLORER
            x[:, 4] = rng.uniform(0.65, 1.0, per_class)
            x[:, 5] = rng.uniform(0.30, 0.80, per_class)

        x += rng.normal(0.0, 0.06, size=x.shape).astype(np.float32)
        x = np.clip(x, 0.0, 1.0)
        x_list.append(x)
        y_list.append(np.full(per_class, cls, dtype=np.int64))

    X = np.vstack(x_list)
    y = np.concatenate(y_list)
    perm = rng.permutation(len(X))
    return X[perm], y[perm]


def train_playstyle_mlp(X: np.ndarray, y: np.ndarray, epochs: int = 80, lr: float = 0.04) -> tuple[dict, dict]:
    split = int(len(X) * 0.8)
    X_tr, X_val = X[:split], X[split:]
    y_tr, y_val = y[:split], y[split:]

    rng = np.random.default_rng(7)
    w1 = rng.normal(0.0, 0.3, size=(6, 16)).astype(np.float32)
    b1 = np.zeros(16, dtype=np.float32)
    w2 = rng.normal(0.0, 0.3, size=(16, 4)).astype(np.float32)
    b2 = np.zeros(4, dtype=np.float32)

    batch_size = 64
    final_loss = 0.0
    for _ in range(epochs):
        perm = rng.permutation(len(X_tr))
        for i in range(0, len(X_tr), batch_size):
            idx = perm[i : i + batch_size]
            xb, yb = X_tr[idx], y_tr[idx]
            h1_pre = xb @ w1 + b1
            h1 = _relu(h1_pre)
            probs = _softmax(h1 @ w2 + b2)

            onehot = np.zeros_like(probs)
            onehot[np.arange(len(yb)), yb] = 1.0
            d_logits = (probs - onehot) / len(yb)

            dw2 = h1.T @ d_logits
            db2 = d_logits.sum(axis=0)
            dh1 = (d_logits @ w2.T) * (h1_pre > 0)
            dw1 = xb.T @ dh1
            db1 = dh1.sum(axis=0)

            w1 -= lr * dw1
            b1 -= lr * db1
            w2 -= lr * dw2
            b2 -= lr * db2

    tr_probs = _softmax(_relu(X_tr @ w1 + b1) @ w2 + b2)
    val_probs = _softmax(_relu(X_val @ w1 + b1) @ w2 + b2)
    final_loss = float(-np.mean(np.log(np.clip(tr_probs[np.arange(len(y_tr)), y_tr], 1e-7, 1.0))))
    tr_acc = float(np.mean(np.argmax(tr_probs, axis=1) == y_tr))
    val_acc = float(np.mean(np.argmax(val_probs, axis=1) == y_val))

    return {"w1": w1, "b1": b1, "w2": w2, "b2": b2}, {
        "train_loss": round(final_loss, 4),
        "train_acc": round(tr_acc, 4),
        "val_acc": round(val_acc, 4),
        "samples": len(X),
    }


def generate_tactics_dataset(n_samples: int = 4000, seed: int = 99) -> tuple[np.ndarray, np.ndarray]:
    """Generate (playstyle_probs + world_context) -> tactical weights dataset."""
    rng = np.random.default_rng(seed)
    X = rng.uniform(0.0, 1.0, size=(n_samples, 10)).astype(np.float32)
    X[:, 6:8] = rng.uniform(-1.0, 1.0, size=(n_samples, 2)).astype(np.float32)

    p_spd, p_air, p_brw, p_grd = X[:, 0], X[:, 1], X[:, 2], X[:, 3]
    chaos, bots, ring_dist, hp = X[:, 4], X[:, 5], X[:, 8], X[:, 9]

    y = np.zeros((n_samples, 5), dtype=np.float32)
    y[:, 0] = np.clip(0.15 + 0.65 * p_spd + 0.2 * chaos, 0.05, 0.98)          # intercept
    y[:, 1] = np.clip(0.15 + 0.60 * p_air + 0.25 * p_brw, 0.05, 0.98)         # flank
    y[:, 2] = np.clip(0.10 + 0.60 * p_grd + 0.30 * (1.0 - ring_dist), 0.05, 0.98) # ambush/zone
    y[:, 3] = np.clip(0.10 + 0.45 * p_brw + 0.35 * bots + 0.15 * hp, 0.05, 0.98)  # swarm
    y[:, 4] = np.clip(0.05 + 0.70 * chaos + 0.20 * bots, 0.05, 0.98)          # hazard_intensity
    y = np.clip(y + rng.normal(0.0, 0.03, size=y.shape).astype(np.float32), 0.0, 1.0)
    return X, y


def train_tactics_mlp(X: np.ndarray, y: np.ndarray, epochs: int = 90, lr: float = 0.08) -> tuple[dict, dict]:
    split = int(len(X) * 0.8)
    X_tr, X_val = X[:split], X[split:]
    y_tr, y_val = y[:split], y[split:]

    rng = np.random.default_rng(13)
    w1 = rng.normal(0.0, 0.25, size=(10, 24)).astype(np.float32)
    b1 = np.zeros(24, dtype=np.float32)
    w2 = rng.normal(0.0, 0.25, size=(24, 5)).astype(np.float32)
    b2 = np.zeros(5, dtype=np.float32)

    batch_size = 64
    for _ in range(epochs):
        perm = rng.permutation(len(X_tr))
        for i in range(0, len(X_tr), batch_size):
            idx = perm[i : i + batch_size]
            xb, yb = X_tr[idx], y_tr[idx]
            h1_pre = xb @ w1 + b1
            h1 = _relu(h1_pre)
            pred = _sigmoid(h1 @ w2 + b2)

            d_pred = (2.0 * (pred - yb) / len(yb)) * pred * (1.0 - pred)
            dw2 = h1.T @ d_pred
            db2 = d_pred.sum(axis=0)
            dh1 = (d_pred @ w2.T) * (h1_pre > 0)
            dw1 = xb.T @ dh1
            db1 = dh1.sum(axis=0)

            w1 -= lr * dw1
            b1 -= lr * db1
            w2 -= lr * dw2
            b2 -= lr * db2

    val_pred = _sigmoid(_relu(X_val @ w1 + b1) @ w2 + b2)
    val_mse = float(np.mean((val_pred - y_val) ** 2))
    val_mae = float(np.mean(np.abs(val_pred - y_val)))
    return {"w1": w1, "b1": b1, "w2": w2, "b2": b2}, {
        "val_mse": round(val_mse, 5),
        "val_mae": round(val_mae, 4),
        "samples": len(X),
    }


def main() -> None:
    MODELS_DIR.mkdir(parents=True, exist_ok=True)

    X_s, y_s = generate_playstyle_dataset()
    w_s, m_s = train_playstyle_mlp(X_s, y_s)
    onnx_s = MODELS_DIR / "playstyle_model.onnx"
    xml_s = MODELS_DIR / "playstyle_model.xml"
    onnx.save(_make_mlp_onnx("PlaystyleClassifier", "features", "playstyle_probs", **w_s, final_activation="Softmax"), onnx_s)
    ov.save_model(ov.convert_model(onnx_s), xml_s)

    X_t, y_t = generate_tactics_dataset()
    w_t, m_t = train_tactics_mlp(X_t, y_t)
    onnx_t = MODELS_DIR / "squad_tactics_model.onnx"
    xml_t = MODELS_DIR / "squad_tactics_model.xml"
    onnx.save(_make_mlp_onnx("SquadTacticsCoordinator", "state", "tactics", **w_t, final_activation="Sigmoid"), onnx_t)
    ov.save_model(ov.convert_model(onnx_t), xml_t)

    metrics = {"playstyle_model": m_s, "squad_tactics_model": m_t}
    (MODELS_DIR / "training_metrics.json").write_text(json.dumps(metrics, indent=2))
    print("Training complete:", json.dumps(metrics, indent=2))


if __name__ == "__main__":
    main()
